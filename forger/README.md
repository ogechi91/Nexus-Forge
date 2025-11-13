# Nexus Forge

**A decentralized consensus protocol for weighted governance and resource allocation**

## Overview

Nexus Forge is a sophisticated smart contract protocol built on Clarity that implements a weighted voting governance system. It enables stakeholders to participate in decentralized decision-making processes where voting power is determined by stake commitment, participation history, and earned reputation.

## Key Features

###  Weighted Voting Mechanism
- Voting power calculated based on staked amount and participation metrics
- Dynamic reputation system that rewards active governance participation
- Delegation capabilities for proxy voting

###  Secure Governance Infrastructure
- Quorum-based proposal validation (40% threshold)
- Time-bound voting periods (~10 days / 1440 blocks)
- Emergency shutdown capabilities for protocol security

###  Transparent Participation Tracking
- Immutable vote records for full auditability
- Participant reputation scoring system
- Historical participation metrics

###  Token-Based Staking
- Native nexus-token fungible token
- NFT-based governance badges
- Minimum threshold requirements to prevent spam

## Protocol Architecture

### Core Components

**Proposals System**
- Proposal creation with title and description
- Voting period management
- Execution status tracking
- Support/opposition vote tallying

**Participant Management**
- Stake-based initialization
- Voting power calculation
- Reputation accumulation
- Activity timestamp tracking

**Delegation Framework**
- Flexible power delegation to trusted participants
- Revocable delegation mechanics
- Maintains voter autonomy

## Getting Started

### Prerequisites
- Clarity-compatible blockchain environment
- Stacks wallet for transaction signing
- Minimum stake amount: 1000 nexus-tokens

### Initialization

```clarity
;; Initialize as a participant with initial stake
(contract-call? .nexus-forge initialize-participant u5000)
```

### Creating a Proposal

```clarity
;; Create a new governance proposal
(contract-call? .nexus-forge create-proposal 
  "Protocol Upgrade v2.0" 
  u"Proposal to upgrade the protocol with enhanced security features")
```

### Casting a Vote

```clarity
;; Vote on proposal (true = for, false = against)
(contract-call? .nexus-forge cast-ballot u1 true)
```

## Voting Power Calculation

Voting power is calculated using the formula:
```
voting_power = staked_amount + (participation_count × 5)
```

Reputation bonuses apply at higher participation tiers:
- 500+ reputation: 150% multiplier
- 250+ reputation: 125% multiplier
- Below 250: 100% (base)

## Governance Parameters

| Parameter | Value | Description |
|-----------|-------|-------------|
| Minimum Threshold | 1000 tokens | Minimum stake to participate |
| Quorum Percentage | 40% | Required participation for valid proposals |
| Voting Duration | 1440 blocks | ~10 days voting window |
| Reputation Increment | 10 points | Earned per vote cast |

## Security Considerations

- **Owner-only functions**: Emergency shutdown capability restricted to contract owner
- **Vote integrity**: Once-per-proposal voting enforcement
- **Sybil resistance**: Minimum stake requirements
- **Time-based validation**: Proposals can only be voted on during active period

## Read-Only Functions

Query protocol state without gas costs:

```clarity
;; Get proposal details
(get-proposal-details u1)

;; Check participant information
(get-participant-info 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Calculate quorum status
(calculate-quorum-status u1)

;; Get effective voting power (after delegations)
(get-effective-voting-power 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-authorized | Caller not registered as participant |
| u102 | err-invalid-proposal | Proposal ID does not exist |
| u103 | err-already-voted | Participant has already voted on proposal |
| u104 | err-proposal-closed | Voting period has ended |
| u105 | err-insufficient-power | Insufficient voting power for operation |
| u106 | err-invalid-parameters | Invalid function parameters |

## Roadmap

- [ ] Multi-signature proposal execution
- [ ] Quadratic voting mechanisms
- [ ] Integration with external oracle systems
- [ ] Cross-chain governance bridges
- [ ] Advanced reputation algorithms