# ValuationDAO

A decentralized arbitration contract for property valuation disputes using expert validators and on-chain evidence submission for taxation fairness determination.

## Overview

ValuationDAO is a Clarity smart contract built on the Stacks blockchain that enables transparent, decentralized resolution of property valuation disputes. The system allows property owners to challenge tax assessments and have them reviewed by a panel of expert validators through an on-chain voting mechanism.

## Features

- **Expert Validator Network**: Curated network of validators who review and vote on property valuation disputes
- **Evidence-Based Disputes**: On-chain evidence submission system supporting cryptographic proof hashes
- **Multi-Phase Dispute Resolution**: Structured workflow from dispute creation through evidence submission, voting, and resolution
- **Transparent Voting**: Public, verifiable voting system with clear consensus mechanisms
- **Reputation Tracking**: Validator reputation and participation metrics tracked on-chain
- **Configurable Parameters**: Adjustable voting periods and validator requirements
- **Time-Bound Voting**: Automated voting deadlines based on block height (approximately 24-hour default period)

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity v3
- **Default Voting Period**: 144 blocks (approximately 24 hours at 10-minute blocks)
- **Minimum Validators**: Configurable (default: 3)
- **Evidence Storage**: IPFS/cryptographic hash references on-chain

### Dispute Lifecycle

1. **Open** (status: 1) - Dispute created, evidence can be submitted
2. **Voting** (status: 2) - Active voting period for validators
3. **Resolved** (status: 3) - Voting completed, final valuation determined
4. **Closed** (status: 4) - Administratively closed

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or later
- Node.js v16.0.0 or later (optional, for testing)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/yourusername/ValuationDAO.git
cd ValuationDAO
```

2. Navigate to the contract directory:
```bash
cd ValuationDAO_contract
```

3. Install dependencies:
```bash
clarinet integrate
```

4. Run tests:
```bash
clarinet test
```

5. Check contract syntax:
```bash
clarinet check
```

## Usage Examples

### For Contract Owners

#### Register a Validator

```clarity
(contract-call? .ValuationDAO register-validator 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### Configure System Parameters

```clarity
;; Set minimum validators
(contract-call? .ValuationDAO set-min-validators u5)

;; Set voting period (in blocks)
(contract-call? .ValuationDAO set-voting-period u288) ;; ~48 hours
```

### For Property Owners

#### Create a Dispute

```clarity
(contract-call? .ValuationDAO create-dispute
  "PROPERTY-2024-001"     ;; property-id
  u500000                 ;; initial-valuation (in microstacks)
  u400000)                ;; disputed-valuation (in microstacks)
```

#### Submit Evidence

```clarity
(contract-call? .ValuationDAO submit-evidence
  u1                                              ;; dispute-id
  0x1234567890abcdef1234567890abcdef12345678      ;; evidence-hash
  u"Recent comparable sales show lower values")  ;; description
```

#### Start Voting

```clarity
(contract-call? .ValuationDAO start-voting u1)  ;; dispute-id
```

### For Validators

#### Cast a Vote

```clarity
;; Vote in favor of disputed valuation
(contract-call? .ValuationDAO cast-vote u1 true)

;; Vote in favor of initial valuation
(contract-call? .ValuationDAO cast-vote u1 false)
```

### Query Functions

#### Get Dispute Information

```clarity
(contract-call? .ValuationDAO get-dispute u1)
```

#### Check Validator Status

```clarity
(contract-call? .ValuationDAO is-active-validator 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### Get Dispute Results

```clarity
(contract-call? .ValuationDAO get-dispute-result u1)
```

#### View Evidence

```clarity
(contract-call? .ValuationDAO get-evidence u1 u1)  ;; dispute-id, evidence-id
```

## Contract Functions Documentation

### Public Functions

#### Administrative Functions

**`register-validator`**
- **Access**: Contract owner only
- **Parameters**: `validator` (principal)
- **Description**: Registers a new expert validator
- **Returns**: `(response bool uint)`

**`deactivate-validator`**
- **Access**: Contract owner only
- **Parameters**: `validator` (principal)
- **Description**: Deactivates an existing validator
- **Returns**: `(response bool uint)`

**`set-min-validators`**
- **Access**: Contract owner only
- **Parameters**: `new-min` (uint)
- **Description**: Updates minimum validator requirement
- **Returns**: `(response bool uint)`

**`set-voting-period`**
- **Access**: Contract owner only
- **Parameters**: `new-period` (uint)
- **Description**: Updates voting period in blocks
- **Returns**: `(response bool uint)`

**`close-dispute`**
- **Access**: Contract owner only
- **Parameters**: `dispute-id` (uint)
- **Description**: Administratively closes a dispute
- **Returns**: `(response bool uint)`

#### Dispute Management Functions

**`create-dispute`**
- **Access**: Public
- **Parameters**:
  - `property-id` (string-ascii 64)
  - `initial-valuation` (uint)
  - `disputed-valuation` (uint)
- **Description**: Creates a new property valuation dispute
- **Returns**: `(response uint uint)` - Returns dispute ID on success
- **Validations**: Both valuations must be greater than 0 and different

**`submit-evidence`**
- **Access**: Public
- **Parameters**:
  - `dispute-id` (uint)
  - `evidence-hash` (buff 32)
  - `description` (string-utf8 256)
- **Description**: Submits evidence for an open or voting dispute
- **Returns**: `(response uint uint)` - Returns evidence ID on success

**`start-voting`**
- **Access**: Contract owner or dispute owner
- **Parameters**: `dispute-id` (uint)
- **Description**: Transitions dispute from open to voting phase
- **Returns**: `(response bool uint)`

**`cast-vote`**
- **Access**: Active validators only
- **Parameters**:
  - `dispute-id` (uint)
  - `vote-for-disputed` (bool)
- **Description**: Records validator vote on dispute
- **Returns**: `(response bool uint)`
- **Validations**: Validator must be active, voting must be open, no duplicate votes

**`resolve-dispute`**
- **Access**: Public
- **Parameters**: `dispute-id` (uint)
- **Description**: Resolves dispute after voting deadline
- **Returns**: `(response bool uint)`
- **Logic**: Final valuation determined by majority vote

### Read-Only Functions

**`get-dispute`**
- **Parameters**: `dispute-id` (uint)
- **Returns**: Full dispute details including status, votes, and valuations

**`get-validator`**
- **Parameters**: `validator` (principal)
- **Returns**: Validator information including reputation and participation

**`get-evidence`**
- **Parameters**: `dispute-id` (uint), `evidence-id` (uint)
- **Returns**: Evidence details including hash and submitter

**`get-vote`**
- **Parameters**: `dispute-id` (uint), `validator` (principal)
- **Returns**: Vote information for specific validator on dispute

**`get-evidence-count`**
- **Parameters**: `dispute-id` (uint)
- **Returns**: Total evidence submissions for dispute

**`get-dispute-nonce`**
- **Returns**: Current dispute counter (total disputes created)

**`get-min-validators`**
- **Returns**: Current minimum validator requirement

**`get-voting-period`**
- **Returns**: Current voting period in blocks

**`is-active-validator`**
- **Parameters**: `validator` (principal)
- **Returns**: Boolean indicating if address is active validator

**`get-dispute-result`**
- **Parameters**: `dispute-id` (uint)
- **Returns**: Dispute outcome summary with status and vote counts

### Error Codes

- `u100` - `err-owner-only`: Caller is not contract owner
- `u101` - `err-not-found`: Resource not found
- `u102` - `err-already-exists`: Resource already exists
- `u103` - `err-unauthorized`: Caller lacks permission
- `u104` - `err-invalid-status`: Invalid dispute status for operation
- `u105` - `err-already-voted`: Validator has already voted
- `u106` - `err-not-validator`: Caller is not registered/active validator
- `u107` - `err-dispute-closed`: Dispute is closed or voting ended
- `u108` - `err-invalid-valuation`: Invalid valuation amount

## Deployment Guide

### Development Environment

1. Configure your development network in `settings/Devnet.toml`:
```toml
[network]
name = "devnet"
```

2. Deploy using Clarinet console:
```bash
clarinet console
```

3. In the console:
```clarity
(contract-call? .ValuationDAO get-dispute-nonce)
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy contract:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

3. Verify deployment:
```bash
clarinet deployments status --testnet
```

### Mainnet Deployment

1. Review and configure `settings/Mainnet.toml`

2. Conduct thorough security audit

3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

4. Verify contract on explorer:
- Visit [Stacks Explorer](https://explorer.stacks.co/)
- Search for your contract address

### Post-Deployment Steps

1. Register initial validators:
```clarity
(contract-call? .ValuationDAO register-validator 'VALIDATOR-ADDRESS-1)
(contract-call? .ValuationDAO register-validator 'VALIDATOR-ADDRESS-2)
```

2. Configure system parameters:
```clarity
(contract-call? .ValuationDAO set-min-validators u3)
(contract-call? .ValuationDAO set-voting-period u144)
```

3. Test with sample dispute in non-production environment

## Security Notes

### Access Control

- **Contract Owner Privileges**: The deployer address has exclusive rights to:
  - Register and deactivate validators
  - Configure system parameters
  - Administratively close disputes
  - Consider implementing multi-signature control for production deployments

### Validator Security

- **Registration**: Only contract owner can register validators, preventing unauthorized participation
- **Deactivation**: Inactive validators cannot cast votes but retain historical participation data
- **Vote Integrity**: Once cast, votes cannot be changed or removed

### Dispute Integrity

- **Immutable Evidence**: Evidence submissions are permanent and tamper-proof
- **Time-Locked Voting**: Voting deadlines enforce time-bound decision making
- **No Duplicate Votes**: Each validator can vote only once per dispute
- **Status Progression**: Disputes follow enforced state transitions

### Best Practices

1. **Evidence Storage**: Store actual evidence files off-chain (IPFS recommended) and only submit cryptographic hashes on-chain
2. **Valuation Units**: Use consistent units (microstacks) for all valuations
3. **Block Time Variance**: Account for Stacks block time variability when setting voting periods
4. **Gas Costs**: Consider transaction costs when submitting evidence or creating disputes
5. **Validator Selection**: Carefully vet validators for expertise and reputation before registration

### Known Limitations

- No mechanism for slashing malicious validators
- Final valuations are determined by simple majority (no weighted voting)
- No appeal mechanism once dispute is resolved
- Evidence cannot be removed or updated after submission
- Voting period cannot be extended once started

### Audit Recommendations

Before mainnet deployment:
- Conduct formal security audit by qualified Clarity auditors
- Perform comprehensive unit and integration testing
- Test all edge cases and error conditions
- Validate gas costs for all operations
- Review access control mechanisms
- Test dispute resolution under various vote distribution scenarios

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write comprehensive tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with detailed description

## License

This project is licensed under the MIT License.

## Support

For questions, issues, or feature requests:
- Open an issue on GitHub
- Review existing documentation in `/ValuationDAO_contract`
- Consult Clarity documentation: https://docs.stacks.co/clarity

## Acknowledgments

Built with Clarinet and the Stacks blockchain ecosystem.
