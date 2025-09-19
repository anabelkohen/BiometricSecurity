# BiometricSecurity

BiometricSecurity is a smart contract for biometric authentication and identity verification built on the Stacks blockchain. This contract manages biometric data hashes, identity verification status, and authentication events for secure identity management.

## Features

- **Biometric Registration**: Secure registration of biometric data using cryptographic hashes
- **Identity Verification**: Real-time biometric verification with risk scoring
- **Access Control**: Multi-level verification system with authorized verifiers
- **Audit Trail**: Comprehensive logging of all verification attempts
- **User Management**: User account activation/deactivation controls
- **Emergency Controls**: Contract pause functionality for security incidents
- **Privacy Protection**: Stores only biometric hashes, never raw biometric data

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Clarity Version**: 2
- **Epoch**: 2.5

### Architecture

The contract consists of four main data structures:

1. **user-biometrics**: Stores biometric hashes and user metadata
2. **verification-log**: Records all verification attempts and outcomes
3. **authorized-verifiers**: Manages third-party verification entities
4. **user-attempt-counters**: Tracks verification attempt sequences

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Stacks development environment
- [Stacks CLI](https://docs.stacks.co/docs/write-smart-contracts/cli-wallet-quickstart)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd BiometricSecurity
```

2. Navigate to the contract directory:
```bash
cd BiometricSecurity_contract
```

3. Install dependencies:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

## Usage Examples

### Register Biometric Data

```clarity
;; Register a user's biometric hash with verification level 3
(contract-call? .BiometricSecurity register-biometric
  0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef
  u3)
```

### Verify Biometric

```clarity
;; Verify a user's biometric data
(contract-call? .BiometricSecurity verify-biometric
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
  0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef
  "login-attempt")
```

### Check User Status

```clarity
;; Get user information (read-only)
(contract-call? .BiometricSecurity get-user-info
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Contract Functions

### Public Functions

#### `register-biometric`
Registers biometric data for a user.
- **Parameters**:
  - `biometric-hash` (buff 64): Cryptographic hash of biometric data
  - `verification-level` (uint): Security level (1-5)
- **Returns**: `(response bool uint)`

#### `verify-biometric`
Verifies provided biometric data against stored hash.
- **Parameters**:
  - `user` (principal): User's address
  - `provided-hash` (buff 64): Hash to verify
  - `verification-type` (string-ascii 32): Type of verification
- **Returns**: `(response {verified: bool, risk-score: uint} uint)`

#### `register-verifier`
Registers an authorized third-party verifier (owner only).
- **Parameters**:
  - `verifier` (principal): Verifier's address
  - `name` (string-ascii 64): Verifier name
  - `verification-level` (uint): Authorization level
- **Returns**: `(response bool uint)`

#### `update-biometric`
Updates user's biometric hash (user only).
- **Parameters**:
  - `new-biometric-hash` (buff 64): New biometric hash
- **Returns**: `(response bool uint)`

#### `deactivate-user`
Deactivates a user account (user or owner).
- **Parameters**:
  - `user` (principal): User to deactivate
- **Returns**: `(response bool uint)`

#### `pause-contract` / `resume-contract`
Emergency pause/resume controls (owner only).
- **Returns**: `(response bool uint)`

### Read-Only Functions

#### `get-user-info`
Returns user verification information (excluding sensitive hash).
- **Parameters**: `user` (principal)
- **Returns**: User metadata or none

#### `get-verification-attempt`
Retrieves specific verification attempt details.
- **Parameters**: `user` (principal), `attempt-id` (uint)
- **Returns**: Verification log entry or none

#### `get-verifier-info`
Returns authorized verifier information.
- **Parameters**: `verifier` (principal)
- **Returns**: Verifier data or none

#### `get-contract-stats`
Returns contract usage statistics.
- **Returns**: `{total-users: uint, total-verifications: uint, is-paused: bool}`

#### `is-user-active`
Checks if user account is active.
- **Parameters**: `user` (principal)
- **Returns**: `bool`

## Deployment Guide

### Local Development

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy contract:
```clarity
::deploy_contract BiometricSecurity
```

### Testnet Deployment

1. Configure your Stacks address in `Clarinet.toml`
2. Deploy to testnet:
```bash
clarinet publish --testnet
```

### Mainnet Deployment

1. Ensure thorough testing on testnet
2. Configure mainnet settings
3. Deploy with sufficient STX for fees:
```bash
clarinet publish --mainnet
```

## Security Notes

### Data Protection
- **Hash-Only Storage**: Contract stores only cryptographic hashes of biometric data, never raw biometric information
- **Access Controls**: Functions are protected with proper authorization checks
- **Emergency Pause**: Contract can be paused in case of security incidents

### Risk Management
- **Risk Scoring**: Built-in risk assessment for each verification attempt
- **Attempt Logging**: All verification attempts are permanently logged
- **Time-Based Risk**: Risk scores increase based on time since last verification

### Best Practices
- Always use strong cryptographic hashing (SHA-256 or better) for biometric data
- Implement rate limiting in your application layer
- Regularly audit verification logs for suspicious patterns
- Use multi-factor authentication in addition to biometric verification

### Verification Levels
- **Level 1**: Basic verification
- **Level 2**: Standard verification
- **Level 3**: Enhanced verification
- **Level 4**: High-security verification
- **Level 5**: Maximum security verification

## Error Codes

- `u400`: Invalid biometric data
- `u401`: Unauthorized access
- `u403`: Verification failed
- `u404`: User not found
- `u409`: User already exists

## Contributing

This contract is designed for secure biometric authentication. When contributing:

1. Ensure all changes maintain security properties
2. Add comprehensive tests for new functionality
3. Follow Clarity coding standards
4. Document all public functions

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Disclaimer

This smart contract handles sensitive biometric authentication data. Always conduct thorough security audits before deploying to production environments. The developers are not responsible for any security vulnerabilities or data breaches resulting from improper implementation or usage.