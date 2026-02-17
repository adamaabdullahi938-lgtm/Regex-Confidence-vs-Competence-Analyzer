# Regex Confidence vs Competence Analyzer

## Overview

The Regex Confidence vs Competence Analyzer is a smart contract system built on the Stacks blockchain using Clarity. This project explores the humorous yet relatable inverse relationship between developer confidence in regex patterns and their actual correctness.

## Problem Statement

Every developer has experienced the phenomenon: the more confident you are about your regular expression, the more likely it is to fail in production. This system gamifies and tracks this universal developer experience through blockchain-based metrics.

## Architecture

The system consists of two primary smart contracts:

### 1. Regex Debugger Visits Per Pattern Contract
Tracks and records the number of trips developers make to regex testing tools (like regex101.com) before finally admitting they need a proper parser library. This contract maintains:
- Pattern submission tracking
- Debugger visit counting
- Confidence scoring mechanisms
- Historical pattern analysis

### 2. Catastrophic Backtracking Near Miss Counter Contract
Records instances where developers accidentally write O(2^n) string matching algorithms for production code. This contract monitors:
- Backtracking incidents
- Performance impact metrics
- Near-miss tracking
- Production deployment warnings

## Key Features

- **Immutable Record Keeping**: All regex attempts and their outcomes are permanently recorded on the blockchain
- **Confidence Metrics**: Quantifies the gap between perceived and actual regex competence
- **Community Insights**: Aggregated data reveals common patterns in regex overconfidence
- **Gamification**: Developers can compare their regex journey with peers
- **Educational Value**: Learn from collective mistakes in a transparent, humorous way

## Technical Stack

- **Language**: Clarity
- **Blockchain**: Stacks
- **Development Tool**: Clarinet
- **Testing Framework**: Vitest

## Contract Design Principles

1. **Simplicity**: Clean, straightforward implementations without unnecessary complexity
2. **Safety**: No cross-contract calls or trait dependencies
3. **Transparency**: All metrics are publicly accessible
4. **Gas Efficiency**: Optimized for minimal transaction costs
5. **Data Integrity**: Robust validation and error handling

## Use Cases

- **Developer Self-Awareness**: Track your own regex learning curve
- **Team Metrics**: Understand team-wide regex proficiency gaps
- **Code Review Insights**: Identify patterns that need scrutiny
- **Educational Tool**: Learn which regex patterns commonly cause issues
- **Portfolio Showcase**: Demonstrate understanding of Clarity smart contracts

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Git

### Installation

```bash
# Clone the repository
git clone https://github.com/adamaabdullahi938-lgtm/Regex-Confidence-vs-Competence-Analyzer.git

# Navigate to project directory
cd Regex-Confidence-vs-Competence-Analyzer

# Install dependencies
npm install
```

### Development

```bash
# Check contract syntax
clarinet check

# Run tests
clarinet test

# Open Clarinet console
clarinet console
```

## Project Structure

```
Regex-Confidence-vs-Competence-Analyzer/
├── contracts/
│   ├── regex-debugger-visits-per-pattern.clar
│   └── catastrophic-backtracking-near-miss-counter.clar
├── tests/
│   ├── regex-debugger-visits-per-pattern.test.ts
│   └── catastrophic-backtracking-near-miss-counter.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Smart Contract Functions

### Regex Debugger Visits Contract
- `submit-pattern`: Record a new regex pattern attempt
- `increment-visits`: Track another debugger consultation
- `get-pattern-stats`: Retrieve statistics for a specific pattern
- `calculate-confidence-gap`: Measure the confidence vs competence delta

### Catastrophic Backtracking Contract
- `report-incident`: Log a backtracking near-miss
- `record-complexity`: Document time complexity issues
- `get-incident-details`: Retrieve specific incident information
- `calculate-risk-score`: Assess production risk levels

## Security Considerations

- All contract functions include proper authorization checks
- Input validation prevents malicious data injection
- Read-only functions for safe data access
- Principal-based access control for sensitive operations

## Contributing

Contributions are welcome! Please feel free to submit pull requests or open issues for bugs and feature requests.

## Testing

The project includes comprehensive test coverage for all contract functions:

```bash
npm test
```

## Deployment

Contracts can be deployed to Stacks testnet or mainnet using Clarinet deployment plans.

## License

This project is open source and available under the MIT License.

## Acknowledgments

- Inspired by every developer who has ever been humbled by a regex
- Built with Clarinet by Hiro Systems
- Powered by the Stacks blockchain

## Contact

For questions or discussions about this project, please open an issue on GitHub.

---

**Note**: This is a demonstration project showcasing Clarity smart contract development. The humor is intentional, but the code quality is serious.
