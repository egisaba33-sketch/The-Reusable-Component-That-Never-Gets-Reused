;; title: premature-abstraction-regret-index
;; version: 1.0.0
;; summary: Measures the pain of creating overly complex, generic components
;; description: Tracks component complexity, usage patterns, and calculates regret scores
;;              for components with excessive abstraction relative to actual usage

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-value (err u103))
(define-constant err-unauthorized (err u104))

;; Maximum regret score threshold
(define-constant max-regret-score u1000)
(define-constant min-props-threshold u10)

;; Data Variables
(define-data-var total-components uint u0)
(define-data-var total-regret-points uint u0)

;; Component data structure
(define-map components
  { component-id: (string-ascii 64) }
  {
    name: (string-ascii 64),
    prop-count: uint,
    usage-count: uint,
    edge-cases-implemented: uint,
    edge-cases-encountered: uint,
    created-at: uint,
    owner: principal,
    regret-score: uint
  }
)

;; Edge case tracking
(define-map edge-cases
  { component-id: (string-ascii 64), case-id: uint }
  {
    description: (string-ascii 128),
    was-needed: bool,
    added-at: uint
  }
)

;; Component ownership and access control
(define-map component-owners
  { component-id: (string-ascii 64) }
  { owner: principal }
)

;; Tracking usage history
(define-map usage-log
  { component-id: (string-ascii 64), log-entry: uint }
  {
    timestamp: uint,
    context: (string-ascii 64)
  }
)

;; Private function to calculate regret score
;; Formula: (prop-count * 10) / (usage-count + 1) + (edge-cases-implemented - edge-cases-encountered) * 5
(define-private (calculate-regret
    (prop-count uint)
    (usage-count uint)
    (edge-cases-impl uint)
    (edge-cases-enc uint))
  (let
    (
      (usage-penalty (/ (* prop-count u10) (+ usage-count u1)))
      (edge-case-penalty (* (if (>= edge-cases-impl edge-cases-enc)
                               (- edge-cases-impl edge-cases-enc)
                               u0) u5))
    )
    (+ usage-penalty edge-case-penalty)
  )
)

;; Private function to validate component ID
(define-private (is-valid-component-id (component-id (string-ascii 64)))
  (> (len component-id) u0)
)

;; Private function to check if caller is component owner
(define-private (is-component-owner (component-id (string-ascii 64)) (caller principal))
  (match (map-get? component-owners { component-id: component-id })
    owner-data (is-eq (get owner owner-data) caller)
    false
  )
)

;; Public function to register a new component
(define-public (register-component
    (component-id (string-ascii 64))
    (name (string-ascii 64))
    (prop-count uint)
    (edge-cases-impl uint))
  (let
    (
      (initial-regret (calculate-regret prop-count u0 edge-cases-impl u0))
    )
    (asserts! (is-valid-component-id component-id) err-invalid-value)
    (asserts! (is-none (map-get? components { component-id: component-id })) err-already-exists)
    (asserts! (> prop-count u0) err-invalid-value)
    
    (map-set components
      { component-id: component-id }
      {
        name: name,
        prop-count: prop-count,
        usage-count: u0,
        edge-cases-implemented: edge-cases-impl,
        edge-cases-encountered: u0,
        created-at: stacks-block-height,
        owner: tx-sender,
        regret-score: initial-regret
      }
    )
    
    (map-set component-owners
      { component-id: component-id }
      { owner: tx-sender }
    )
    
    (var-set total-components (+ (var-get total-components) u1))
    (var-set total-regret-points (+ (var-get total-regret-points) initial-regret))
    
    (ok true)
  )
)

;; Public function to update component usage
(define-public (update-usage
    (component-id (string-ascii 64))
    (increment uint)
    (context (string-ascii 64)))
  (let
    (
      (component (unwrap! (map-get? components { component-id: component-id }) err-not-found))
      (new-usage (+ (get usage-count component) increment))
      (new-regret (calculate-regret
                    (get prop-count component)
                    new-usage
                    (get edge-cases-implemented component)
                    (get edge-cases-encountered component)))
    )
    (asserts! (is-component-owner component-id tx-sender) err-unauthorized)
    
    (map-set components
      { component-id: component-id }
      (merge component {
        usage-count: new-usage,
        regret-score: new-regret
      })
    )
    
    (map-set usage-log
      { component-id: component-id, log-entry: new-usage }
      {
        timestamp: stacks-block-height,
        context: context
      }
    )
    
    (ok new-regret)
  )
)

;; Public function to add edge case tracking
(define-public (add-edge-case
    (component-id (string-ascii 64))
    (case-id uint)
    (description (string-ascii 128))
    (was-needed bool))
  (let
    (
      (component (unwrap! (map-get? components { component-id: component-id }) err-not-found))
      (new-encountered (if was-needed
                          (+ (get edge-cases-encountered component) u1)
                          (get edge-cases-encountered component)))
      (new-regret (calculate-regret
                    (get prop-count component)
                    (get usage-count component)
                    (get edge-cases-implemented component)
                    new-encountered))
    )
    (asserts! (is-component-owner component-id tx-sender) err-unauthorized)
    
    (map-set edge-cases
      { component-id: component-id, case-id: case-id }
      {
        description: description,
        was-needed: was-needed,
        added-at: stacks-block-height
      }
    )
    
    (map-set components
      { component-id: component-id }
      (merge component {
        edge-cases-encountered: new-encountered,
        regret-score: new-regret
      })
    )
    
    (ok true)
  )
)

;; Public function to update prop count (for when component grows)
(define-public (update-prop-count
    (component-id (string-ascii 64))
    (new-prop-count uint))
  (let
    (
      (component (unwrap! (map-get? components { component-id: component-id }) err-not-found))
      (new-regret (calculate-regret
                    new-prop-count
                    (get usage-count component)
                    (get edge-cases-implemented component)
                    (get edge-cases-encountered component)))
    )
    (asserts! (is-component-owner component-id tx-sender) err-unauthorized)
    (asserts! (> new-prop-count u0) err-invalid-value)
    
    (map-set components
      { component-id: component-id }
      (merge component {
        prop-count: new-prop-count,
        regret-score: new-regret
      })
    )
    
    (ok new-regret)
  )
)

;; Read-only function to get component details
(define-read-only (get-component (component-id (string-ascii 64)))
  (map-get? components { component-id: component-id })
)

;; Read-only function to get regret score
(define-read-only (get-regret-score (component-id (string-ascii 64)))
  (match (map-get? components { component-id: component-id })
    component (ok (get regret-score component))
    err-not-found
  )
)

;; Read-only function to get edge case info
(define-read-only (get-edge-case
    (component-id (string-ascii 64))
    (case-id uint))
  (map-get? edge-cases { component-id: component-id, case-id: case-id })
)

;; Read-only function to check if component has high regret
(define-read-only (has-high-regret (component-id (string-ascii 64)))
  (match (map-get? components { component-id: component-id })
    component (ok (>= (get regret-score component) u100))
    err-not-found
  )
)

;; Read-only function to get total statistics
(define-read-only (get-total-stats)
  (ok {
    total-components: (var-get total-components),
    total-regret-points: (var-get total-regret-points),
    average-regret: (if (> (var-get total-components) u0)
                       (/ (var-get total-regret-points) (var-get total-components))
                       u0)
  })
)

;; Read-only function to calculate complexity ratio
(define-read-only (get-complexity-ratio (component-id (string-ascii 64)))
  (match (map-get? components { component-id: component-id })
    component (ok {
      prop-count: (get prop-count component),
      usage-count: (get usage-count component),
      ratio: (if (> (get usage-count component) u0)
               (/ (get prop-count component) (get usage-count component))
               (get prop-count component))
    })
    err-not-found
  )
)

;; Read-only function to get usage log entry
(define-read-only (get-usage-log
    (component-id (string-ascii 64))
    (log-entry uint))
  (map-get? usage-log { component-id: component-id, log-entry: log-entry })
)


