;; title: yagni-violation-counter
;; version: 1.0.0
;; summary: Tracks features built for future flexibility that were never needed
;; description: Monitors YAGNI (You Aren't Gonna Need It) violations by tracking
;;              features created in anticipation of future needs that remain unused

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-invalid-value (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-already-used (err u205))

;; Violation severity thresholds (in blocks)
(define-constant minor-violation-threshold u1000)
(define-constant major-violation-threshold u5000)
(define-constant critical-violation-threshold u10000)

;; Data Variables
(define-data-var total-features uint u0)
(define-data-var total-violations uint u0)
(define-data-var total-unused-features uint u0)

;; Feature data structure
(define-map features
  { feature-id: (string-ascii 64) }
  {
    name: (string-ascii 64),
    justification: (string-ascii 256),
    created-at: uint,
    last-checked: uint,
    is-used: bool,
    used-at: (optional uint),
    owner: principal,
    violation-score: uint,
    complexity-cost: uint
  }
)

;; Feature categories for better tracking
(define-map feature-categories
  { feature-id: (string-ascii 64) }
  {
    category: (string-ascii 32),
    priority: (string-ascii 16)
  }
)

;; Usage attempts tracking (when someone tried to use but gave up)
(define-map usage-attempts
  { feature-id: (string-ascii 64), attempt-id: uint }
  {
    timestamp: uint,
    reason-abandoned: (string-ascii 128)
  }
)

;; Violation history for analytics
(define-map violation-history
  { feature-id: (string-ascii 64), check-id: uint }
  {
    checked-at: uint,
    blocks-elapsed: uint,
    severity: (string-ascii 16)
  }
)

;; Feature ownership
(define-map feature-owners
  { feature-id: (string-ascii 64) }
  { owner: principal }
)

;; Private function to calculate violation score
;; Score increases with time unused and complexity cost
(define-private (calculate-violation-score
    (blocks-elapsed uint)
    (complexity-cost uint)
    (is-used bool))
  (if is-used
    u0
    (let
      (
        (time-penalty (/ blocks-elapsed u10))
        (complexity-penalty (* complexity-cost u2))
      )
      (+ time-penalty complexity-penalty)
    )
  )
)

;; Private function to determine violation severity
(define-private (get-severity (blocks-elapsed uint))
  (if (>= blocks-elapsed critical-violation-threshold)
    "critical"
    (if (>= blocks-elapsed major-violation-threshold)
      "major"
      (if (>= blocks-elapsed minor-violation-threshold)
        "minor"
        "none"
      )
    )
  )
)

;; Private function to validate feature ID
(define-private (is-valid-feature-id (feature-id (string-ascii 64)))
  (> (len feature-id) u0)
)

;; Private function to check if caller is feature owner
(define-private (is-feature-owner (feature-id (string-ascii 64)) (caller principal))
  (match (map-get? feature-owners { feature-id: feature-id })
    owner-data (is-eq (get owner owner-data) caller)
    false
  )
)

;; Public function to register a new feature
(define-public (register-feature
    (feature-id (string-ascii 64))
    (name (string-ascii 64))
    (justification (string-ascii 256))
    (complexity-cost uint)
    (category (string-ascii 32))
    (priority (string-ascii 16)))
  (begin
    (asserts! (is-valid-feature-id feature-id) err-invalid-value)
    (asserts! (is-none (map-get? features { feature-id: feature-id })) err-already-exists)
    (asserts! (> complexity-cost u0) err-invalid-value)
    
    (map-set features
      { feature-id: feature-id }
      {
        name: name,
        justification: justification,
        created-at: stacks-block-height,
        last-checked: stacks-block-height,
        is-used: false,
        used-at: none,
        owner: tx-sender,
        violation-score: u0,
        complexity-cost: complexity-cost
      }
    )
    
    (map-set feature-categories
      { feature-id: feature-id }
      {
        category: category,
        priority: priority
      }
    )
    
    (map-set feature-owners
      { feature-id: feature-id }
      { owner: tx-sender }
    )
    
    (var-set total-features (+ (var-get total-features) u1))
    (var-set total-unused-features (+ (var-get total-unused-features) u1))
    
    (ok true)
  )
)

;; Public function to mark feature as used
(define-public (mark-feature-used (feature-id (string-ascii 64)))
  (let
    (
      (feature (unwrap! (map-get? features { feature-id: feature-id }) err-not-found))
    )
    (asserts! (not (get is-used feature)) err-already-used)
    
    (map-set features
      { feature-id: feature-id }
      (merge feature {
        is-used: true,
        used-at: (some stacks-block-height),
        violation-score: u0
      })
    )
    
    (var-set total-unused-features (- (var-get total-unused-features) u1))
    
    (ok true)
  )
)

;; Public function to check and update violation status
(define-public (check-violation-status
    (feature-id (string-ascii 64))
    (check-id uint))
  (let
    (
      (feature (unwrap! (map-get? features { feature-id: feature-id }) err-not-found))
      (blocks-elapsed (- stacks-block-height (get created-at feature)))
      (new-violation-score (calculate-violation-score
                              blocks-elapsed
                              (get complexity-cost feature)
                              (get is-used feature)))
      (severity (get-severity blocks-elapsed))
    )
    (map-set features
      { feature-id: feature-id }
      (merge feature {
        last-checked: stacks-block-height,
        violation-score: new-violation-score
      })
    )
    
    (map-set violation-history
      { feature-id: feature-id, check-id: check-id }
      {
        checked-at: stacks-block-height,
        blocks-elapsed: blocks-elapsed,
        severity: severity
      }
    )
    
    (if (and (not (get is-used feature))
             (>= blocks-elapsed minor-violation-threshold))
      (var-set total-violations (+ (var-get total-violations) u1))
      true
    )
    
    (ok {
      violation-score: new-violation-score,
      severity: severity,
      blocks-unused: blocks-elapsed
    })
  )
)

;; Public function to record usage attempt that was abandoned
(define-public (record-abandoned-attempt
    (feature-id (string-ascii 64))
    (attempt-id uint)
    (reason (string-ascii 128)))
  (let
    (
      (feature (unwrap! (map-get? features { feature-id: feature-id }) err-not-found))
    )
    (asserts! (not (get is-used feature)) err-already-used)
    
    (map-set usage-attempts
      { feature-id: feature-id, attempt-id: attempt-id }
      {
        timestamp: stacks-block-height,
        reason-abandoned: reason
      }
    )
    
    (ok true)
  )
)

;; Public function to update feature complexity cost
(define-public (update-complexity-cost
    (feature-id (string-ascii 64))
    (new-cost uint))
  (let
    (
      (feature (unwrap! (map-get? features { feature-id: feature-id }) err-not-found))
      (blocks-elapsed (- stacks-block-height (get created-at feature)))
      (new-violation-score (calculate-violation-score
                              blocks-elapsed
                              new-cost
                              (get is-used feature)))
    )
    (asserts! (is-feature-owner feature-id tx-sender) err-unauthorized)
    (asserts! (> new-cost u0) err-invalid-value)
    
    (map-set features
      { feature-id: feature-id }
      (merge feature {
        complexity-cost: new-cost,
        violation-score: new-violation-score
      })
    )
    
    (ok new-violation-score)
  )
)

;; Read-only function to get feature details
(define-read-only (get-feature (feature-id (string-ascii 64)))
  (map-get? features { feature-id: feature-id })
)

;; Read-only function to get feature category
(define-read-only (get-feature-category (feature-id (string-ascii 64)))
  (map-get? feature-categories { feature-id: feature-id })
)

;; Read-only function to get violation score
(define-read-only (get-violation-score (feature-id (string-ascii 64)))
  (match (map-get? features { feature-id: feature-id })
    feature (ok (get violation-score feature))
    err-not-found
  )
)

;; Read-only function to check if feature is a violation
(define-read-only (is-violation (feature-id (string-ascii 64)))
  (match (map-get? features { feature-id: feature-id })
    feature (ok (and
                  (not (get is-used feature))
                  (>= (- stacks-block-height (get created-at feature)) minor-violation-threshold)))
    err-not-found
  )
)

;; Read-only function to get feature age in blocks
(define-read-only (get-feature-age (feature-id (string-ascii 64)))
  (match (map-get? features { feature-id: feature-id })
    feature (ok (- stacks-block-height (get created-at feature)))
    err-not-found
  )
)

;; Read-only function to get total statistics
(define-read-only (get-total-stats)
  (ok {
    total-features: (var-get total-features),
    total-violations: (var-get total-violations),
    total-unused: (var-get total-unused-features),
    usage-rate: (if (> (var-get total-features) u0)
                   (/ (* (- (var-get total-features) (var-get total-unused-features)) u100)
                      (var-get total-features))
                   u0)
  })
)

;; Read-only function to get violation history entry
(define-read-only (get-violation-check
    (feature-id (string-ascii 64))
    (check-id uint))
  (map-get? violation-history { feature-id: feature-id, check-id: check-id })
)

;; Read-only function to get abandoned attempt info
(define-read-only (get-usage-attempt
    (feature-id (string-ascii 64))
    (attempt-id uint))
  (map-get? usage-attempts { feature-id: feature-id, attempt-id: attempt-id })
)

;; Read-only function to calculate wasted effort
(define-read-only (get-wasted-effort (feature-id (string-ascii 64)))
  (match (map-get? features { feature-id: feature-id })
    feature (ok {
      complexity-cost: (get complexity-cost feature),
      is-used: (get is-used feature),
      wasted: (if (get is-used feature) u0 (get complexity-cost feature))
    })
    err-not-found
  )
)


