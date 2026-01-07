## Overview

InvestDAO is a decentralized investment club built on the Stacks blockchain using Clarity smart contracts. It enables collective portfolio management where members can pool resources, propose investments, vote on decisions, and track portfolio performance transparently on-chain.

## Features

### Core Functionality
- **Member Management**: Add/remove members with voting rights
- **Investment Proposals**: Members can propose investment opportunities
- **Democratic Voting**: Weighted voting system based on member stakes
- **Portfolio Tracking**: Real-time tracking of club assets and performance
- **Profit Distribution**: Automatic distribution of returns to members
- **Governance**: Transparent decision-making process

### Key Benefits
- **Transparency**: All decisions and transactions recorded on-chain
- **Democratic**: Equal participation in investment decisions
- **Automated**: Smart contract handles voting, distributions, and governance
- **Secure**: Built on Stacks blockchain with Clarity's safety features

## Smart Contract Architecture

### Investment Club Contract (`investment-club.clar`)
- Member registration and management
- Investment proposal creation and voting
- Portfolio asset tracking
- Profit/loss calculation and distribution
- Emergency functions for risk management

## Getting Started

### Prerequisites
- [Clarinet CLI](https://github.com/hirosystems/clarinet)
- Node.js and npm
- Basic understanding of Clarity smart contracts

### Installation
1. Clone the repository
2. Install dependencies: `npm install`
3. Run tests: `npm test`
4. Deploy locally: `clarinet console`

### Usage

#### Joining the Club
1. Call `join-club` with your initial investment
2. Wait for existing members to approve your membership
3. Start participating in investment decisions

#### Creating Investment Proposals
1. Use `create-proposal` to suggest new investments
2. Include investment details, amount, and expected returns
3. Members vote during the voting period

#### Voting on Proposals
1. Call `vote-on-proposal` with your choice (approve/reject)
2. Voting power is proportional to your stake in the club
3. Proposals execute automatically if approved

## Contract Functions

### Public Functions
- `join-club(amount)` - Join the investment club
- `create-proposal(title, description, amount, target)` - Create investment proposal
- `vote-on-proposal(proposal-id, vote)` - Vote on active proposals
- `execute-proposal(proposal-id)` - Execute approved proposals
- `distribute-profits()` - Distribute returns to members
- `leave-club()` - Exit the club and withdraw funds

### Read-Only Functions
- `get-member-info(member)` - Get member details and stake
- `get-proposal(proposal-id)` - Get proposal information
- `get-club-stats()` - Get overall club statistics
- `calculate-member-share(member)` - Calculate member's portfolio share

## Security Features

- **Multi-signature approvals** for large investments
- **Time-locked voting** to prevent manipulation
- **Emergency pause** functionality
- **Slashing protection** against malicious proposals
- **Minimum stake requirements** for participation

## Governance

The club operates on democratic principles:
- 1 STX = 1 vote (weighted by stake)
- Majority approval required for proposals
- 7-day voting period for all proposals
- 24-hour execution delay after approval

## Risk Management

- Maximum investment limits per proposal
- Diversification requirements
- Member veto rights for high-risk investments
- Automatic liquidation triggers

## Development

### Testing
```bash
clarinet test
```

### Deployment
```bash
clarinet deploy
```

### Contract Verification
```bash
clarinet check
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

This project is licensed under the MIT License.

## Disclaimer

This smart contract is for educational and experimental purposes. Invest at your own risk and ensure proper audit before mainnet deployment.