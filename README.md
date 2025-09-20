# AssessmentVote

A decentralized system for property valuation disputes and taxation fairness built on the Stacks blockchain using Clarity smart contracts.

## Overview

AssessmentVote provides a transparent, blockchain-based solution for resolving property assessment disputes through qualified assessor voting. Property owners can challenge their assessments, while certified assessors vote to determine fair valuations, creating a more equitable taxation system.

## Features

- **Property Registration**: Register properties with current assessments on-chain
- **Dispute Creation**: Property owners can dispute their current assessments with proposed alternatives
- **Qualified Assessor System**: Stake-based assessor qualification with reputation tracking
- **Democratic Voting**: Transparent voting process with consensus-based resolution
- **Automated Resolution**: Smart contract automatically resolves disputes based on voting outcomes
- **Comprehensive Tracking**: Full audit trail of all properties, disputes, and votes

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity v2
- **Epoch**: 2.5
- **Voting Period**: 144 blocks (~24 hours assuming 10-minute blocks)
- **Minimum Assessors**: 3 qualified assessors required for resolution
- **Consensus Threshold**: 66% approval required for dispute acceptance
- **Minimum Stake**: 1 STX required for assessor qualification

## Architecture

### Core Components

1. **Properties**: On-chain registry of properties with ownership and assessment data
2. **Disputes**: Dispute records with voting mechanics and resolution tracking
3. **Qualified Assessors**: Registry of certified assessors with stake and reputation
4. **Voting System**: Transparent voting with stake-weighted participation

### Data Structures

- **Properties**: Owner, address, current/disputed assessments, active disputes
- **Disputes**: Property reference, assessments, voting period, vote counts, resolution
- **Assessors**: Qualification status, stake amount, reputation score, voting history
- **Votes**: Individual vote records with timestamps and stake weights

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) CLI tool
- Node.js (for testing and development)
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd AssessmentVote
```

2. Install Clarinet (if not already installed):
```bash
npm install -g @stacks/clarinet
```

3. Verify the contract:
```bash
cd AssessmentVote_contract
clarinet check
```

4. Run tests:
```bash
clarinet test
```

## Usage Examples

### Property Registration

```clarity
;; Register a new property
(contract-call? .AssessmentVote register-property "123 Main St, City" u150000)
```

### Create Assessment Dispute

```clarity
;; Dispute a property assessment
(contract-call? .AssessmentVote create-dispute u1 u120000 "Assessment too high compared to recent sales")
```

### Assessor Registration

```clarity
;; Register as qualified assessor with stake
(contract-call? .AssessmentVote register-assessor u2000000)
```

### Vote on Dispute

```clarity
;; Cast vote on dispute (true = support, false = reject)
(contract-call? .AssessmentVote cast-vote u1 true)
```

### Resolve Dispute

```clarity
;; Resolve dispute after voting period
(contract-call? .AssessmentVote resolve-dispute u1)
```

## Contract Functions Documentation

### Public Functions

#### Property Management
- `register-property(address, assessment)` - Register a new property with initial assessment
- `create-dispute(property-id, proposed-assessment, reason)` - Create dispute for property assessment

#### Assessor Management
- `register-assessor(stake)` - Register as qualified assessor with required stake
- `update-assessor-qualification(assessor, qualified)` - Admin function to update assessor status

#### Voting System
- `start-voting(dispute-id)` - Admin function to initiate voting period for dispute
- `cast-vote(dispute-id, vote)` - Submit vote on active dispute
- `resolve-dispute(dispute-id)` - Resolve dispute based on voting results

### Read-Only Functions

#### Data Retrieval
- `get-property(property-id)` - Retrieve property information
- `get-owner-properties(owner)` - Get all properties owned by principal
- `get-dispute(dispute-id)` - Get dispute details
- `get-assessor(assessor)` - Get assessor information
- `get-vote(dispute-id, voter)` - Get specific vote details

#### Status Checks
- `is-voting-active(dispute-id)` - Check if dispute voting is currently active
- `get-dispute-stats(dispute-id)` - Get current voting statistics for dispute
- `get-contract-stats()` - Get overall contract statistics

### Error Codes

- `u100` - ERR_UNAUTHORIZED: Caller not authorized for action
- `u101` - ERR_NOT_FOUND: Requested resource not found
- `u102` - ERR_INVALID_AMOUNT: Invalid amount provided
- `u103` - ERR_ALREADY_EXISTS: Resource already exists
- `u104` - ERR_INVALID_STATUS: Invalid status for operation
- `u105` - ERR_VOTING_CLOSED: Voting period has ended
- `u106` - ERR_ALREADY_VOTED: Assessor has already voted on dispute
- `u107` - ERR_NOT_QUALIFIED: Assessor not qualified to vote
- `u108` - ERR_DISPUTE_ACTIVE: Property already has active dispute

## Deployment Guide

### Local Development

1. Start local development environment:
```bash
clarinet integrate
```

2. Deploy to local testnet:
```bash
clarinet deploy --testnet
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`
2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

### Mainnet Deployment

1. Update mainnet configuration in `settings/Mainnet.toml`
2. Deploy with proper keys and verification:
```bash
clarinet deploy --mainnet
```

## Security Considerations

### Access Controls
- Contract admin role for critical functions (starting votes, updating assessors)
- Property ownership verification for dispute creation
- Assessor qualification requirements for voting

### Economic Security
- Minimum stake requirement prevents spam assessor registration
- Voting period limits provide time for community participation
- Consensus threshold ensures majority agreement for changes

### Data Integrity
- Immutable property and dispute records
- Transparent voting with full audit trail
- Automated resolution prevents manipulation

### Known Limitations
- No actual STX transfer implementation for assessor stakes (commented out)
- Limited to 50 properties per owner
- Fixed voting period and consensus parameters

## Development Status

This contract provides a complete foundation for decentralized property assessment disputes. Future enhancements may include:

- Dynamic voting periods based on dispute complexity
- Assessor reputation-based voting weights
- Integration with external property data sources
- Mobile-friendly frontend interface
- Multi-jurisdiction support

## License

[Add appropriate license information]

## Contributing

[Add contribution guidelines]

## Support

[Add support contact information]