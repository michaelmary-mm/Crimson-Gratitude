# Crimson Gratitude Smart Contract

A decentralized protocol built on the Stacks blockchain for tracking vital fluid contributions and rewarding contributors with STX tokens.

## Overview

Crimson Gratitude incentivizes life-saving contributions by creating a transparent, immutable record of each contribution while automatically calculating and distributing token rewards. The system supports eight fluid categories, tracks facility-level inventory, and enforces safe contribution intervals.

## Features

- **Contributor Registration & Verification**: Contributors enroll with their fluid category and undergo administrator verification before participating.
- **Automated Reward Calculation**: Standard gratitude of 1 STX per contribution, with a 0.5 STX bonus for scarce categories (Fusion-Minus, Origin-Minus).
- **Safety Interval Enforcement**: Minimum 60-day gap (~5,184,000 blocks) between contributions per contributor.
- **Inventory Management**: Real-time tracking of reserve levels across all fluid categories.
- **Access Control**: Only sanctioned facilities can log contributions and dispense reserve units.
- **Emergency Controls**: Protocol suspension capability for administrative emergencies.

## Fluid Categories

| ID | Category | Rarity |
|----|----------|--------|
| 1 | Alpha-Plus | Standard |
| 2 | Alpha-Minus | Standard |
| 3 | Beta-Plus | Standard |
| 4 | Beta-Minus | Standard |
| 5 | Fusion-Plus | Standard |
| 6 | Fusion-Minus | Scarce |
| 7 | Origin-Plus | Standard |
| 8 | Origin-Minus | Scarce |

## Contract Functions

### For Contributors

| Function | Description |
|----------|-------------|
| `enroll-contributor` | Register with a fluid category (1-8) |
| `withdraw-gratitude` | Claim accumulated STX rewards |
| `modify-contributor-category` | Update registered fluid category |

### For Sanctioned Facilities

| Function | Description |
|----------|-------------|
| `log-contribution` | Record a verified contributor's contribution |
| `dispense-reserve-unit` | Decrement inventory when a unit is used |

### For Administrator

| Function | Description |
|----------|-------------|
| `authenticate-contributor` | Verify a contributor's eligibility |
| `sanction-facility` | Authorize a facility to log contributions |
| `revoke-facility-sanction` | Remove facility authorization |
| `toggle-protocol-suspension` | Pause/unpause the protocol |

### Read-Only Queries

| Function | Description |
|----------|-------------|
| `fetch-contributor-profile` | Get contributor details |
| `fetch-contribution-record` | Get specific contribution data |
| `fetch-reserve-level` | Check inventory for a fluid category |
| `fetch-cumulative-contributions` | Total contributions recorded |
| `fetch-cumulative-gratitude` | Total rewards distributed |
| `eligible-to-contribute` | Check if contributor can contribute |
| `compute-gratitude` | Calculate reward for a fluid category |

## Workflow

1. **Setup**: Administrator deploys contract and sanctions authorized facilities.
2. **Enrollment**: Contributor calls `enroll-contributor` with their fluid category.
3. **Verification**: Administrator calls `authenticate-contributor` to verify the contributor.
4. **Contribution**: Sanctioned facility calls `log-contribution` after receiving a contribution.
5. **Reward Claim**: Contributor calls `withdraw-gratitude` to receive accumulated STX.

## Error Codes

| Code | Constant | Meaning |
|------|----------|---------|
| u100 | `err-admin-only` | Caller is not the administrator |
| u101 | `err-record-missing` | Contributor or record not found |
| u102 | `err-duplicate-entry` | Contributor already registered |
| u103 | `err-quantity-invalid` | Invalid amount specified |
| u104 | `err-funds-lacking` | Insufficient balance for operation |
| u105 | `err-access-denied` | Unauthorized action or protocol suspended |
| u106 | `err-category-invalid` | Fluid category not in range 1-8 |
| u107 | `err-interval-violation` | Contribution attempted too soon |

## Funding

The contract must hold sufficient STX to pay rewards. Use `provision-protocol` to transfer STX into the contract balance.

## Security Considerations

- Only the deploying address holds administrator privileges (non-transferable).
- Facilities must be explicitly sanctioned before logging contributions.
- Contributors must be authenticated before their contributions are accepted.
- The protocol can be suspended immediately in case of emergencies.

