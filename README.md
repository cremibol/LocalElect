# LocalElect

A transparent, blockchain-based voting system for mayoral campaigns and municipal referendum processes built on the Stacks blockchain using Clarity smart contracts.

## Description

LocalElect provides a secure, immutable, and transparent platform for conducting local elections and referendums. The system supports both mayoral elections with multiple candidates and yes/no referendum voting, ensuring electoral integrity through blockchain technology.

## Features

- **Dual Election Types**: Support for both mayoral elections and municipal referendums
- **Transparent Voting**: All votes are recorded immutably on the blockchain
- **Fraud Prevention**: Built-in mechanisms to prevent double voting
- **Flexible Duration**: Elections can be configured with custom duration in blocks
- **Real-time Results**: Live vote counting and result tracking
- **Candidate Management**: Dynamic candidate registration for mayoral elections
- **Creator Controls**: Election creators can manage their elections
- **Time-based Validation**: Elections automatically start and end based on block height

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity v2
- **Epoch**: 2.5
- **Testing Framework**: Vitest with Clarinet SDK
- **Development Environment**: Clarinet

## Installation

### Prerequisites

- Node.js (v16 or higher)
- Clarinet CLI
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd LocalElect
```

2. Navigate to the contract directory:
```bash
cd LocalElect_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
npm test
```

## Usage Examples

### Creating a Mayoral Election

```clarity
;; Create a mayoral election lasting 1000 blocks
(contract-call? .LocalElect create-mayoral-election
  "Mayor Election 2024"
  "Election for the position of city mayor"
  u1000)
```

### Adding Candidates

```clarity
;; Add a candidate to election ID 1
(contract-call? .LocalElect add-candidate
  u1
  "John Smith"
  "Experienced city council member focused on infrastructure")
```

### Voting for a Candidate

```clarity
;; Vote for candidate 1 in election 1
(contract-call? .LocalElect vote-candidate u1 u1)
```

### Creating a Referendum

```clarity
;; Create a referendum on a local issue
(contract-call? .LocalElect create-referendum
  "Park Development Bond"
  "Should the city issue a $5M bond for new park development?"
  u2000)
```

### Voting on a Referendum

```clarity
;; Vote yes on referendum (election ID 2)
(contract-call? .LocalElect vote-referendum u2 true)
```

## Contract Functions Documentation

### Public Functions

#### Election Management

- **`create-mayoral-election(title, description, duration-blocks)`**
  - Creates a new mayoral election
  - Returns: Election ID
  - Parameters: Title (100 chars), description (500 chars), duration in blocks

- **`create-referendum(title, description, duration-blocks)`**
  - Creates a new referendum
  - Returns: Election ID
  - Parameters: Title (100 chars), description (500 chars), duration in blocks

- **`add-candidate(election-id, name, description)`**
  - Adds a candidate to a mayoral election
  - Returns: Candidate ID
  - Parameters: Election ID, candidate name (50 chars), description (200 chars)

- **`end-election(election-id)`**
  - Ends an active election (creator only or after end block)
  - Returns: Success boolean

#### Voting Functions

- **`vote-candidate(election-id, candidate-id)`**
  - Vote for a specific candidate in mayoral election
  - Returns: Success boolean
  - Restrictions: One vote per address per election

- **`vote-referendum(election-id, vote-yes)`**
  - Vote on a referendum (true for yes, false for no)
  - Returns: Success boolean
  - Restrictions: One vote per address per election

### Read-Only Functions

#### Election Information

- **`get-election(election-id)`** - Retrieve election details
- **`get-candidate(election-id, candidate-id)`** - Get candidate information
- **`get-referendum-results(election-id)`** - Get referendum vote counts
- **`get-election-count()`** - Get total number of elections created
- **`get-candidate-count(election-id)`** - Get number of candidates in election

#### Voting Status

- **`has-voted(election-id, voter)`** - Check if address has voted
- **`get-vote-choice(election-id, voter)`** - Get voter's choice details
- **`is-election-ongoing(election-id)`** - Check if election is currently active
- **`get-election-results(election-id)`** - Get comprehensive election results

### Error Codes

- `u100` - ERR_UNAUTHORIZED: Insufficient permissions
- `u101` - ERR_ELECTION_NOT_FOUND: Election does not exist
- `u102` - ERR_ELECTION_NOT_ACTIVE: Election is not active
- `u103` - ERR_ALREADY_VOTED: Address has already voted
- `u104` - ERR_INVALID_CANDIDATE: Candidate does not exist
- `u105` - ERR_ELECTION_ENDED: Election voting period has ended
- `u106` - ERR_ELECTION_NOT_ENDED: Election has not ended yet

## Deployment Guide

### Local Development

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy contract:
```clarity
::deploy_contract LocalElect
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`
2. Deploy using Clarinet:
```bash
clarinet publish --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`
2. Deploy to mainnet:
```bash
clarinet publish --mainnet
```

## Security Notes

### Access Controls
- Only election creators can add candidates to their mayoral elections
- Elections automatically enforce time-based constraints
- Double voting prevention through voter tracking

### Immutability
- All votes are permanently recorded on the blockchain
- Election results cannot be altered after voting occurs
- Transparent audit trail for all electoral activities

### Best Practices
- Verify election parameters before creation
- Ensure adequate voting duration for participation
- Test thoroughly on testnet before mainnet deployment
- Consider gas costs for voters when setting election parameters

### Known Limitations
- Elections cannot be modified after creation
- No candidate removal mechanism once added
- Fixed referendum format (yes/no only)
- Block-based timing may not align perfectly with calendar dates

## Testing

Run the test suite:
```bash
npm test
```

Run tests with coverage and cost analysis:
```bash
npm run test:report
```

Watch mode for development:
```bash
npm run test:watch
```

## License

This project is licensed under the ISC License.

## Contributing

1. Fork the repository
2. Create a feature branch
3. Implement changes with tests
4. Submit a pull request

## Support

For questions or issues, please open an issue in the repository or contact the development team.