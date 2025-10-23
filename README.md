# Catillate

**A Community-Based Universal Basic Income Distribution Protocol on Stacks Blockchain**

Catillate is a novel DeFi protocol that introduces equitable, community-governed Universal Basic Income (UBI) distribution through smart contracts on the Stacks blockchain. The system leverages reputation mechanics, quadratic voting, and anti-Sybil mechanisms to create sustainable, transparent, and fair income distribution pools.

---

## Overview

Catillate reimagines UBI distribution by combining blockchain transparency with sophisticated game theory. Communities can create autonomous UBI pools where members earn income based on participation, reputation, and verified identity—not just token holdings or arbitrary airdrops.

### Core Innovations

**Dynamic Reputation System**
- Members build reputation through participation and verified actions
- Reputation directly influences UBI allocation amounts
- Automatic decay mechanisms prevent inactive member advantages
- Staking options to boost reputation and earn rewards

**Quadratic Governance**
- Square root voting power prevents whale dominance
- Community proposals for pool parameters and policies
- Transparent on-chain voting with weighted participation
- Democratic decision-making at scale

**Anti-Gaming Mechanisms**
- Proof-of-humanity verification integration
- Cooldown periods between claims (approximately 1 week)
- Maximum member caps per pool (10,000 members)
- Tiered membership system with progressive benefits

**Sustainable Treasury**
- Protocol fee mechanism (default 2%, max 10%)
- Emergency controls and circuit breakers
- Yield optimization opportunities
- Transparent fund tracking

---

## Features

### Pool Management

**Create Pools**
Communities can launch custom UBI pools with configurable parameters including minimum reputation requirements, distribution amounts, and governance rules.

**Fund Pools**
Anyone can contribute to pool treasuries, creating a sustainable funding model for continuous UBI distribution.

**Multi-Pool Participation**
Members can join multiple pools simultaneously, each with independent reputation tracking and distribution schedules.

### Member System

**Tiered Membership**
- **Bronze**: Starting tier (1x multiplier)
- **Silver**: 2,000+ reputation, 40%+ participation (1.25x multiplier)
- **Gold**: 5,000+ reputation, 60%+ participation (1.5x multiplier)
- **Platinum**: 8,000+ reputation, 80%+ participation (2x multiplier)

**Reputation Building**
- Earn reputation through claiming, voting, and participation
- Stake STX to boost reputation scores
- Reputation caps at 10,000 points
- 5% decay per period encourages ongoing engagement

**Verification System**
Users can be verified through proof-of-humanity mechanisms, unlocking access to pools with higher reputation requirements and reducing Sybil attack vectors.

### UBI Distribution

**Dynamic Allocation**
UBI amounts are calculated based on multiple factors:
- Base distribution amount set by pool
- Member tier multiplier (1x to 2x)
- Reputation bonus (0% to 100%)
- Participation bonus (10% if score > 50)

**Claiming Process**
Members can claim UBI once per distribution period (approximately weekly). Each claim:
- Transfers net amount to member wallet
- Deducts protocol fee to treasury
- Updates member statistics
- Increments participation score
- Awards reputation points

**Batch Distribution**
Pool creators can execute batch distributions to multiple members, enabling efficient gas management for large communities.

### Governance

**Proposal System**
Members with sufficient reputation (500+) can create proposals for:
- Pool parameter changes
- Distribution amount adjustments
- Membership criteria modifications
- Treasury management decisions

**Voting Mechanism**
- Quadratic voting based on reputation (√reputation)
- Proposals have configurable voting durations
- Vote delegation and tracking
- Transparent vote tallies

**Execution**
Passed proposals can be executed by authorized members, with all actions recorded on-chain for full transparency.

### Reputation Staking

**Stake to Boost**
Members can stake STX tokens to boost their reputation:
- 1 reputation point per 0.01 STX staked
- Minimum staking period (1 week)
- Staking rewards tracked separately
- Instant reputation increase upon staking

**Unstaking**
After the cooldown period, members can unstake their STX:
- Full principal returned
- Reputation boost remains temporarily
- No penalty for unstaking

---

## Smart Contract Architecture

### Data Structures

**Pools**
Each pool contains:
- Creator and metadata
- Current balance
- Member count and distribution parameters
- Activity status and governance settings

**Members**
Member profiles track:
- Join date and reputation score
- Total claimed amounts and last claim block
- Participation score and tier status
- Verification status and score

**Proposals**
Governance proposals include:
- Pool ID and proposer
- Title and type
- Voting period and vote tallies
- Execution status

**Verification Registry**
Stores proof-of-humanity verification:
- Verification status and timestamp
- Verifier principal
- Verification score (0-1000)

**Reputation Stakes**
Tracks staking positions:
- Staked amount and timestamp
- Rewards earned
- Lock period status

### Constants

**Distribution Parameters**
- `BLOCKS-PER-DISTRIBUTION`: ~1 week (1008 blocks)
- `MIN-POOL-BALANCE`: 1 STX minimum
- `BASE-UBI-AMOUNT`: 0.1 STX base
- `MAX-POOL-MEMBERS`: 10,000 members

**Reputation Parameters**
- `MAX-REPUTATION`: 10,000 points
- `REPUTATION-DECAY-RATE`: 5% per period
- `VERIFICATION-THRESHOLD`: 100 points

**Governance Parameters**
- `GOVERNANCE-QUORUM`: 30% required
- Proposal reputation requirement: 500 points

### Security Features

**Access Controls**
- Contract owner privileges for critical functions
- Pool creator permissions for management
- Member-specific actions require verification
- Emergency admin capabilities

**Circuit Breakers**
- Global pause mechanism
- Pool-specific deactivation
- Emergency withdrawal functions
- Rate limiting on claims

**Validation**
- Input sanitization and bounds checking
- Balance verification before transfers
- Cooldown enforcement
- Reputation thresholds

---

## Usage

### For Pool Creators

**Creating a Pool**
```clarity
(contract-call? .catillate create-pool 
  "Community UBI Pool"  ;; Pool name
  u1000000              ;; Initial deposit (1 STX)
  u0                    ;; Minimum reputation (0 = open to all)
)
```

**Funding a Pool**
```clarity
(contract-call? .catillate fund-pool 
  u1                    ;; Pool ID
  u5000000              ;; Amount (5 STX)
)
```

**Batch Distribution**
```clarity
(contract-call? .catillate batch-distribute
  u1                    ;; Pool ID
  (list 'ST1... 'ST2... 'ST3...)  ;; Recipients
)
```

### For Members

**Joining a Pool**
```clarity
(contract-call? .catillate join-pool u1)
```

**Claiming UBI**
```clarity
(contract-call? .catillate claim-ubi u1)
```

**Upgrading Tier**
```clarity
(contract-call? .catillate upgrade-tier u1)
```

**Staking for Reputation**
```clarity
(contract-call? .catillate stake-for-reputation 
  u1                    ;; Pool ID
  u100000               ;; Amount (0.1 STX)
)
```

**Unstaking**
```clarity
(contract-call? .catillate unstake-reputation u1)
```

### For Governance

**Creating a Proposal**
```clarity
(contract-call? .catillate create-proposal
  u1                              ;; Pool ID
  "Increase distribution amount"  ;; Title
  "parameter-change"              ;; Type
  u1440                           ;; Duration (~10 days)
)
```

**Voting**
```clarity
(contract-call? .catillate vote-on-proposal
  u1      ;; Proposal ID
  true    ;; Vote for (true) or against (false)
)
```

### For Verifiers

**Verifying Users**
```clarity
(contract-call? .catillate verify-user
  'ST1...  ;; User principal
  u750     ;; Verification score (0-1000)
)
```

---

## Read-Only Functions

### Query Pool Information

```clarity
;; Get pool details
(contract-call? .catillate get-pool-info u1)

;; Get member information
(contract-call? .catillate get-member-info u1 'ST1...)

;; Calculate claimable amount
(contract-call? .catillate calculate-claimable-amount u1 'ST1...)
```

### Query Governance

```clarity
;; Get proposal details
(contract-call? .catillate get-proposal-info u1)

;; Get verification status
(contract-call? .catillate get-verification-status 'ST1...)
```

### Query Contract State

```clarity
;; Get treasury balance
(contract-call? .catillate get-treasury-balance)

;; Get total distributed
(contract-call? .catillate get-total-distributed)

;; Check if contract is paused
(contract-call? .catillate is-paused)

;; Get comprehensive stats
(contract-call? .catillate get-contract-stats)
```

---

## Economic Model

### Distribution Calculation

The UBI amount for each claim is calculated as:

```
Base Amount × Tier Multiplier × (1 + Reputation Bonus) × (1 + Participation Bonus)
```

**Example Calculation**
- Base Amount: 0.1 STX
- Tier: Gold (1.5x)
- Reputation: 6000 (60% bonus)
- Participation: 55 (10% bonus)

```
0.1 × 1.5 × 1.6 × 1.1 = 0.264 STX per claim
```

### Protocol Fees

A small percentage (default 2%) is collected from each distribution and stored in the treasury for:
- Protocol maintenance and upgrades
- Emergency fund reserves
- Community grants and initiatives
- Developer incentives

### Sustainable Funding

Pools remain sustainable through:
- Community contributions
- Yield from DeFi integration opportunities
- Protocol fee recycling
- Partner organization funding
- Grant programs

---

## Security Considerations

### Sybil Resistance

**Multi-Layer Defense**
- Proof-of-humanity verification requirement
- Reputation building over time
- Staking requirements for boosted benefits
- Cooldown periods between claims

### Smart Contract Security

**Best Practices Implemented**
- Checks-effects-interactions pattern
- Reentrancy protection through Clarity's design
- Integer overflow prevention (native to Clarity)
- Comprehensive input validation
- Access control on sensitive functions

### Emergency Response

**Protection Mechanisms**
- Global pause capability
- Emergency withdrawal functions
- Admin override for critical situations
- Time-locked critical operations

---

## Gas Optimization

### Efficient Storage

- Minimized on-chain data storage
- Calculated values over stored aggregates
- Efficient map key structures
- Pruning of historical data

### Batch Operations

- Batch distribution support
- Grouped claim processing
- Optimized loop structures
- Gas-conscious function design

---

## Governance

### Decentralized Control

Catillate is designed for progressive decentralization:

**Phase 1: Guided Launch**
- Core team maintains emergency controls
- Community governance for pool parameters
- Transparent decision-making process

**Phase 2: Community Governance**
- Expanded proposal types
- Reduced admin privileges
- Community-driven treasury management

**Phase 3: Full Decentralization**
- Complete community control
- Automated protocol upgrades
- DAO-managed treasury

### Proposal Types

**Parameter Changes**
- Distribution amounts
- Cooldown periods
- Fee rates
- Member limits

**Membership Rules**
- Verification requirements
- Reputation thresholds
- Tier progression criteria

**Treasury Management**
- Fund allocation
- Investment strategies
- Grant distributions

**Protocol Upgrades**
- Feature additions
- Security improvements
- Integration proposals

---

## Roadmap

### Current (v1.0)
- ✅ Core UBI distribution functionality
- ✅ Reputation and tier system
- ✅ Quadratic governance
- ✅ Basic verification support
- ✅ Emergency controls

### Near-Term (v1.1-1.2)
- Multi-token pool support (not just STX)
- Enhanced verification integrations
- Cross-pool reputation portability
- Advanced analytics dashboard
- Mobile-optimized interfaces

### Mid-Term (v2.0)
- Automated yield generation for pools
- NFT-gated pool access
- Reputation NFTs and badges
- Cross-chain bridge support
- Delegation and proxy voting

### Long-Term (v3.0)
- AI-powered Sybil detection
- Recursive UBI (pools funding pools)
- Global reputation network
- Impact measurement tools
- Full DAO transition

---

## Use Cases

### Community Support

**Local Communities**
Neighborhoods create pools to support members during economic hardship, natural disasters, or community development projects.

**Digital Communities**
Online communities (DAOs, Discord servers, forums) reward active members with recurring income.

### Creator Economy

**Content Creators**
Supporters fund pools that distribute income to creators, aligned with community engagement and quality metrics.

**Open Source**
Developer communities create sustainable funding for maintainers and contributors.

### Social Impact

**Charitable Organizations**
NGOs and nonprofits distribute aid transparently with reduced overhead and fraud.

**Emergency Relief**
Rapid deployment of financial assistance during crises with verifiable distribution.

### Experimental Economics

**Research Projects**
Academic institutions study UBI effects in controlled, transparent environments.

**Policy Testing**
Governments pilot UBI programs with full transparency and real-time data.

---

## Integration

### Frontend Integration

Catillate can be integrated into web applications using:

**Stacks.js**
```javascript
import { openContractCall } from '@stacks/connect';

const joinPool = async (poolId) => {
  await openContractCall({
    contractAddress: 'SP...',
    contractName: 'catillate',
    functionName: 'join-pool',
    functionArgs: [uintCV(poolId)],
    network: mainnet,
  });
};
```

**Direct RPC Calls**
Query contract state using the Stacks API for read-only operations.

### Wallet Support

Compatible with all Stacks wallets:
- Hiro Wallet
- Xverse
- Leather Wallet
- Asigna

### Analytics Integration

Track metrics via:
- On-chain data queries
- Stacks API endpoints
- Custom indexing solutions
- Third-party analytics platforms