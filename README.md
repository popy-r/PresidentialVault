# PresidentialVault

Immutable voting ledger for executive election cycles on the Stacks blockchain.

## Overview

PresidentialVault is a secure, transparent smart contract written in Clarity for recording presidential election votes with support for multiple election cycles and immutable vote records. The contract ensures one vote per voter per election, transparent vote counting, and tamper-proof election results anchored on the Bitcoin blockchain through Stacks.

## Features

- **Multiple Election Cycles**: Create and manage multiple independent election cycles
- **Immutable Vote Records**: All votes are permanently recorded on the blockchain
- **One Vote Per Voter**: Prevents double voting through principal-based voter identification
- **Time-Bounded Elections**: Elections have defined start and end blocks for voting periods
- **Candidate Registration**: Controlled candidate registration before election start
- **Transparent Vote Counting**: Real-time vote tallies visible to all participants
- **Election Creator Controls**: Election creators can register candidates and close elections
- **Comprehensive Query Interface**: Read-only functions for retrieving election data

## Technical Specifications

- **Blockchain**: Stacks (Layer-1 Bitcoin blockchain)
- **Language**: Clarity (version 3)
- **Contract Version**: 1.0.0
- **Epoch**: Latest

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-authorized | Caller not authorized for this operation |
| u102 | err-election-not-found | Election ID does not exist |
| u103 | err-election-not-active | Election is not active or voting period invalid |
| u104 | err-already-voted | Voter has already cast a vote in this election |
| u105 | err-invalid-candidate | Candidate ID does not exist |
| u106 | err-election-already-exists | Election already exists |
| u107 | err-invalid-election-period | Invalid start/end block configuration |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for deployment and interaction

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd PresidentialVault
```

2. Install Clarinet (if not already installed):
```bash
# macOS/Linux
curl -sL https://raw.githubusercontent.com/hirosystems/clarinet/main/install.sh | sh

# Or via Homebrew
brew install clarinet
```

3. Navigate to the contract directory:
```bash
cd PresidentialVault_contract
```

4. Check contract syntax:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Creating an Election

To create a new election cycle, specify the election name and the voting period in block heights:

```clarity
;; Create an election that starts at block 1000 and ends at block 2000
(contract-call? .PresidentialVault create-election "2024 Presidential Election" u1000 u2000)
;; Returns: (ok u1) - the election ID
```

### Registering Candidates

Only the election creator can register candidates, and registration must occur before the election starts:

```clarity
;; Register candidates for election ID 1
(contract-call? .PresidentialVault register-candidate u1 "Candidate A")
;; Returns: (ok u1) - the candidate ID

(contract-call? .PresidentialVault register-candidate u1 "Candidate B")
;; Returns: (ok u2)
```

### Casting a Vote

Any principal can vote during the active voting period (between start-block and end-block):

```clarity
;; Vote for candidate 1 in election 1
(contract-call? .PresidentialVault cast-vote u1 u1)
;; Returns: (ok true)
```

Each voter can only vote once per election. Attempting to vote again will return `err-already-voted`.

### Querying Election Data

```clarity
;; Get election details
(contract-call? .PresidentialVault get-election u1)

;; Get candidate information and vote count
(contract-call? .PresidentialVault get-candidate u1 u1)

;; Check if a specific principal has voted
(contract-call? .PresidentialVault has-voted u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get total votes for an election
(contract-call? .PresidentialVault get-election-totals u1)

;; Check if voting is currently active
(contract-call? .PresidentialVault is-election-voting-active u1)
```

### Closing an Election

Either the contract owner or the election creator can close an election:

```clarity
(contract-call? .PresidentialVault close-election u1)
;; Returns: (ok true)
```

## Contract Functions Documentation

### Public Functions

#### `create-election`
Creates a new election cycle.

**Parameters:**
- `election-name` (string-ascii 100): Name of the election
- `start-block` (uint): Block height when voting begins
- `end-block` (uint): Block height when voting ends

**Returns:** `(response uint uint)` - Election ID on success

**Requirements:**
- `end-block` must be greater than `start-block`
- `start-block` must be in the future

#### `register-candidate`
Registers a candidate for an election.

**Parameters:**
- `election-id` (uint): The election ID
- `candidate-name` (string-ascii 100): Name of the candidate

**Returns:** `(response uint uint)` - Candidate ID on success

**Requirements:**
- Election must exist and be active
- Caller must be the election creator
- Current block must be before election start block

#### `cast-vote`
Casts a vote for a candidate in an election.

**Parameters:**
- `election-id` (uint): The election ID
- `candidate-id` (uint): The candidate ID

**Returns:** `(response bool uint)`

**Requirements:**
- Election must exist and be active
- Current block must be within voting period (start-block to end-block)
- Voter must not have already voted
- Candidate must exist

#### `close-election`
Closes an election, preventing further votes.

**Parameters:**
- `election-id` (uint): The election ID to close

**Returns:** `(response bool uint)`

**Requirements:**
- Caller must be contract owner or election creator

### Read-Only Functions

#### `get-election`
Retrieves election details.

**Parameters:**
- `election-id` (uint): The election ID

**Returns:** Election data including name, start/end blocks, status, creator

#### `get-candidate`
Retrieves candidate information.

**Parameters:**
- `election-id` (uint): The election ID
- `candidate-id` (uint): The candidate ID

**Returns:** Candidate data including name, vote count, registration time

#### `get-vote`
Retrieves vote record for a specific voter.

**Parameters:**
- `election-id` (uint): The election ID
- `voter` (principal): The voter's principal

**Returns:** Vote record including candidate ID, voting time, block height

#### `has-voted`
Checks if a voter has voted in an election.

**Parameters:**
- `election-id` (uint): The election ID
- `voter` (principal): The voter's principal

**Returns:** `(response bool uint)` - true if voted, false otherwise

#### `get-election-totals`
Retrieves total vote count for an election.

**Parameters:**
- `election-id` (uint): The election ID

**Returns:** Total votes cast in the election

#### `get-candidate-count`
Retrieves the total number of candidates in an election.

**Parameters:**
- `election-id` (uint): The election ID

**Returns:** Number of registered candidates

#### `get-election-counter`
Retrieves the total number of elections created.

**Returns:** `(response uint uint)` - Total election count

#### `get-contract-owner`
Retrieves the contract owner's principal.

**Returns:** `(response principal uint)` - Contract owner

#### `is-election-voting-active`
Checks if an election is currently accepting votes.

**Parameters:**
- `election-id` (uint): The election ID

**Returns:** `(response bool uint)` - true if voting is active

## Deployment Guide

### Local Development with Clarinet

1. Start the Clarinet console:
```bash
clarinet console
```

2. Deploy and interact with the contract in the REPL:
```clarity
;; Contract is automatically deployed in console

;; Create an election
(contract-call? .PresidentialVault create-election "Test Election" u100 u200)
```

### Testnet Deployment

1. Configure your deployment account in `Clarinet.toml` or use Clarinet's deployment plans:
```bash
clarinet deployments generate --testnet
```

2. Deploy to testnet:
```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Generate mainnet deployment plan:
```bash
clarinet deployments generate --mainnet
```

2. Review the deployment plan carefully

3. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

**Note:** Ensure you have sufficient STX tokens for deployment fees.

## Security Notes

### Audit Status
This contract has not been professionally audited. Use at your own risk.

### Security Considerations

1. **Immutability**: All votes are permanent and cannot be changed or deleted once recorded on the blockchain.

2. **Privacy**: Vote records link voters (principals) to candidates. This is a public ledger with transparent voting, not a secret ballot system.

3. **Block Height Timing**: Election timing is based on block heights, not timestamps. Stacks blocks are produced approximately every 10 minutes, but this can vary. Plan election periods accordingly.

4. **Front-Running**: Vote transactions are visible in the mempool before confirmation. Consider this in your election design.

5. **Election Creator Powers**: Election creators can register candidates and close elections. Ensure trusted parties create elections.

6. **No Vote Modification**: Once cast, votes cannot be changed. Voters should verify their candidate selection before submitting.

7. **Gas Costs**: Each transaction (creating elections, registering candidates, voting) requires transaction fees paid in STX.

### Best Practices

- Set realistic voting periods with sufficient buffer time
- Communicate election schedules clearly to participants
- Verify candidate IDs before voting
- Close elections promptly after the end block to prevent confusion
- Monitor election activity through read-only functions
- Test thoroughly on testnet before mainnet deployment

## Data Structures

### Elections Map
Stores election cycle information:
```clarity
{
  election-name: (string-ascii 100),
  start-block: uint,
  end-block: uint,
  is-active: bool,
  created-at: uint,
  creator: principal
}
```

### Candidates Map
Stores candidate information per election:
```clarity
{
  candidate-name: (string-ascii 100),
  vote-count: uint,
  registered-at: uint
}
```

### Votes Map
Stores immutable vote records:
```clarity
{
  candidate-id: uint,
  voted-at: uint,
  block-height: uint
}
```

## License

This project is provided as-is for educational and demonstration purposes.

## Contributing

Contributions, issues, and feature requests are welcome. Please ensure all contributions include appropriate tests and documentation.

## Support

For questions or support, please open an issue in the repository.

## Acknowledgments

Built on the Stacks blockchain, secured by Bitcoin.
