# CivicChain

A decentralized governance protocol enabling transparent municipal voting, local ballot measures, and civic participation on the Stacks blockchain.

## Overview

CivicChain is a smart contract-based governance system designed to facilitate democratic participation at the municipal level. The protocol enables citizens to register as voters, create ballot measures, cast votes, delegate voting power, and execute proposals in a transparent and immutable manner.

## Features

- **Citizen Registration**: Register voters with municipality affiliation
- **Proposal Creation**: Create ballot measures with custom options and voting duration
- **Secure Voting**: Cast votes with built-in validation and duplicate prevention
- **Vote Delegation**: Delegate voting power to trusted representatives
- **Transparent Results**: Track votes and proposal outcomes on-chain
- **Multi-Option Ballots**: Support for up to 10 voting options per proposal
- **Time-Based Voting**: Configurable voting periods based on block height
- **Municipality Scoping**: Organize proposals by local jurisdiction

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 3
- **Epoch**: Latest
- **Contract Name**: CivicChain

### Data Structures

#### Citizens Map
Stores registered voter information:
- `registered-at`: Block height at registration
- `municipality`: Geographic jurisdiction (max 50 characters)
- `active`: Registration status

#### Proposals Map
Stores ballot measure details:
- `title`: Proposal title (max 100 characters)
- `description`: Detailed description (max 500 characters)
- `proposer`: Principal who created the proposal
- `municipality`: Jurisdiction for the proposal
- `start-block`: Voting start block height
- `end-block`: Voting end block height
- `options-count`: Number of voting options
- `total-votes`: Total votes cast
- `executed`: Whether proposal has been finalized
- `passed`: Whether proposal passed

#### Proposal Options Map
Stores voting options for each proposal:
- `name`: Option description
- `vote-count`: Number of votes received

#### Votes Map
Tracks individual votes:
- `option-id`: Selected option
- `voted-at`: Block height when vote was cast

#### Delegations Map
Manages vote delegation:
- `delegate-to`: Principal receiving delegated vote
- `active`: Delegation status

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for mainnet/testnet deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd CivicChain
```

2. Navigate to the contract directory:
```bash
cd CivicChain_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run the Clarinet console:
```bash
clarinet console
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Register as a Citizen

```clarity
(contract-call? .CivicChain register-citizen "San Francisco")
```

### Create a Proposal

```clarity
(contract-call? .CivicChain create-proposal
  u"Fund New Community Center"
  u"Proposal to allocate $2M for construction of a new community center in downtown area"
  "San Francisco"
  u1440  ;; Voting duration in blocks (~10 days)
  (list u"Yes" u"No" u"Abstain")
)
```

### Cast a Vote

```clarity
(contract-call? .CivicChain cast-vote
  u0     ;; proposal-id
  u0     ;; option-id (0 = Yes)
)
```

### Delegate Voting Power

```clarity
(contract-call? .CivicChain delegate-vote 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Revoke Delegation

```clarity
(contract-call? .CivicChain revoke-delegation)
```

### Execute Proposal (Finalize Results)

```clarity
(contract-call? .CivicChain execute-proposal u0)
```

### Query Citizen Information

```clarity
(contract-call? .CivicChain get-citizen 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Get Proposal Details

```clarity
(contract-call? .CivicChain get-proposal u0)
```

### Check Voting Status

```clarity
(contract-call? .CivicChain has-voted u0 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Check if Proposal is Active

```clarity
(contract-call? .CivicChain is-proposal-active u0)
```

## Contract Functions Documentation

### Public Functions

#### `register-citizen`
Registers a new citizen/voter in the system.

**Parameters:**
- `municipality` (string-ascii 50): The municipality where the citizen resides

**Returns:** `(response bool uint)`

**Errors:**
- `err-already-registered (u106)`: Citizen is already registered

---

#### `deactivate-citizen`
Deactivates the caller's citizen registration.

**Parameters:** None

**Returns:** `(response bool uint)`

**Errors:**
- `err-not-registered (u107)`: Caller is not registered

---

#### `create-proposal`
Creates a new ballot measure/proposal.

**Parameters:**
- `title` (string-utf8 100): Proposal title
- `description` (string-utf8 500): Detailed description
- `municipality` (string-ascii 50): Target municipality
- `voting-duration` (uint): Duration in blocks
- `options` (list 10 string-utf8): Voting options (max 10)

**Returns:** `(response uint uint)` - Returns the proposal ID

**Errors:**
- `err-not-registered (u107)`: Caller is not registered
- `err-unauthorized (u105)`: Caller is not an active citizen
- `err-invalid-option (u108)`: No options provided

---

#### `cast-vote`
Cast a vote on an active proposal.

**Parameters:**
- `proposal-id` (uint): ID of the proposal
- `option-id` (uint): Selected option index

**Returns:** `(response bool uint)`

**Errors:**
- `err-not-found (u101)`: Proposal does not exist
- `err-not-registered (u107)`: Voter is not registered
- `err-unauthorized (u105)`: Voter is not active
- `err-already-voted (u102)`: Voter has already voted
- `err-voting-not-started (u104)`: Voting has not started
- `err-voting-closed (u103)`: Voting period has ended
- `err-invalid-option (u108)`: Invalid option ID

---

#### `delegate-vote`
Delegate voting power to another registered citizen.

**Parameters:**
- `delegate-to` (principal): Address of the delegate

**Returns:** `(response bool uint)`

**Errors:**
- `err-not-registered (u107)`: Caller or delegate is not registered
- `err-unauthorized (u105)`: Caller or delegate is not active, or self-delegation attempted

---

#### `revoke-delegation`
Revoke an active delegation.

**Parameters:** None

**Returns:** `(response bool uint)`

**Errors:**
- `err-not-found (u101)`: No active delegation found

---

#### `execute-proposal`
Finalize a proposal after voting ends.

**Parameters:**
- `proposal-id` (uint): ID of the proposal

**Returns:** `(response bool uint)`

**Errors:**
- `err-not-found (u101)`: Proposal does not exist
- `err-voting-closed (u103)`: Voting period has not ended
- `err-unauthorized (u105)`: Proposal already executed

---

### Read-Only Functions

#### `get-citizen`
Retrieve citizen registration information.

**Parameters:**
- `citizen` (principal): Address of the citizen

**Returns:** `(response (optional {...}) uint)`

---

#### `get-proposal`
Retrieve proposal details.

**Parameters:**
- `proposal-id` (uint): ID of the proposal

**Returns:** `(response (optional {...}) uint)`

---

#### `get-proposal-option`
Retrieve specific voting option details.

**Parameters:**
- `proposal-id` (uint): ID of the proposal
- `option-id` (uint): ID of the option

**Returns:** `(response (optional {...}) uint)`

---

#### `has-voted`
Check if a voter has cast a vote on a proposal.

**Parameters:**
- `proposal-id` (uint): ID of the proposal
- `voter` (principal): Address of the voter

**Returns:** `(response bool uint)`

---

#### `get-vote`
Retrieve vote details for a specific voter on a proposal.

**Parameters:**
- `proposal-id` (uint): ID of the proposal
- `voter` (principal): Address of the voter

**Returns:** `(response (optional {...}) uint)`

---

#### `get-delegation`
Retrieve delegation information for a voter.

**Parameters:**
- `voter` (principal): Address of the voter

**Returns:** `(response (optional {...}) uint)`

---

#### `get-proposal-nonce`
Get the current proposal counter.

**Parameters:** None

**Returns:** `(response uint uint)`

---

#### `is-proposal-active`
Check if a proposal is currently active for voting.

**Parameters:**
- `proposal-id` (uint): ID of the proposal

**Returns:** `(response bool uint)`

---

## Deployment Guide

### Devnet Deployment

1. Start the local devnet:
```bash
clarinet integrate
```

2. Deploy the contract:
```bash
clarinet deployments generate --devnet
clarinet deployments apply --devnet
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Generate deployment plan:
```bash
clarinet deployments generate --testnet
```

3. Deploy to testnet:
```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure your mainnet settings in `settings/Mainnet.toml`

2. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Review the deployment plan carefully

4. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

## Security Notes

### Important Considerations

1. **Registration Permanence**: Once registered, citizens cannot be removed from the system, only deactivated. Ensure proper identity verification before registration.

2. **Voting Integrity**:
   - Each address can only vote once per proposal
   - Delegation is respected when determining effective voters
   - Votes cannot be changed after casting

3. **Timing Constraints**:
   - Proposals have strict start and end blocks
   - Execution is only allowed after the voting period ends
   - Ensure adequate voting duration for citizen participation

4. **Municipality Scoping**: The contract does not enforce municipality boundaries. Proposal creators should verify voter eligibility at the application layer.

5. **Delegation Risks**:
   - Delegated votes cannot be reclaimed for already-cast votes
   - Users should revoke delegation before voting directly
   - Delegation chains are not prevented (A delegates to B, B delegates to C)

6. **Gas Optimization**: Creating proposals with many options may consume significant gas. Consider limiting options to necessary choices.

7. **No Vote Modification**: Once a vote is cast, it cannot be modified. Users should verify their selection before submitting.

8. **Proposal Execution**: Anyone can execute a proposal after the voting period ends. Results are automatically finalized based on vote counts.

### Best Practices

- Always verify proposal details before voting
- Monitor proposal deadlines to ensure timely participation
- Review delegation status regularly
- Use testnet for testing before mainnet deployment
- Implement frontend validation to improve user experience
- Consider implementing multi-signature requirements for critical proposals
- Audit the contract thoroughly before production use

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-found | Resource not found |
| u102 | err-already-voted | Voter has already cast a vote |
| u103 | err-voting-closed | Voting period has ended |
| u104 | err-voting-not-started | Voting period has not begun |
| u105 | err-unauthorized | Unauthorized action |
| u106 | err-already-registered | Citizen already registered |
| u107 | err-not-registered | Citizen not registered |
| u108 | err-invalid-option | Invalid voting option |

## Development

### Project Structure

```
CivicChain/
├── CivicChain_contract/
│   ├── contracts/
│   │   └── CivicChain.clar       # Main contract
│   ├── settings/
│   │   ├── Devnet.toml
│   │   ├── Testnet.toml
│   │   └── Mainnet.toml
│   ├── Clarinet.toml              # Clarinet configuration
│   └── package.json
└── README.md
```

### Testing

Run the test suite:
```bash
clarinet test
```

Check contract syntax:
```bash
clarinet check
```

### Contributing

Contributions are welcome. Please ensure:
- All tests pass before submitting pull requests
- Code follows Clarity best practices
- Security implications are considered and documented
- New features include appropriate tests

## License

This project is provided as-is for educational and development purposes. Please review and audit thoroughly before production use.

## Support

For questions, issues, or contributions, please refer to the project repository or contact the development team.
