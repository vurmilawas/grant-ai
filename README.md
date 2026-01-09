A decentralized platform for funding ethical AI model research through community-driven grants using Stacks blockchain and Clarity smart contracts.

## Overview

GrantAI is a decentralized autonomous grants system designed to fund ethical AI research projects. The platform enables researchers to submit grant proposals, allows the community to vote on proposals, and facilitates transparent funding distribution for approved projects.

## Core Features

### 🎯 Grant Proposal System
- Submit detailed research proposals with funding requirements
- Specify research objectives, methodologies, and expected outcomes
- Set milestone-based funding schedules

### 🗳️ Community Governance
- Decentralized voting on grant proposals
- Stake-weighted voting mechanism
- Transparent proposal evaluation process

### 💰 Funding Management
- Secure STX token-based funding pools
- Automated milestone-based fund release
- Transparent fund tracking and reporting

### 📊 Progress Tracking
- Milestone submission and verification
- Research progress reporting
- Community oversight of funded projects

## Smart Contract Architecture

### Core Functions

#### Proposal Management
- `submit-proposal`: Submit new grant proposals
- `get-proposal`: Retrieve proposal details
- `update-proposal-status`: Update proposal status

#### Voting System
- `vote-on-proposal`: Cast votes on proposals
- `get-vote-status`: Check voting results
- `calculate-voting-power`: Determine voting weight

#### Fund Management
- `contribute-funds`: Add funds to grant pool
- `release-milestone-payment`: Release funds for completed milestones
- `withdraw-funds`: Emergency fund withdrawal

#### Progress Tracking
- `submit-milestone`: Report milestone completion
- `verify-milestone`: Verify milestone completion
- `get-project-progress`: Track project status

## Getting Started

### Prerequisites
- [Clarinet CLI](https://docs.hiro.so/clarinet/installation)
- Stacks wallet
- STX tokens for participation

### Installation
```bash
git clone [repository-url]
cd grant-ai
clarinet check
clarinet test
```

### Usage

1. **Submit Proposals**: Researchers submit detailed grant proposals
2. **Community Voting**: Stakeholders vote on proposals 
3. **Fund Allocation**: Approved proposals receive funding
4. **Milestone Tracking**: Projects report progress and receive milestone payments
5. **Community Oversight**: Transparent tracking and reporting

## Contract Functions

### Public Functions
- Submit and manage grant proposals
- Vote on active proposals  
- Contribute to funding pools
- Track project progress

### Read-Only Functions
- Query proposal details
- Check voting status
- View funding information
- Monitor project milestones

## Data Structures

### Proposals
- Unique proposal ID
- Researcher principal
- Funding amount requested
- Research description
- Milestone structure
- Voting status

### Votes
- Voter principal
- Proposal ID
- Vote choice (approve/reject)
- Voting power/weight

### Milestones
- Milestone ID
- Associated proposal
- Completion status
- Verification status
- Payment amount

## Security Features

- Access control for critical functions
- Input validation and error handling
- Secure fund management
- Transparent voting mechanism

## Testing

Run the test suite:
```bash
clarinet test
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make changes and add tests
4. Submit a pull request

## License

MIT License - See LICENSE file for details

## Support

For questions and support, please open an issue in the repository.

---

**GrantAI** - Empowering ethical AI research through decentralized grants