# The Reusable Component That Never Gets Reused

## Overview

This Clarinet smart contract project implements a humorous yet functional system for tracking over-engineered components and the technical debt they create. The project consists of two smart contracts that work together to measure and analyze the cost of premature optimization in software development.

## Contracts

### 1. premature-abstraction-regret-index

A smart contract that measures the pain points of creating overly complex, generic components. This contract tracks:

- **Component Registrations**: Register components with their complexity metrics
- **Regret Scoring**: Calculate regret indices based on usage vs. complexity ratios
- **Prop Tracking**: Monitor the number of props/parameters and their actual usage
- **Edge Case Analysis**: Track edge cases implemented vs. actually encountered

Key features:
- Register components with metadata (name, prop count, usage count)
- Calculate regret scores based on complexity-to-usage ratio
- Track edge cases and their utilization
- Query component statistics and regret rankings

### 2. yagni-violation-counter

A smart contract dedicated to tracking features built for "future flexibility" that were never needed. This contract monitors:

- **Future Feature Tracking**: Record features built for anticipated needs
- **Violation Detection**: Identify features that remain unused over time
- **Flexibility Cost Analysis**: Calculate the cost of unnecessary abstractions
- **Time-Based Metrics**: Track how long features go unused

Key features:
- Register planned features with justifications
- Track feature usage and activation status
- Calculate violation scores for unused features
- Monitor time elapsed since feature creation
- Generate YAGNI (You Aren't Gonna Need It) violation reports

## System Architecture

The system operates on the Stacks blockchain using Clarity smart contracts. Each contract maintains its own data structures and provides public functions for:

- **Data Registration**: Adding new components and features to track
- **Metrics Calculation**: Computing regret indices and violation scores
- **Querying**: Retrieving statistics and rankings
- **Analysis**: Generating reports on technical debt

## Use Cases

1. **Development Teams**: Track and quantify technical debt from over-engineering
2. **Code Reviews**: Identify patterns of premature abstraction
3. **Technical Debt Analysis**: Generate metrics for refactoring priorities
4. **Learning Tool**: Educate developers about the costs of over-engineering

## Technical Details

- **Language**: Clarity (Stacks blockchain)
- **Framework**: Clarinet
- **Testing**: Vitest with Clarinet SDK
- **Network**: Devnet, Testnet, and Mainnet configurations included

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js (for testing)

### Installation

```bash
# Clone the repository
git clone <repository-url>

# Navigate to project directory
cd The-Reusable-Component-That-Never-Gets-Reused

# Check contract syntax
clarinet check

# Run tests
npm test
```

### Basic Usage

```clarity
;; Register a component
(contract-call? .premature-abstraction-regret-index register-component 
  "MyGenericButton" 
  u40 
  u1)

;; Register a future feature
(contract-call? .yagni-violation-counter register-feature
  "multi-tenant-support"
  "For when we scale to enterprise")

;; Query regret score
(contract-call? .premature-abstraction-regret-index get-regret-score 
  "MyGenericButton")
```

## Contract Functions

### premature-abstraction-regret-index

- `register-component`: Register a new component with complexity metrics
- `update-usage`: Update component usage statistics
- `add-edge-case`: Track edge cases for a component
- `calculate-regret-score`: Compute the regret index
- `get-component-stats`: Retrieve component statistics
- `get-regret-ranking`: Get components sorted by regret score

### yagni-violation-counter

- `register-feature`: Record a feature built for future needs
- `mark-feature-used`: Mark a feature as actually needed
- `calculate-violation-score`: Compute YAGNI violation metrics
- `get-unused-features`: List features that have never been used
- `get-violation-report`: Generate comprehensive violation analysis
- `get-feature-age`: Calculate time elapsed since feature creation

## Project Philosophy

This project serves as both a functional tool and a cautionary tale about the dangers of premature abstraction. It embodies the principle that:

> "The best code is code that solves today's problems with today's requirements, not tomorrow's imagined scenarios."

By quantifying the cost of over-engineering, we hope to encourage more pragmatic development practices.

## Contributing

Contributions are welcome! Please feel free to submit issues or pull requests.

## License

MIT License - feel free to use this project for learning or production purposes.

## Authors

- Initial concept and implementation
- Built with Clarinet and Clarity

## Acknowledgments

- Inspired by countless over-engineered components across the software industry
- Thanks to all developers who have learned the hard way about premature optimization
- Special recognition to the YAGNI principle and its advocates

---

*"Built to measure what should never have been built."*
