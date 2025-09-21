# EcoGrants

A transparent funding system for environmental initiatives and sustainability research projects built on the Stacks blockchain using Clarity smart contracts.

## Overview

EcoGrants enables the creation, review, funding, and tracking of environmental projects with complete transparency. The platform allows environmental researchers, NGOs, and sustainability advocates to submit grant proposals, while community members and organizations can fund approved projects and track their progress through milestone-based reporting.

## Features

- **Proposal Submission**: Submit detailed grant proposals with title, description, category, funding amount, and project duration
- **Decentralized Review Process**: Authorized reviewers can approve or reject proposals
- **Community Funding**: Multiple contributors can fund approved proposals
- **Milestone Tracking**: Project creators can add and complete milestones with fund releases
- **Progress Monitoring**: Track completion percentage and project status
- **Transparent Funding**: All contributions and fund allocations are recorded on-chain
- **Role-Based Access Control**: Different permissions for contract owner, reviewers, and applicants
- **Project Categories**: Organize proposals by environmental focus areas

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity 2.0
- **Epoch**: 2.5
- **Test Framework**: Vitest with Clarinet SDK
- **Development Environment**: Clarinet

## Project Structure

```
EcoGrants_contract/
├── contracts/
│   └── EcoGrants.clar          # Main smart contract
├── tests/
│   └── EcoGrants.test.ts       # Test suite
├── settings/
│   ├── Devnet.toml            # Development network settings
│   ├── Testnet.toml           # Testnet configuration
│   └── Mainnet.toml           # Mainnet configuration
├── Clarinet.toml              # Project configuration
├── package.json               # Node.js dependencies
└── vitest.config.js           # Test configuration
```

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Stacks smart contract development tool
- [Node.js](https://nodejs.org/) (v16 or higher)
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd EcoGrants
```

2. Install dependencies:
```bash
cd EcoGrants_contract
npm install
```

3. Run tests:
```bash
npm test
```

4. Start local development environment:
```bash
clarinet console
```

## Usage Examples

### Contract Deployment

Deploy the contract using Clarinet:

```bash
clarinet deploy --testnet
```

### Adding Authorized Reviewers

Only the contract owner can add reviewers:

```clarity
(contract-call? .EcoGrants add-reviewer 'ST1REVIEWER123...)
```

### Submitting a Proposal

Any user can submit a grant proposal:

```clarity
(contract-call? .EcoGrants submit-proposal
  "Solar Panel Installation Project"
  "Installing solar panels in rural communities to provide clean energy access"
  "renewable-energy"
  u100000  ;; 100,000 STX requested
  u52560   ;; ~1 year duration in blocks
)
```

### Reviewing Proposals

Authorized reviewers can approve or reject proposals:

```clarity
;; Approve proposal
(contract-call? .EcoGrants review-proposal u1 true)

;; Reject proposal
(contract-call? .EcoGrants review-proposal u1 false)
```

### Funding Projects

Contributors can fund approved proposals:

```clarity
(contract-call? .EcoGrants fund-proposal u1 u25000) ;; Fund 25,000 STX
```

### Adding Milestones

Project applicants can add milestones to funded projects:

```clarity
(contract-call? .EcoGrants add-milestone
  u1  ;; proposal-id
  "Phase 1: Site Survey"
  "Complete environmental impact assessment and site preparation"
  u8760   ;; target completion block
  u20000  ;; funds to release upon completion
)
```

### Completing Milestones

Mark milestones as completed to release funds:

```clarity
(contract-call? .EcoGrants complete-milestone u1)
```

## Contract Functions Documentation

### Public Functions

#### Administrative Functions

- `add-reviewer(reviewer: principal)` - Add authorized reviewer (owner only)
- `remove-reviewer(reviewer: principal)` - Remove reviewer authorization (owner only)

#### Proposal Management

- `submit-proposal(title, description, category, amount-requested, duration-blocks)` - Submit new proposal
- `review-proposal(proposal-id, approve)` - Approve/reject proposal (reviewers only)
- `fund-proposal(proposal-id, amount)` - Fund approved proposal
- `update-completion-percentage(proposal-id, percentage)` - Update project progress (applicant only)

#### Milestone Management

- `add-milestone(proposal-id, title, description, target-block, funds-to-release)` - Add project milestone
- `complete-milestone(milestone-id)` - Mark milestone complete and release funds

### Read-Only Functions

- `get-proposal(proposal-id)` - Get proposal details
- `get-milestone(milestone-id)` - Get milestone information
- `get-proposal-milestones(proposal-id)` - Get all milestones for a proposal
- `is-authorized-reviewer(user)` - Check reviewer authorization
- `get-funding-contribution(contributor, proposal-id)` - Get user's contribution to specific proposal
- `get-total-contributions(contributor)` - Get user's total contributions
- `get-contract-stats()` - Get overall contract statistics
- `get-proposal-count()` - Get total number of proposals
- `is-proposal-expired(proposal-id)` - Check if proposal has expired

## Proposal Status Flow

```
PENDING (0) → APPROVED (1) → FUNDED (3) → COMPLETED (4)
             ↓
           REJECTED (2)
             ↓
           CANCELLED (5)
```

## Data Structures

### Proposal
```clarity
{
  applicant: principal,
  title: string-ascii 100,
  description: string-ascii 500,
  category: string-ascii 50,
  amount-requested: uint,
  duration-blocks: uint,
  submission-block: uint,
  status: uint,
  approved-by: optional principal,
  amount-funded: uint,
  completion-percentage: uint
}
```

### Milestone
```clarity
{
  proposal-id: uint,
  title: string-ascii 100,
  description: string-ascii 300,
  target-block: uint,
  completion-block: optional uint,
  is-completed: bool,
  funds-released: uint
}
```

## Error Codes

- `u1000`: Unauthorized access
- `u1001`: Proposal not found
- `u1002`: Invalid amount
- `u1003`: Proposal already funded
- `u1004`: Proposal not approved
- `u1005`: Insufficient funds
- `u1006`: Milestone not found
- `u1007`: Invalid status
- `u1008`: Proposal expired

## Deployment Guide

### Local Development

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy contract:
```clarity
::deploy_contracts
```

3. Interact with functions:
```clarity
(contract-call? .EcoGrants get-contract-stats)
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`
2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`
2. Ensure thorough testing on testnet
3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

## Security Considerations

### Access Controls
- Contract owner has exclusive rights to add/remove reviewers
- Only authorized reviewers can approve/reject proposals
- Only proposal applicants can manage their own milestones and updates
- Funding is open to all users but recorded transparently

### Validation Checks
- Amount validation prevents zero or negative funding
- Status checks ensure proper proposal flow
- Expiration checks prevent funding of expired proposals
- Maximum milestone limits (10 per proposal)

### Fund Safety
- Funds are tracked but not held by the contract (simulation model)
- All transactions are recorded on-chain for transparency
- No direct fund transfers - relies on external payment mechanisms

### Best Practices
- Always verify proposal details before funding
- Monitor milestone progress for funded projects
- Use appropriate block duration estimates for project timelines
- Regularly review authorized reviewer list

## Testing

Run the test suite:

```bash
npm test
```

Run tests with coverage:

```bash
npm run test:report
```

Watch mode for development:

```bash
npm run test:watch
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Add tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

This project is licensed under the ISC License.

## Version History

- **v1.0.0**: Initial release with core proposal, review, funding, and milestone functionality