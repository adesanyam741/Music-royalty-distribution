# Music Royalty Distribution

An automated royalty payment system for music streaming that ensures fair compensation for artists, producers, and songwriters.

## Overview

This smart contract platform provides transparent and automated distribution of music streaming royalties. It tracks streaming plays, calculates royalty shares based on predefined splits, and distributes payments to all rights holders including artists, producers, songwriters, and other contributors.

## Features

- **Streaming Play Tracking**: Record and verify streaming plays across platforms
- **Automated Royalty Calculation**: Calculate payments based on configurable split percentages
- **Multi-Party Distribution**: Support for multiple rights holders per track
- **Transparent Reporting**: Immutable records of all royalty calculations and payments
- **Flexible Split Management**: Define and update royalty splits for each track
- **Payment Distribution**: Automated distribution to all stakeholders

## Smart Contract: Royalty Calculator

The `royalty-calculator` contract manages the entire lifecycle of music royalty distribution:

### Core Functions

1. **Track Registration**: Register new tracks with rights holder information
2. **Split Configuration**: Define royalty split percentages for each rights holder
3. **Play Recording**: Record streaming plays and calculate earned royalties
4. **Payment Distribution**: Distribute accumulated royalties to rights holders
5. **Reporting**: Generate transparent reports of earnings and distributions

### Data Structures

- **Track Registry**: Maps tracks to their rights holders and split configurations
- **Play Records**: Immutable log of all streaming plays
- **Payment History**: Complete audit trail of all royalty distributions
- **Rights Holder Balances**: Track accumulated earnings for each participant

## Use Cases

- Independent artists managing their own royalties
- Record labels distributing payments to multiple artists
- Streaming platforms ensuring transparent compensation
- Music publishers tracking songwriter royalties
- Producers receiving their fair share of streaming revenue

## Getting Started

```bash
# Check contract syntax
clarinet check

# Run tests
clarinet test

# Deploy to testnet
clarinet deploy --testnet
```

## Contract Architecture

The system operates on a simple principle:
1. Tracks are registered with defined rights holder splits
2. Streaming plays are recorded with associated revenue
3. Revenue is automatically calculated and allocated based on splits
4. Rights holders can withdraw their accumulated earnings

## Security Features

- Only authorized parties can register tracks
- Immutable play records prevent tampering
- Split percentages must total 100%
- Withdrawal restrictions prevent unauthorized access

## License

MIT
