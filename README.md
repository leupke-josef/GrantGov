# GrantGov

Community-driven governance platform for decentralized fund management and grant approvals featuring application scoring and batched distribution mechanics.

## Overview

GrantGov is a comprehensive smart contract system built on the Stacks blockchain that enables decentralized governance for grant applications. The platform allows communities to collectively manage funding pools, vote on grant proposals with scoring mechanisms, and execute batched distributions efficiently.

## Features

- **Decentralized Treasury Management**: Community members can contribute STX tokens to a shared treasury fund
- **Grant Application System**: Applicants can submit detailed grant proposals with funding requests
- **Governance-Based Voting**: Authorized governance members vote on grant applications with approval/rejection and scoring
- **Application Scoring**: Each voter provides a quality score (0-100) for grant applications to assess merit
- **Multi-Status Workflow**: Applications progress through pending, voting, approved/rejected, and distributed states
- **Batched Distribution**: Approved grants can be grouped and distributed in single transactions for efficiency
- **Voting Requirements**: Configurable minimum vote threshold (default: 3 votes) and approval percentage (default: 60%)
- **Member Management**: Contract owner controls governance member addition and removal
- **Contribution Tracking**: Complete audit trail of treasury contributions per participant
- **Emergency Controls**: Owner-only emergency withdrawal functionality for fund protection

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Clarity Version**: 3
- **Epoch**: Latest

### Contract Parameters

- **Minimum Votes Required**: 3 votes per grant application
- **Approval Threshold**: 60% approval rate needed for grant acceptance
- **Maximum Grant Batch Size**: 20 grants per distribution batch
- **Title Length**: Up to 100 ASCII characters
- **Description Length**: Up to 500 ASCII characters
- **Score Range**: 0-100 points per vote

### Data Structures

#### Grants Map
Stores complete grant application data including:
- Applicant principal
- Title and description
- Amount requested
- Current status
- Vote tallies (total, approval, rejection)
- Cumulative score
- Creation and voting end timestamps

#### Governance Members Map
Tracks authorized voters with:
- Active status flag
- Total votes cast
- Join timestamp

#### Distribution Batches Map
Manages payment batches containing:
- List of grant IDs (up to 20)
- Total distribution amount
- Distribution status
- Creation timestamp

#### Grant Votes Map
Records individual votes with:
- Approval/rejection decision
- Quality score given

#### Contributions Map
Tracks treasury contributions by principal

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Stacks CLI](https://docs.stacks.co/references/stacks-cli) - For deployment and interaction
- Node.js and npm (optional, for testing infrastructure)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd GrantGov
```

2. Install Clarinet (if not already installed):
```bash
# macOS/Linux
curl -L https://github.com/hirosystems/clarinet/releases/download/v1.8.0/clarinet-linux-x64.tar.gz | tar xz
sudo mv clarinet /usr/local/bin/

# Windows
scoop install clarinet
```

3. Verify installation:
```bash
cd GrantGov_contract
clarinet check
```

4. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Treasury Management

**Contributing to the Treasury:**
```clarity
(contract-call? .GrantGov contribute-to-treasury u1000000)
```
Transfers 1 STX (1,000,000 micro-STX) from caller to contract treasury.

**Checking Treasury Balance:**
```clarity
(contract-call? .GrantGov get-treasury-balance)
```

**Viewing Contributor History:**
```clarity
(contract-call? .GrantGov get-contribution tx-sender)
```

### Governance Member Management

**Adding a Governance Member (Owner Only):**
```clarity
(contract-call? .GrantGov add-governance-member 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

**Removing a Governance Member (Owner Only):**
```clarity
(contract-call? .GrantGov remove-governance-member 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

**Checking Member Status:**
```clarity
(contract-call? .GrantGov is-governance-member 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Grant Application Workflow

**1. Submit Grant Application:**
```clarity
(contract-call? .GrantGov submit-grant-application
  "Community Garden Project"
  "Funding for establishing a community garden with educational programs for local youth and sustainable food production"
  u5000000)
```
Returns the new grant ID upon success.

**2. Open Voting (Owner Only):**
```clarity
(contract-call? .GrantGov open-voting u0 u144)
```
Opens voting for grant ID 0 with a duration of 144 blocks (~24 hours).

**3. Cast Vote (Governance Members Only):**
```clarity
(contract-call? .GrantGov vote-on-grant u0 true u85)
```
Votes to approve grant ID 0 with a quality score of 85.

**4. Finalize Voting (Owner Only):**
```clarity
(contract-call? .GrantGov finalize-grant-voting u0)
```
Finalizes voting after the voting period ends, automatically approving or rejecting based on vote tallies.

**5. View Grant Details:**
```clarity
(contract-call? .GrantGov get-grant u0)
```

**6. Calculate Average Score:**
```clarity
(contract-call? .GrantGov calculate-grant-average-score u0)
```

### Batch Distribution

**Creating a Distribution Batch (Owner Only):**
```clarity
(contract-call? .GrantGov create-distribution-batch (list u0 u2 u5))
```
Creates a batch containing approved grants with IDs 0, 2, and 5.

**Executing Batch Distribution (Owner Only):**
```clarity
(contract-call? .GrantGov execute-batch-distribution u0)
```
Distributes funds to all grants in batch ID 0, transferring STX to each applicant.

**Viewing Batch Details:**
```clarity
(contract-call? .GrantGov get-distribution-batch u0)
```

### Emergency Operations

**Emergency Withdrawal (Owner Only):**
```clarity
(contract-call? .GrantGov emergency-withdraw u500000 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```
Withdraws 0.5 STX from treasury to specified recipient address.

## Contract Functions Documentation

### Public Functions

#### Treasury Management

**`contribute-to-treasury (amount uint)`**
- Transfers STX from caller to contract treasury
- Updates treasury balance and contribution tracking
- Returns: `(response uint uint)` - Amount contributed on success

#### Governance Management

**`add-governance-member (member principal)`**
- Adds a new governance member with voting rights
- Restricted to contract owner
- Returns: `(response bool uint)` - True on success

**`remove-governance-member (member principal)`**
- Deactivates a governance member's voting rights
- Restricted to contract owner
- Returns: `(response bool uint)` - True on success

#### Grant Application

**`submit-grant-application (title (string-ascii 100)) (description (string-ascii 500)) (amount-requested uint)`**
- Creates a new grant application
- Sets initial status to pending
- Returns: `(response uint uint)` - New grant ID on success

**`open-voting (grant-id uint) (voting-duration uint)`**
- Opens voting period for a pending grant
- Restricted to contract owner
- Sets voting end block height
- Returns: `(response bool uint)` - True on success

**`vote-on-grant (grant-id uint) (approve bool) (score uint)`**
- Casts a vote on an active grant application
- Requires active governance membership
- Score must be between 0-100
- Prevents duplicate voting
- Returns: `(response bool uint)` - True on success

**`finalize-grant-voting (grant-id uint)`**
- Finalizes voting and determines grant approval status
- Restricted to contract owner
- Requires minimum votes and voting period to be ended
- Approves if approval percentage >= 60%
- Returns: `(response bool uint)` - True on success

#### Distribution

**`create-distribution-batch (grant-ids (list 20 uint))`**
- Creates a batch of approved grants for distribution
- Restricted to contract owner
- Validates sufficient treasury balance
- Returns: `(response uint uint)` - New batch ID on success

**`execute-batch-distribution (batch-id uint)`**
- Executes fund distribution for all grants in batch
- Restricted to contract owner
- Transfers STX to each grant applicant
- Updates grant status to distributed
- Returns: `(response bool uint)` - True on success

**`emergency-withdraw (amount uint) (recipient principal)`**
- Emergency withdrawal of treasury funds
- Restricted to contract owner
- Returns: `(response uint uint)` - Withdrawn amount on success

### Read-Only Functions

**`get-grant (grant-id uint)`**
- Returns complete grant application data
- Returns: `(response (optional grant-data) uint)`

**`get-grant-vote (grant-id uint) (voter principal)`**
- Returns vote details for specific voter on specific grant
- Returns: `(response (optional vote-data) uint)`

**`get-governance-member (member principal)`**
- Returns governance member details
- Returns: `(response (optional member-data) uint)`

**`is-governance-member (member principal)`**
- Checks if principal is an active governance member
- Returns: `(response bool uint)`

**`get-distribution-batch (batch-id uint)`**
- Returns batch distribution details
- Returns: `(response (optional batch-data) uint)`

**`get-treasury-balance`**
- Returns current treasury balance in micro-STX
- Returns: `(response uint uint)`

**`get-contribution (contributor principal)`**
- Returns total contributions by specific principal
- Returns: `(response (optional contribution-data) uint)`

**`get-next-grant-id`**
- Returns the ID that will be assigned to next grant application
- Returns: `(response uint uint)`

**`get-total-grants-funded`**
- Returns total number of grants that have been distributed
- Returns: `(response uint uint)`

**`calculate-grant-average-score (grant-id uint)`**
- Calculates average quality score for a grant
- Returns: `(response uint uint)` - Average score (total score / total votes)

### Error Codes

- `u100` - err-owner-only: Function restricted to contract owner
- `u101` - err-not-found: Requested resource does not exist
- `u102` - err-unauthorized: Caller lacks required permissions
- `u103` - err-already-exists: Resource already exists (duplicate)
- `u104` - err-invalid-amount: Invalid amount or score value
- `u105` - err-insufficient-funds: Insufficient treasury balance
- `u106` - err-voting-closed: Voting period has ended or not started
- `u107` - err-voting-open: Voting period still active
- `u108` - err-already-voted: Voter has already cast vote on this grant
- `u109` - err-invalid-status: Grant in incorrect status for operation
- `u110` - err-batch-not-ready: Batch not ready for distribution

### Grant Status Values

- `u0` - status-pending: Application submitted, awaiting voting
- `u1` - status-voting: Voting period active
- `u2` - status-approved: Voting complete, grant approved
- `u3` - status-rejected: Voting complete, grant rejected
- `u4` - status-distributed: Funds distributed to applicant

## Deployment Guide

### Local Development Deployment

1. Start Clarinet console:
```bash
cd GrantGov_contract
clarinet console
```

2. Deploy contract in console:
```clarity
::deploy_contract GrantGov
```

3. Initialize governance members:
```clarity
(contract-call? .GrantGov add-governance-member 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Testnet Deployment

1. Configure your Stacks address in `Clarinet.toml`:
```toml
[accounts.deployer]
mnemonic = "<your-testnet-mnemonic>"
```

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/testnet.yaml
```

3. Verify deployment:
```bash
clarinet deployments status -p deployments/testnet.yaml
```

### Mainnet Deployment

1. Review and audit contract code thoroughly
2. Configure mainnet deployer in `Clarinet.toml`
3. Generate mainnet deployment plan:
```bash
clarinet deployments generate --mainnet
```

4. Review the deployment plan carefully
5. Deploy to mainnet:
```bash
clarinet deployments apply -p deployments/mainnet.yaml
```

6. Verify deployment on Stacks Explorer

### Post-Deployment Configuration

1. Add initial governance members using `add-governance-member`
2. Fund treasury with initial capital using `contribute-to-treasury`
3. Document contract address and share with community
4. Set up monitoring for treasury balance and grant activities
5. Establish governance procedures and voting guidelines

## Security Notes

### Critical Security Considerations

1. **Owner Privileges**: The contract owner has significant privileges including:
   - Adding/removing governance members
   - Opening voting periods
   - Finalizing votes
   - Creating and executing distribution batches
   - Emergency withdrawals
   - **Recommendation**: Use a multi-sig wallet or DAO contract as the owner

2. **Treasury Management**:
   - All funds are held in the contract address
   - Emergency withdrawal function exists for fund recovery
   - Ensure owner key security is paramount
   - Monitor treasury balance regularly

3. **Voting Integrity**:
   - Governance members cannot vote twice on the same grant
   - Votes can only be cast during active voting period
   - Minimum vote requirement (3 votes) must be met
   - 60% approval threshold is hardcoded
   - **Consideration**: Threshold cannot be changed without contract upgrade

4. **Grant Distribution**:
   - Batched distribution is atomic - either all succeed or all fail
   - Grants are marked as distributed after successful payment
   - Treasury balance is checked before batch creation and execution
   - Maximum 20 grants per batch

5. **Access Control**:
   - Only active governance members can vote
   - Only contract owner can perform administrative functions
   - No pausability mechanism exists
   - **Consideration**: Implement additional emergency controls if needed

### Best Practices

1. **Before Deployment**:
   - Complete comprehensive security audit
   - Test all functions on testnet extensively
   - Verify mathematical calculations (approval percentages, scoring)
   - Test edge cases (empty votes, maximum batches, etc.)

2. **After Deployment**:
   - Verify contract address and publish publicly
   - Set up event monitoring and alerts
   - Document all governance procedures
   - Establish clear voting guidelines
   - Create backup recovery procedures

3. **Operational Security**:
   - Use hardware wallets for owner and governance accounts
   - Implement multi-signature requirements for owner functions
   - Regular treasury audits
   - Document all administrative actions
   - Establish community communication channels

4. **Known Limitations**:
   - Voting parameters (minimum votes, approval threshold) are constants
   - Cannot modify grants after submission
   - Cannot cancel or modify votes after casting
   - Maximum batch size is limited to 20 grants
   - No grant application editing mechanism

### Audit Recommendations

Before mainnet deployment, conduct security audits focusing on:
- STX transfer logic and treasury accounting
- Voting mechanism and duplicate vote prevention
- Batch distribution atomic execution
- Access control enforcement
- Integer overflow/underflow in calculations
- Grant status transition logic
- Emergency withdrawal safeguards

## License

This project is provided as-is for educational and community governance purposes. Review and audit thoroughly before production use.

## Contributing

Contributions are welcome. Please ensure:
- Code follows Clarity best practices
- All functions include comprehensive tests
- Documentation is updated for new features
- Security implications are thoroughly analyzed

## Support

For questions, issues, or contributions, please open an issue in the repository or contact the development team.
