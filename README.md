# DesignVault

A decentralized peer-judged design competition platform built on the Stacks blockchain using Clarity smart contracts. DesignVault enables creators to host design competitions with tokenized prize pools, supports anonymous submissions, implements fair blind voting mechanisms, and ensures transparent merit-based winner selection.

## Description

DesignVault provides a trustless platform for organizing and participating in design competitions. The smart contract manages the entire competition lifecycle including submission periods, voting phases, winner declaration, and automated prize distribution through secure escrow mechanics. All operations are governed by blockchain-enforced rules ensuring fairness and transparency.

## Features

- **Competition Creation**: Create design competitions with customizable titles, descriptions, prize pools, and time periods
- **Prize Escrow**: Automatic prize pool locking in smart contract until competition concludes
- **Design Submission**: Designers submit their work with content-addressed hashes and URLs during active periods
- **Blind Voting System**: Peer voting mechanism with one-vote-per-user limitation to prevent manipulation
- **Automatic Status Management**: Competition phases automatically transition based on block height
- **Winner Declaration**: Transparent winner selection after voting period concludes
- **Prize Distribution**: Winners can claim prizes directly from the contract escrow
- **Anti-Gaming Protections**: Prevents double submissions, self-voting, and duplicate voting
- **Read-Only Queries**: Public access to competition data, submissions, and voting status

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks Blockchain
- **Language**: Clarity
- **Version**: 1.0.0
- **Token**: STX (Stacks)

### Contract Architecture

#### Data Structures

**Competitions Map**
```clarity
{
  competition-id: uint,
  title: string-ascii(100),
  description: string-ascii(500),
  creator: principal,
  prize-pool: uint,
  submission-deadline: uint,
  voting-deadline: uint,
  status: string-ascii(20),
  winner: optional principal,
  prize-claimed: bool
}
```

**Submissions Map**
```clarity
{
  competition-id: uint,
  designer: principal,
  submission-hash: buff(32),
  submission-url: string-ascii(256),
  vote-count: uint,
  submitted-at: uint
}
```

**Votes Map**
```clarity
{
  competition-id: uint,
  voter: principal,
  designer: principal,
  voted: bool
}
```

**Voter Status Map**
```clarity
{
  competition-id: uint,
  voter: principal,
  has-voted: bool
}
```

#### Competition Lifecycle

1. **Active Phase**: Designers submit their work (from creation until submission-deadline)
2. **Voting Phase**: Community votes on submissions (from submission-deadline to voting-deadline)
3. **Ended Phase**: Winner declared and prizes claimed (after voting-deadline)

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action restricted to contract owner |
| u101 | err-not-found | Competition or submission not found |
| u102 | err-already-exists | Competition or entry already exists |
| u103 | err-competition-not-active | Competition not in submission phase |
| u104 | err-competition-not-voting | Competition not in voting phase |
| u105 | err-competition-not-ended | Competition has not ended yet |
| u106 | err-already-submitted | Designer already submitted to this competition |
| u107 | err-already-voted | Voter already cast vote in this competition |
| u108 | err-invalid-vote | Invalid vote attempt (e.g., self-voting) |
| u109 | err-insufficient-funds | Insufficient STX balance |
| u110 | err-prize-already-claimed | Prize has already been claimed |
| u111 | err-not-winner | Caller is not the competition winner |
| u112 | err-invalid-params | Invalid function parameters |

## Installation

### Prerequisites

- [Node.js](https://nodejs.org/) (v18 or higher)
- [Clarinet](https://github.com/hirosystems/clarinet) (v2.0 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for mainnet/testnet deployment

### Setup

1. Clone the repository:
```bash
git clone https://github.com/yourusername/DesignVault.git
cd DesignVault
```

2. Install dependencies:
```bash
cd DesignVault_contract
npm install
```

3. Verify Clarinet installation:
```bash
clarinet --version
```

4. Run the test suite:
```bash
npm test
```

5. Run tests with coverage:
```bash
npm run test:report
```

6. Watch mode for development:
```bash
npm run test:watch
```

## Usage Examples

### Creating a Competition

```clarity
(contract-call? .DesignVault create-competition
  "Logo Design Contest"
  "Design a modern logo for our blockchain startup"
  u1000000  ;; 1 STX prize pool (in microSTX)
  u144      ;; ~24 hours submission period (blocks)
  u144      ;; ~24 hours voting period (blocks)
)
;; Returns: (ok u0) - competition-id
```

### Submitting a Design

```clarity
(contract-call? .DesignVault submit-design
  u0  ;; competition-id
  0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef  ;; submission hash
  "ipfs://QmXyZ123..."  ;; submission URL
)
;; Returns: (ok true)
```

### Voting for a Design

```clarity
(contract-call? .DesignVault vote-for-design
  u0  ;; competition-id
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; designer principal
)
;; Returns: (ok true)
```

### Declaring the Winner

```clarity
(contract-call? .DesignVault declare-winner
  u0  ;; competition-id
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; winner principal
)
;; Returns: (ok true)
```

### Claiming the Prize

```clarity
(contract-call? .DesignVault claim-prize
  u0  ;; competition-id
)
;; Returns: (ok true)
```

### Querying Competition Data

```clarity
;; Get competition details
(contract-call? .DesignVault get-competition u0)

;; Get submission details
(contract-call? .DesignVault get-submission u0 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Check if user has voted
(contract-call? .DesignVault has-user-voted u0 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get total competition count
(contract-call? .DesignVault get-competition-count)

;; Check if user submitted
(contract-call? .DesignVault has-user-submitted u0 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get current competition status
(contract-call? .DesignVault get-competition-status u0)
```

## Contract Functions Documentation

### Public Functions

#### create-competition
Creates a new design competition with escrow of prize funds.

**Parameters:**
- `title` (string-ascii 100): Competition title
- `description` (string-ascii 500): Detailed competition description
- `prize-amount` (uint): Prize pool in microSTX (1 STX = 1,000,000 microSTX)
- `submission-period` (uint): Number of blocks for submission phase
- `voting-period` (uint): Number of blocks for voting phase

**Returns:** `(ok uint)` - The competition ID

**Requirements:**
- Prize amount must be greater than 0
- Submission period must be greater than 0
- Voting period must be greater than 0
- Caller must have sufficient STX balance

#### submit-design
Submit a design entry to an active competition.

**Parameters:**
- `competition-id` (uint): Target competition identifier
- `submission-hash` (buff 32): Content hash of the design (e.g., SHA256)
- `submission-url` (string-ascii 256): URL to design asset (e.g., IPFS link)

**Returns:** `(ok true)`

**Requirements:**
- Competition must exist and be in active phase
- Current block height must be before submission deadline
- Designer must not have already submitted to this competition

#### vote-for-design
Cast a vote for a submitted design during voting phase.

**Parameters:**
- `competition-id` (uint): Target competition identifier
- `designer` (principal): Address of the designer to vote for

**Returns:** `(ok true)`

**Requirements:**
- Competition must exist and be in voting phase
- Current block height must be between submission and voting deadlines
- Voter must not have already voted in this competition
- Voter cannot vote for their own submission
- Voted designer must have a valid submission

#### declare-winner
Declare the winner of a completed competition.

**Parameters:**
- `competition-id` (uint): Target competition identifier
- `winner` (principal): Address of the winning designer

**Returns:** `(ok true)`

**Requirements:**
- Competition must exist
- Current block height must be after voting deadline
- Winner must not have been declared yet
- Winner principal must have a valid submission

**Note:** This function can be called by anyone after the voting period ends. In production, you may want to implement automated winner selection based on highest vote count.

#### claim-prize
Winner claims the prize pool from escrow.

**Parameters:**
- `competition-id` (uint): Target competition identifier

**Returns:** `(ok true)`

**Requirements:**
- Competition must exist and have ended
- Caller must be the declared winner
- Prize must not have been claimed yet
- Contract must have sufficient balance

### Read-Only Functions

#### get-competition
Retrieves full competition details.

**Parameters:**
- `competition-id` (uint): Target competition identifier

**Returns:** `(optional {...})` - Competition data or none if not found

#### get-submission
Retrieves submission details for a specific designer.

**Parameters:**
- `competition-id` (uint): Target competition identifier
- `designer` (principal): Designer's address

**Returns:** `(optional {...})` - Submission data or none if not found

#### has-user-voted
Checks if a user has voted in a competition.

**Parameters:**
- `competition-id` (uint): Target competition identifier
- `voter` (principal): Voter's address

**Returns:** `{has-voted: bool}`

#### get-competition-count
Returns the total number of competitions created.

**Parameters:** None

**Returns:** `(ok uint)` - Total competition count

#### has-user-submitted
Checks if a user has submitted to a competition.

**Parameters:**
- `competition-id` (uint): Target competition identifier
- `designer` (principal): Designer's address

**Returns:** `bool` - True if submitted, false otherwise

#### get-competition-status
Gets the current status of a competition based on block height.

**Parameters:**
- `competition-id` (uint): Target competition identifier

**Returns:** `(ok string-ascii)` - Status: "active", "voting", or "ended"

## Deployment Guide

### Local Development (Clarinet)

1. Start a local Clarinet console:
```bash
clarinet console
```

2. Deploy and interact with the contract:
```clarity
(contract-call? .DesignVault create-competition "Test" "Description" u1000000 u10 u10)
```

### Testnet Deployment

1. Configure your testnet credentials in `Clarinet.toml`:
```toml
[network]
name = "testnet"
```

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

3. Verify deployment:
```bash
clarinet deployments check --testnet
```

### Mainnet Deployment

1. Thoroughly test on testnet first
2. Audit the contract code
3. Configure mainnet settings in `Clarinet.toml`
4. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

### Using Hiro Platform

Alternatively, deploy using the [Hiro Platform](https://platform.hiro.so/):

1. Create an account on Hiro Platform
2. Connect your Stacks wallet
3. Upload your contract
4. Deploy to testnet or mainnet through the web interface

## Security Notes

### Best Practices

1. **Prize Escrow**: Prize funds are locked in the contract upon competition creation and can only be released to the declared winner
2. **Block Height Timing**: Competition phases use block height instead of timestamps to prevent manipulation
3. **One Vote Per User**: The contract enforces single-vote-per-competition to prevent vote stuffing
4. **No Self-Voting**: Designers cannot vote for their own submissions
5. **Immutable Submissions**: Once submitted, designs cannot be modified
6. **Winner Declaration**: While anyone can declare a winner, the winner must have valid submissions

### Known Limitations

1. **Manual Winner Selection**: The current implementation requires manual winner declaration. Consider implementing automated selection based on vote count for production use
2. **No Vote Cancellation**: Votes cannot be changed once cast
3. **Single Prize Distribution**: Only supports single winner per competition; no runner-up prizes
4. **No Submission Withdrawal**: Designers cannot withdraw submissions after posting
5. **No Refund Mechanism**: If no submissions are received, prizes remain locked (consider adding refund logic)

### Recommended Enhancements for Production

1. Implement automated winner selection based on highest vote count
2. Add refund mechanism for competitions with no submissions
3. Support multiple prize tiers (1st, 2nd, 3rd place)
4. Add dispute resolution mechanism
5. Implement submission viewing restrictions during voting phase for true blind voting
6. Add competition cancellation functionality with refunds
7. Implement minimum submission threshold requirements
8. Add staking requirements for voters to prevent Sybil attacks

### Audit Recommendations

Before mainnet deployment:
- Conduct professional smart contract security audit
- Perform extensive testing with edge cases
- Review all mathematical operations for overflow/underflow risks
- Test prize distribution mechanisms thoroughly
- Verify all access control mechanisms
- Test with various network conditions and block reorganizations

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Write tests for new functionality
4. Ensure all tests pass (`npm test`)
5. Commit your changes (`git commit -m 'Add amazing feature'`)
6. Push to the branch (`git push origin feature/amazing-feature`)
7. Open a Pull Request

## License

This project is licensed under the ISC License.

## Support

For questions, issues, or contributions:
- Open an issue on GitHub
- Review existing documentation in `/docs`
- Check the Clarity language documentation: https://docs.stacks.co/clarity

## Acknowledgments

Built with:
- Stacks Blockchain
- Clarity Smart Contract Language
- Clarinet Development Environment
- Hiro Systems Tools

---

**Disclaimer**: This smart contract is provided as-is. Users should conduct their own security audits and testing before deploying to mainnet or handling significant value. The authors assume no liability for any losses incurred through the use of this software.
