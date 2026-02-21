## Overview

This PR introduces two comprehensive smart contracts designed to track and quantify technical debt from over-engineering and premature optimization in software development.

## Changes

### New Contracts

#### 1. **premature-abstraction-regret-index.clar** (298 lines)

A contract that measures the pain of creating overly complex, generic components.

**Key Features:**
- Component registration with complexity metrics (prop count, edge cases)
- Regret score calculation based on usage vs. complexity ratio
- Edge case tracking (implemented vs. actually needed)
- Usage logging with contextual information
- Ownership and access control
- Statistical analysis functions

**Core Functions:**
- `register-component`: Register a component with its complexity metrics
- `update-usage`: Track when and how the component is used
- `add-edge-case`: Record edge cases and whether they were needed
- `update-prop-count`: Update complexity as component grows
- `get-regret-score`: Calculate pain index for over-abstraction
- `get-complexity-ratio`: Analyze prop-to-usage ratio
- `get-total-stats`: System-wide metrics

**Regret Score Formula:**
```
regret_score = (prop_count × 10) / (usage_count + 1) + (unused_edge_cases × 5)
```

#### 2. **yagni-violation-counter.clar** (361 lines)

A contract tracking features built for "future flexibility" that were never needed.

**Key Features:**
- Feature registration with justification tracking
- Time-based violation detection (minor/major/critical thresholds)
- Usage tracking and activation status
- Abandoned usage attempt logging
- Complexity cost analysis
- Violation severity classification

**Core Functions:**
- `register-feature`: Record a feature with future justification
- `mark-feature-used`: Mark when feature actually gets used
- `check-violation-status`: Calculate violation scores over time
- `record-abandoned-attempt`: Track failed usage attempts
- `update-complexity-cost`: Adjust cost estimates
- `get-feature-age`: Calculate time since creation
- `get-wasted-effort`: Measure unused complexity cost
- `is-violation`: Check if feature exceeds violation threshold

**Violation Thresholds:**
- Minor: 1,000 blocks (~1 week)
- Major: 5,000 blocks (~5 weeks)
- Critical: 10,000 blocks (~10 weeks)

### Technical Implementation

**Both contracts include:**
- Proper error handling with descriptive error codes
- Access control and ownership verification
- Data validation for all inputs
- Multiple data maps for comprehensive tracking
- Read-only functions for querying without state changes
- Private helper functions for calculation logic

**Data Structures:**
- Component/Feature registries with metadata
- Ownership tracking for access control
- Historical logs for analytics
- Category/classification systems
- Timestamp tracking using stacks-block-height

### Testing

Contracts pass `clarinet check` with no errors. Test scaffolding generated for both contracts in the `tests/` directory.

### Code Quality

- **Lines of Code:**
  - premature-abstraction-regret-index: 298 lines
  - yagni-violation-counter: 361 lines
  - Total: 659 lines of Clarity code

- Clean Clarity syntax
- Comprehensive inline documentation
- Consistent naming conventions
- Proper use of Clarity idioms (unwrap!, asserts!, map-set, etc.)

## Use Cases

1. **Development Teams**: Quantify technical debt from over-engineering
2. **Code Reviews**: Identify premature abstraction patterns
3. **Refactoring Priorities**: Data-driven technical debt management
4. **Developer Education**: Learn costs of YAGNI violations

## Philosophy

These contracts embody the principle: *"Build for today's needs, not tomorrow's imagined scenarios."*

By making technical debt measurable on the blockchain, we create accountability and awareness around over-engineering decisions.

## Configuration Updates

- Updated `Clarinet.toml` with both contract definitions
- Test files generated for both contracts
- All files use proper LF line endings for compatibility

---

*"Measuring what should never have been built, so we learn to build only what's needed."*
