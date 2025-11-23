# WasteFlow

A core protocol that tokenizes recycling processes, providing on-chain proof of circular economy metrics and material flow tracking on the Stacks blockchain.

## Overview

WasteFlow is a Clarity smart contract that enables transparent and verifiable recycling operations by creating fungible recycling credits for verified waste processing. The protocol supports multiple material types with differentiated credit multipliers, encouraging sustainable waste management practices through blockchain-based incentivization.

## Features

- **Tokenized Recycling Credits**: Fungible token system representing verified recycling efforts
- **Multi-Material Support**: Five distinct material types with customized credit multipliers
  - Plastic (1.5x multiplier)
  - Glass (1.2x multiplier)
  - Metal (2.0x multiplier)
  - Paper (1.0x multiplier)
  - Organic (0.8x multiplier)
- **Verifier Authorization System**: Controlled verification process through authorized recycling facilities and auditors
- **Batch Tracking**: Complete on-chain tracking of recycling batches with metadata support
- **User Statistics**: Comprehensive tracking of individual recycler performance
- **Material Analytics**: Aggregate statistics per material type for circular economy insights
- **Credit Management**: Transfer and burn mechanisms for recycling credits
- **Protocol Governance**: Owner-controlled protocol activation and verifier management

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 3
- **Contract Version**: 1.0.0
- **Token Standard**: Fungible Token (FT)
- **Base Credit Calculation**: 1 kg = 10 base credits (before material multiplier)

### Material Type Constants

| Material | ID | Multiplier | Credits per kg |
|----------|------|------------|----------------|
| Plastic  | 1    | 150%       | 15             |
| Glass    | 2    | 120%       | 12             |
| Metal    | 3    | 200%       | 20             |
| Paper    | 4    | 100%       | 10             |
| Organic  | 5    | 80%        | 8              |

### Error Codes

- `u100`: Owner-only operation
- `u101`: Not authorized
- `u102`: Invalid material type
- `u103`: Invalid amount
- `u104`: Batch not found
- `u105`: Already verified
- `u106`: Not verified
- `u107`: Insufficient credits

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v2.0.0 or higher
- Node.js v18 or higher
- npm or yarn package manager

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd WasteFlow
```

2. Navigate to the contract directory:
```bash
cd WasteFlow_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify installation:
```bash
clarinet --version
```

## Usage Examples

### Submit a Recycling Batch

```clarity
;; Submit 50 kg of plastic waste with metadata
(contract-call? .WasteFlow submit-batch
  u1  ;; MATERIAL-PLASTIC
  u50 ;; 50 kg
  (some "ipfs://QmX..."))  ;; optional metadata URI
```

### Verify a Batch (Authorized Verifier)

```clarity
;; Verify batch #1 and issue credits
(contract-call? .WasteFlow verify-batch u1)
;; Returns: (ok u750) - 750 credits issued (50kg * 10 * 1.5)
```

### Transfer Recycling Credits

```clarity
;; Transfer 100 credits to another address
(contract-call? .WasteFlow transfer
  u100
  tx-sender
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Burn Credits

```clarity
;; Burn 50 credits for offset or redemption
(contract-call? .WasteFlow burn u50)
```

### Query Operations

```clarity
;; Get batch details
(contract-call? .WasteFlow get-batch u1)

;; Get user statistics
(contract-call? .WasteFlow get-user-stats tx-sender)

;; Get material statistics
(contract-call? .WasteFlow get-material-stats u1) ;; Plastic stats

;; Get credit balance
(contract-call? .WasteFlow get-credit-balance tx-sender)

;; Get protocol statistics
(contract-call? .WasteFlow get-protocol-stats)

;; Calculate credits for material and weight
(contract-call? .WasteFlow calculate-credits u3 u100) ;; 100kg metal = 2000 credits
```

## Contract Functions Documentation

### Public Functions

#### Administrative Functions

**set-verifier**
```clarity
(define-public (set-verifier (verifier principal) (authorized bool)))
```
Authorizes or revokes verifier status. Only callable by contract owner.

**set-protocol-status**
```clarity
(define-public (set-protocol-status (active bool)))
```
Enables or disables the protocol. Only callable by contract owner.

#### Core Functions

**submit-batch**
```clarity
(define-public (submit-batch (material-type uint) (weight-kg uint) (metadata-uri (optional (string-ascii 256)))))
```
Submits a new recycling batch for verification. Returns batch ID.
- Validates material type and weight
- Creates batch record with timestamp
- Updates user statistics
- Requires protocol to be active

**verify-batch**
```clarity
(define-public (verify-batch (batch-id uint)))
```
Verifies a recycling batch and issues credits. Only callable by authorized verifiers.
- Validates batch exists and is unverified
- Calculates and mints credits based on material type and weight
- Updates batch status and statistics
- Records verifier identity

**transfer**
```clarity
(define-public (transfer (amount uint) (sender principal) (recipient principal)))
```
Transfers recycling credits between addresses. Sender must be tx-sender.

**burn**
```clarity
(define-public (burn (amount uint)))
```
Burns recycling credits from caller's balance. Used for redemption or offset purposes.

### Read-Only Functions

**is-verifier**
```clarity
(define-read-only (is-verifier (address principal)))
```
Returns whether an address is an authorized verifier.

**get-batch**
```clarity
(define-read-only (get-batch (batch-id uint)))
```
Returns complete batch information including recycler, material type, weight, verification status, and credits issued.

**get-user-stats**
```clarity
(define-read-only (get-user-stats (user principal)))
```
Returns user statistics: total batches, total weight, total credits earned, and last activity.

**get-material-stats**
```clarity
(define-read-only (get-material-stats (material-type uint)))
```
Returns material-specific statistics: total weight, total batches, and total credits.

**get-credit-balance**
```clarity
(define-read-only (get-credit-balance (account principal)))
```
Returns recycling credit balance for an account.

**get-total-credits**
```clarity
(define-read-only (get-total-credits))
```
Returns total supply of recycling credits in circulation.

**get-protocol-stats**
```clarity
(define-read-only (get-protocol-stats))
```
Returns comprehensive protocol statistics including total batches, total recycled weight, total credits issued, verifier count, and protocol status.

**get-contract-owner**
```clarity
(define-read-only (get-contract-owner))
```
Returns the contract owner's principal.

**is-valid-material**
```clarity
(define-read-only (is-valid-material (material-type uint)))
```
Validates whether a material type is supported.

**calculate-credits**
```clarity
(define-read-only (calculate-credits (material-type uint) (weight-kg uint)))
```
Calculates credits for a given material type and weight without issuing them.

## Development

### Running Tests

```bash
npm test
```

### Running Tests with Coverage

```bash
npm run test:report
```

### Watch Mode

```bash
npm run test:watch
```

### Check Contract

```bash
clarinet check
```

### Console Testing

```bash
clarinet console
```

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

3. Verify deployment on [Stacks Explorer](https://explorer.stacks.co/?chain=testnet)

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Review and audit the contract thoroughly

3. Deploy using Clarinet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

4. Initialize the protocol:
   - Set initial verifiers using `set-verifier`
   - Confirm protocol status with `set-protocol-status`

5. Verify deployment on [Stacks Explorer](https://explorer.stacks.co/?chain=mainnet)

### Post-Deployment Checklist

- [ ] Verify contract deployment on block explorer
- [ ] Test all public functions with small amounts
- [ ] Authorize initial verifiers
- [ ] Document contract address and deployment details
- [ ] Set up monitoring for contract events
- [ ] Communicate contract address to users and integrators

## Security Notes

### Access Control

- **Owner Functions**: `set-verifier` and `set-protocol-status` can only be called by the contract deployer
- **Verifier Functions**: `verify-batch` requires caller to be an authorized verifier
- **Transfer Authorization**: Transfers require sender to be tx-sender, preventing unauthorized transfers

### Verification Flow

1. Users submit batches with weight and material type
2. Batches start in unverified state with zero credits
3. Only authorized verifiers can verify batches
4. Verification is permanent and cannot be reversed
5. Credits are only minted upon verification

### Best Practices

- **Verifier Selection**: Only authorize trusted recycling facilities and auditors as verifiers
- **Metadata Verification**: Use IPFS or similar decentralized storage for batch metadata
- **Batch Validation**: Implement off-chain verification processes before on-chain verification
- **Credit Burns**: Ensure proper redemption mechanisms are in place before allowing credit burns
- **Protocol Pausing**: Use `set-protocol-status` to pause batch submissions during emergencies

### Audit Considerations

- The contract uses standard Clarity patterns for access control
- Arithmetic operations use safe Clarity built-ins without overflow risks
- No re-entrancy vulnerabilities due to Clarity's design
- State changes follow checks-effects-interactions pattern
- Consider third-party audit before mainnet deployment

### Limitations

- Batch verification cannot be revoked once completed
- Material types are fixed and cannot be added without contract upgrade
- Credit multipliers are constant and cannot be adjusted post-deployment
- No built-in governance for protocol parameter updates

## Integration Guide

### For Recycling Facilities

1. Obtain verifier authorization from contract owner
2. Implement off-chain verification processes
3. Call `verify-batch` after physical verification
4. Track verification statistics using `get-material-stats`

### For Recyclers

1. Submit batches using `submit-batch` with accurate weight and material type
2. Include metadata URI pointing to supporting documentation
3. Monitor batch status using `get-batch`
4. Track personal statistics with `get-user-stats`
5. Manage credits through `transfer` and `burn` functions

### For Applications

1. Use read-only functions to display protocol statistics
2. Calculate expected credits with `calculate-credits`
3. Monitor user balances with `get-credit-balance`
4. Display material-specific data using `get-material-stats`
5. Verify batch authenticity through batch ID lookups

## License

ISC

## Contributing

Contributions are welcome. Please submit pull requests or open issues for bugs and feature requests.

## Contact

For questions and support, please open an issue in the repository.

## Acknowledgments

Built on the Stacks blockchain using Clarity smart contract language.
