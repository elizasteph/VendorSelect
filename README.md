# VendorSelect

A decentralized procurement democracy platform built on the Stacks blockchain that enables transparent supplier evaluation and contract award decisions through democratic voting mechanisms.

## Overview

VendorSelect revolutionizes procurement processes by implementing a transparent, blockchain-based system where vendors can register, apply for contracts, and be selected through democratic voting. The platform ensures fairness, transparency, and accountability in supplier selection while maintaining vendor reputation tracking.

## Features

- **Vendor Registration System**: Vendors can register with detailed profiles including contact information, descriptions, and reputation scores
- **Proposal Management**: Create procurement proposals with budget, deadline, and stakeholder authorization
- **Democratic Voting**: Weighted voting system for authorized stakeholders to select vendors
- **Multi-phase Process**: Structured workflow from registration through voting to closure
- **Reputation Tracking**: Dynamic vendor reputation scoring based on contract performance
- **Stake-based Proposals**: Proposal creators must stake STX tokens to prevent spam
- **Transparent Applications**: Vendors submit detailed proposals with pricing and timelines

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity v2
- **Epoch**: 2.5
- **Minimum Stake**: 1 STX (1,000,000 microSTX) for proposal creation

### Contract Architecture

The contract implements several key data structures:

- **Vendors Map**: Stores vendor profiles with reputation and activity status
- **Proposals Map**: Manages procurement proposals through different phases
- **Vendor Applications**: Links vendors to specific proposals with their bids
- **Votes Map**: Records all voting activity with weights and timestamps
- **Authorized Voters**: Controls who can vote on each proposal with assigned weights

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) CLI tool
- Node.js and npm (for development tools)
- Stacks Wallet for testnet/mainnet deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd VendorSelect
```

2. Navigate to the contract directory:
```bash
cd VendorSelect_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify contract syntax:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Vendor Registration

```clarity
;; Register as a vendor
(contract-call? .VendorSelect register-vendor
  "TechCorp Solutions"
  "contact@techcorp.com"
  "Full-stack development and IT consulting services")
```

### Creating a Proposal

```clarity
;; Create a procurement proposal
(contract-call? .VendorSelect create-proposal
  "Website Development"
  "Need a new corporate website with modern design and CMS"
  u5000000000  ;; 5000 STX budget
  u1000        ;; Deadline at block 1000
  (list 'SP1... 'SP2... 'SP3...)  ;; Authorized voters
  (list u100 u200 u300))          ;; Voting weights
```

### Vendor Application

```clarity
;; Apply for a proposal
(contract-call? .VendorSelect apply-for-proposal
  u1  ;; proposal-id
  "We propose a modern React-based website with headless CMS"
  u4500000000  ;; Quoted price: 4500 STX
  u30)         ;; 30 block delivery timeline
```

### Voting Process

```clarity
;; Vote for a vendor
(contract-call? .VendorSelect vote-for-vendor
  u1  ;; proposal-id
  u1) ;; vendor-id
```

## Contract Functions

### Public Functions

#### Vendor Management
- `register-vendor(name, contact, description)` - Register a new vendor
- `update-vendor-reputation(vendor-id, reputation-delta)` - Update vendor reputation

#### Proposal Management
- `create-proposal(title, description, budget, deadline, voters, weights)` - Create procurement proposal
- `start-voting(proposal-id)` - Transition proposal from registration to voting phase
- `close-voting(proposal-id)` - Close voting and finalize proposal

#### Application & Voting
- `apply-for-proposal(proposal-id, details, price, timeline)` - Vendor applies for proposal
- `vote-for-vendor(proposal-id, vendor-id)` - Cast vote for vendor

### Read-Only Functions

- `get-vendor(vendor-id)` - Retrieve vendor details
- `get-proposal(proposal-id)` - Get proposal information
- `get-vendor-application(proposal-id, vendor-id)` - Get application details
- `get-vote(proposal-id, vendor-id, voter)` - Retrieve vote information
- `get-voter-auth(proposal-id, voter)` - Check voter authorization
- `get-vendor-by-owner(owner)` - Get vendor ID by owner principal

### Proposal Phases

1. **Registration Phase** (`PHASE_REGISTRATION = 0`): Vendors can apply
2. **Voting Phase** (`PHASE_VOTING = 1`): Authorized voters cast votes
3. **Closed Phase** (`PHASE_CLOSED = 2`): Voting completed, results finalized

## Deployment Guide

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`
2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`
2. Ensure thorough testing on testnet
3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

## Security Considerations

### Access Controls
- Only contract owner can update vendor reputations
- Proposal creators control voting phase transitions
- Vendor owners can only manage their own vendor profiles

### Economic Security
- Minimum stake requirement (1 STX) prevents spam proposals
- Stakes are returned upon proper proposal closure
- Reputation system incentivizes good vendor behavior

### Voting Integrity
- One vote per authorized voter per proposal
- Weighted voting system allows stakeholder influence proportional to their stake
- Votes are immutable once cast

### Data Validation
- Input validation on all user-provided data
- Deadline enforcement prevents late applications/votes
- Phase transition controls ensure proper workflow

## Error Codes

- `ERR_UNAUTHORIZED (100)` - Caller not authorized for action
- `ERR_NOT_FOUND (101)` - Requested resource not found
- `ERR_ALREADY_EXISTS (102)` - Resource already exists
- `ERR_INVALID_PROPOSAL (103)` - Proposal parameters invalid
- `ERR_VOTING_CLOSED (104)` - Voting phase not active
- `ERR_ALREADY_VOTED (105)` - Voter already cast vote
- `ERR_INSUFFICIENT_STAKE (106)` - Insufficient stake for proposal

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Ensure all tests pass
6. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For questions or support, please open an issue in the GitHub repository or contact the development team.