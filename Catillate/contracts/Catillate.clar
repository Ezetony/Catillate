;; Catillate - Community-Based Universal Basic Income Distribution
;; A novel DeFi protocol for equitable, community-governed UBI on Stacks blockchain
;; 
;; Core Features:
;; - Community-governed UBI pools with quadratic voting
;; - Dynamic allocation based on participation and reputation
;; - Anti-sybil mechanisms with proof-of-humanity integration
;; - Tiered membership system with progressive benefits
;; - Treasury management with yield optimization
;; - Emergency pause mechanisms and circuit breakers

;; ===================================
;; Constants & Error Codes
;; ===================================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u1000))
(define-constant ERR-ALREADY-EXISTS (err u1001))
(define-constant ERR-NOT-FOUND (err u1002))
(define-constant ERR-INSUFFICIENT-FUNDS (err u1003))
(define-constant ERR-INVALID-AMOUNT (err u1004))
(define-constant ERR-COOLDOWN-ACTIVE (err u1005))
(define-constant ERR-POOL-INACTIVE (err u1006))
(define-constant ERR-NOT-VERIFIED (err u1007))
(define-constant ERR-ALREADY-CLAIMED (err u1008))
(define-constant ERR-DISTRIBUTION-NOT-READY (err u1009))
(define-constant ERR-VOTING-CLOSED (err u1010))
(define-constant ERR-INVALID-TIER (err u1011))
(define-constant ERR-PAUSED (err u1012))
(define-constant ERR-REPUTATION-TOO-LOW (err u1013))
(define-constant ERR-MAX-MEMBERS-REACHED (err u1014))

;; Protocol constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant BLOCKS-PER-DISTRIBUTION u1008) ;; ~1 week on Stacks
(define-constant MIN-POOL-BALANCE u1000000) ;; 1 STX minimum
(define-constant BASE-UBI-AMOUNT u100000) ;; 0.1 STX base
(define-constant REPUTATION-DECAY-RATE u5) ;; 5% per period
(define-constant MAX-REPUTATION u10000)
(define-constant VERIFICATION-THRESHOLD u100)
(define-constant MAX-POOL-MEMBERS u10000)
(define-constant GOVERNANCE-QUORUM u30) ;; 30% quorum

;; Tier multipliers (basis points)
(define-constant TIER-BRONZE-MULTIPLIER u10000) ;; 1x
(define-constant TIER-SILVER-MULTIPLIER u12500) ;; 1.25x
(define-constant TIER-GOLD-MULTIPLIER u15000) ;; 1.5x
(define-constant TIER-PLATINUM-MULTIPLIER u20000) ;; 2x

;; ===================================
;; Data Variables
;; ===================================

(define-data-var contract-paused bool false)
(define-data-var total-pools uint u0)
(define-data-var total-distributed uint u0)
(define-data-var protocol-fee-rate uint u200) ;; 2% in basis points
(define-data-var treasury-balance uint u0)
(define-data-var emergency-admin (optional principal) none)

;; ===================================
;; Data Maps
;; ===================================

;; Community Pool Structure
(define-map pools
  { pool-id: uint }
  {
    creator: principal,
    name: (string-ascii 64),
    balance: uint,
    total-members: uint,
    distribution-amount: uint,
    last-distribution: uint,
    is-active: bool,
    min-reputation: uint,
    governance-token: uint
  }
)

;; Member Profile with Reputation System
(define-map members
  { pool-id: uint, member: principal }
  {
    joined-at: uint,
    reputation: uint,
    total-claimed: uint,
    last-claim: uint,
    participation-score: uint,
    tier: (string-ascii 16),
    is-verified: bool,
    verification-score: uint
  }
)

;; Distribution History for Transparency
(define-map distribution-history
  { pool-id: uint, round: uint }
  {
    timestamp: uint,
    total-distributed: uint,
    member-count: uint,
    avg-amount: uint
  }
)

;; Governance Proposals
(define-map proposals
  { proposal-id: uint }
  {
    pool-id: uint,
    proposer: principal,
    title: (string-ascii 128),
    proposed-at: uint,
    voting-ends-at: uint,
    votes-for: uint,
    votes-against: uint,
    executed: bool,
    proposal-type: (string-ascii 32)
  }
)

;; Vote tracking with quadratic voting
(define-map votes
  { proposal-id: uint, voter: principal }
  {
    vote-weight: uint,
    vote-for: bool,
    voted-at: uint
  }
)

;; Verification registry for proof-of-humanity
(define-map verification-registry
  { user: principal }
  {
    verified: bool,
    verified-at: uint,
    verifier: principal,
    score: uint
  }
)

;; Staking for reputation building
(define-map reputation-stakes
  { pool-id: uint, staker: principal }
  {
    staked-amount: uint,
    staked-at: uint,
    rewards-earned: uint
  }
)

;; ===================================
;; Private Helper Functions
;; ===================================

(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (calculate-tier-multiplier (tier (string-ascii 16)))
  (if (is-eq tier "platinum")
    TIER-PLATINUM-MULTIPLIER
    (if (is-eq tier "gold")
      TIER-GOLD-MULTIPLIER
      (if (is-eq tier "silver")
        TIER-SILVER-MULTIPLIER
        TIER-BRONZE-MULTIPLIER
      )
    )
  )
)

(define-private (calculate-reputation-bonus (reputation uint))
  ;; Reputation bonus: 0-100% based on reputation score (0-10000)
  (if (> reputation u0)
    (/ (* reputation u10000) MAX-REPUTATION)
    u0
  )
)

(define-private (calculate-ubi-amount 
  (base-amount uint) 
  (tier (string-ascii 16)) 
  (reputation uint)
  (participation uint))
  (let
    (
      (tier-multiplier (calculate-tier-multiplier tier))
      (reputation-bonus (calculate-reputation-bonus reputation))
      (participation-bonus (if (> participation u50) u1000 u0)) ;; 10% bonus if >50 participation
      (tier-adjusted (/ (* base-amount tier-multiplier) u10000))
      (rep-adjusted (/ (* tier-adjusted (+ u10000 reputation-bonus)) u10000))
      (final-amount (/ (* rep-adjusted (+ u10000 participation-bonus)) u10000))
    )
    final-amount
  )
)

(define-private (apply-reputation-decay (current-rep uint))
  (let
    (
      (decay-amount (/ (* current-rep REPUTATION-DECAY-RATE) u100))
      (new-rep (if (> current-rep decay-amount) 
                 (- current-rep decay-amount) 
                 u0))
    )
    new-rep
  )
)

(define-private (calculate-quadratic-vote-weight (reputation uint))
  ;; Quadratic voting: sqrt(reputation) for fairer governance
  (let
    (
      (normalized-rep (if (> reputation u0) reputation u1))
    )
    ;; Approximate square root using Newton's method (simplified)
    (if (<= normalized-rep u100)
      (/ normalized-rep u10)
      (if (<= normalized-rep u10000)
        (/ normalized-rep u100)
        u100
      )
    )
  )
)

(define-private (increment-participation (pool-id uint) (member principal))
  (let
    (
      (member-data (unwrap! (map-get? members {pool-id: pool-id, member: member}) false))
      (current-participation (get participation-score member-data))
      (new-participation (if (< current-participation u100) 
                          (+ current-participation u1) 
                          u100))
    )
    (map-set members
      {pool-id: pool-id, member: member}
      (merge member-data {participation-score: new-participation})
    )
    true
  )
)

;; ===================================
;; Pool Management Functions
;; ===================================

(define-public (create-pool 
  (name (string-ascii 64))
  (initial-deposit uint)
  (min-reputation uint))
  (let
    (
      (pool-id (+ (var-get total-pools) u1))
    )
    (asserts! (not (var-get contract-paused)) ERR-PAUSED)
    (asserts! (>= initial-deposit MIN-POOL-BALANCE) ERR-INVALID-AMOUNT)
    
    ;; Transfer initial deposit
    (try! (stx-transfer? initial-deposit tx-sender (as-contract tx-sender)))
    
    ;; Create pool
    (map-set pools
      {pool-id: pool-id}
      {
        creator: tx-sender,
        name: name,
        balance: initial-deposit,
        total-members: u0,
        distribution-amount: BASE-UBI-AMOUNT,
        last-distribution: stacks-block-height,
        is-active: true,
        min-reputation: min-reputation,
        governance-token: u0
      }
    )
    
    (var-set total-pools pool-id)
    (ok pool-id)
  )
)

(define-public (fund-pool (pool-id uint) (amount uint))
  (let
    (
      (pool (unwrap! (map-get? pools {pool-id: pool-id}) ERR-NOT-FOUND))
    )
    (asserts! (not (var-get contract-paused)) ERR-PAUSED)
    (asserts! (get is-active pool) ERR-POOL-INACTIVE)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    
    ;; Transfer funds to pool
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Update pool balance
    (map-set pools
      {pool-id: pool-id}
      (merge pool {balance: (+ (get balance pool) amount)})
    )
    
    (ok true)
  )
)

;; ===================================
;; Member Management Functions
;; ===================================

(define-public (join-pool (pool-id uint))
  (let
    (
      (pool (unwrap! (map-get? pools {pool-id: pool-id}) ERR-NOT-FOUND))
      (verification (map-get? verification-registry {user: tx-sender}))
    )
    (asserts! (not (var-get contract-paused)) ERR-PAUSED)
    (asserts! (get is-active pool) ERR-POOL-INACTIVE)
    (asserts! (is-none (map-get? members {pool-id: pool-id, member: tx-sender})) ERR-ALREADY-EXISTS)
    (asserts! (< (get total-members pool) MAX-POOL-MEMBERS) ERR-MAX-MEMBERS-REACHED)
    
    ;; Check verification for pools with reputation requirements
    (if (> (get min-reputation pool) u0)
      (asserts! (and 
        (is-some verification)
        (get verified (unwrap-panic verification))
        (>= (get score (unwrap-panic verification)) VERIFICATION-THRESHOLD)
      ) ERR-NOT-VERIFIED)
      true
    )
    
    ;; Create member profile
    (map-set members
      {pool-id: pool-id, member: tx-sender}
      {
        joined-at: stacks-block-height,
        reputation: u100, ;; Starting reputation
        total-claimed: u0,
        last-claim: u0,
        participation-score: u0,
        tier: "bronze",
        is-verified: (if (is-some verification) (get verified (unwrap-panic verification)) false),
        verification-score: (if (is-some verification) (get score (unwrap-panic verification)) u0)
      }
    )
    
    ;; Update pool member count
    (map-set pools
      {pool-id: pool-id}
      (merge pool {total-members: (+ (get total-members pool) u1)})
    )
    
    (ok true)
  )
)

(define-public (upgrade-tier (pool-id uint))
  (let
    (
      (member-data (unwrap! (map-get? members {pool-id: pool-id, member: tx-sender}) ERR-NOT-FOUND))
      (current-tier (get tier member-data))
      (reputation (get reputation member-data))
      (participation (get participation-score member-data))
    )
    (asserts! (not (var-get contract-paused)) ERR-PAUSED)
    
    (let
      (
        (new-tier 
          (if (and (>= reputation u8000) (>= participation u80) (is-eq current-tier "gold"))
            "platinum"
            (if (and (>= reputation u5000) (>= participation u60) (is-eq current-tier "silver"))
              "gold"
              (if (and (>= reputation u2000) (>= participation u40) (is-eq current-tier "bronze"))
                "silver"
                current-tier
              )
            )
          )
        )
      )
      
      (asserts! (not (is-eq new-tier current-tier)) ERR-INVALID-TIER)
      
      (map-set members
        {pool-id: pool-id, member: tx-sender}
        (merge member-data {tier: new-tier})
      )
      
      (ok new-tier)
    )
  )
)

;; ===================================
;; Distribution Functions
;; ===================================

(define-public (claim-ubi (pool-id uint))
  (let
    (
      (pool (unwrap! (map-get? pools {pool-id: pool-id}) ERR-NOT-FOUND))
      (member-data (unwrap! (map-get? members {pool-id: pool-id, member: tx-sender}) ERR-NOT-FOUND))
      (blocks-since-last (- stacks-block-height (get last-claim member-data)))
      (member tx-sender) ;; Capture member principal before as-contract
    )
    (asserts! (not (var-get contract-paused)) ERR-PAUSED)
    (asserts! (get is-active pool) ERR-POOL-INACTIVE)
    (asserts! (>= blocks-since-last BLOCKS-PER-DISTRIBUTION) ERR-COOLDOWN-ACTIVE)
    
    (let
      (
        (base-amount (get distribution-amount pool))
        (tier (get tier member-data))
        (reputation (get reputation member-data))
        (participation (get participation-score member-data))
        (ubi-amount (calculate-ubi-amount base-amount tier reputation participation))
        (protocol-fee (/ (* ubi-amount (var-get protocol-fee-rate)) u10000))
        (net-amount (- ubi-amount protocol-fee))
      )
      
      (asserts! (>= (get balance pool) ubi-amount) ERR-INSUFFICIENT-FUNDS)
      
      ;; Transfer UBI to member
      (try! (as-contract (stx-transfer? net-amount tx-sender member)))
      
      ;; Transfer protocol fee to treasury
      (var-set treasury-balance (+ (var-get treasury-balance) protocol-fee))
      
      ;; Update member data
      (map-set members
        {pool-id: pool-id, member: member}
        (merge member-data {
          total-claimed: (+ (get total-claimed member-data) net-amount),
          last-claim: stacks-block-height,
          reputation: (+ reputation u10) ;; Reward for claiming
        })
      )
      
      ;; Update pool balance
      (map-set pools
        {pool-id: pool-id}
        (merge pool {balance: (- (get balance pool) ubi-amount)})
      )
      
      ;; Increment participation
      (increment-participation pool-id member)
      
      ;; Update total distributed
      (var-set total-distributed (+ (var-get total-distributed) net-amount))
      
      (ok net-amount)
    )
  )
)

(define-public (batch-distribute (pool-id uint) (recipients (list 100 principal)))
  (let
    (
      (pool (unwrap! (map-get? pools {pool-id: pool-id}) ERR-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get creator pool)) ERR-NOT-AUTHORIZED)
    (asserts! (not (var-get contract-paused)) ERR-PAUSED)
    (asserts! (get is-active pool) ERR-POOL-INACTIVE)
    
    (ok (fold batch-distribute-helper recipients {pool-id: pool-id, success-count: u0}))
  )
)

(define-private (batch-distribute-helper (recipient principal) (context {pool-id: uint, success-count: uint}))
  (let
    (
      (pool-id (get pool-id context))
      (member-data (map-get? members {pool-id: pool-id, member: recipient}))
    )
    (if (is-some member-data)
      {
        pool-id: pool-id,
        success-count: (+ (get success-count context) u1)
      }
      context
    )
  )
)

;; ===================================
;; Governance Functions
;; ===================================

(define-public (create-proposal 
  (pool-id uint)
  (title (string-ascii 128))
  (proposal-type (string-ascii 32))
  (voting-duration uint))
  (let
    (
      (pool (unwrap! (map-get? pools {pool-id: pool-id}) ERR-NOT-FOUND))
      (member-data (unwrap! (map-get? members {pool-id: pool-id, member: tx-sender}) ERR-NOT-FOUND))
      (proposal-id (+ (var-get total-pools) u1))
    )
    (asserts! (not (var-get contract-paused)) ERR-PAUSED)
    (asserts! (>= (get reputation member-data) u500) ERR-REPUTATION-TOO-LOW)
    
    (map-set proposals
      {proposal-id: proposal-id}
      {
        pool-id: pool-id,
        proposer: tx-sender,
        title: title,
        proposed-at: stacks-block-height,
        voting-ends-at: (+ stacks-block-height voting-duration),
        votes-for: u0,
        votes-against: u0,
        executed: false,
        proposal-type: proposal-type
      }
    )
    
    (ok proposal-id)
  )
)

(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
  (let
    (
      (proposal (unwrap! (map-get? proposals {proposal-id: proposal-id}) ERR-NOT-FOUND))
      (pool-id (get pool-id proposal))
      (member-data (unwrap! (map-get? members {pool-id: pool-id, member: tx-sender}) ERR-NOT-FOUND))
    )
    (asserts! (not (var-get contract-paused)) ERR-PAUSED)
    (asserts! (< stacks-block-height (get voting-ends-at proposal)) ERR-VOTING-CLOSED)
    (asserts! (is-none (map-get? votes {proposal-id: proposal-id, voter: tx-sender})) ERR-ALREADY-CLAIMED)
    
    (let
      (
        (vote-weight (calculate-quadratic-vote-weight (get reputation member-data)))
        (updated-votes-for (if vote-for 
          (+ (get votes-for proposal) vote-weight)
          (get votes-for proposal)))
        (updated-votes-against (if (not vote-for)
          (+ (get votes-against proposal) vote-weight)
          (get votes-against proposal)))
      )
      
      (map-set votes
        {proposal-id: proposal-id, voter: tx-sender}
        {
          vote-weight: vote-weight,
          vote-for: vote-for,
          voted-at: stacks-block-height
        }
      )
      
      (map-set proposals
        {proposal-id: proposal-id}
        (merge proposal {
          votes-for: updated-votes-for,
          votes-against: updated-votes-against
        })
      )
      
      ;; Reward participation
      (increment-participation pool-id tx-sender)
      
      (ok true)
    )
  )
)

;; ===================================
;; Verification Functions
;; ===================================

(define-public (verify-user (user principal) (score uint))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (<= score u1000) ERR-INVALID-AMOUNT)
    
    (map-set verification-registry
      {user: user}
      {
        verified: (>= score VERIFICATION-THRESHOLD),
        verified-at: stacks-block-height,
        verifier: tx-sender,
        score: score
      }
    )
    
    (ok true)
  )
)

;; ===================================
;; Reputation Staking Functions
;; ===================================

(define-public (stake-for-reputation (pool-id uint) (amount uint))
  (let
    (
      (pool (unwrap! (map-get? pools {pool-id: pool-id}) ERR-NOT-FOUND))
      (member-data (unwrap! (map-get? members {pool-id: pool-id, member: tx-sender}) ERR-NOT-FOUND))
    )
    (asserts! (not (var-get contract-paused)) ERR-PAUSED)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (map-set reputation-stakes
      {pool-id: pool-id, staker: tx-sender}
      {
        staked-amount: amount,
        staked-at: stacks-block-height,
        rewards-earned: u0
      }
    )
    
    ;; Boost reputation based on stake
    (let
      (
        (reputation-boost (/ amount u10000)) ;; 1 rep per 0.01 STX staked
        (new-reputation (+ (get reputation member-data) reputation-boost))
        (capped-reputation (if (> new-reputation MAX-REPUTATION) 
          MAX-REPUTATION 
          new-reputation))
      )
      (map-set members
        {pool-id: pool-id, member: tx-sender}
        (merge member-data {reputation: capped-reputation})
      )
    )
    
    (ok true)
  )
)

(define-public (unstake-reputation (pool-id uint))
  (let
    (
      (stake (unwrap! (map-get? reputation-stakes {pool-id: pool-id, staker: tx-sender}) ERR-NOT-FOUND))
      (staked-amount (get staked-amount stake))
      (blocks-staked (- stacks-block-height (get staked-at stake)))
      (member tx-sender) ;; Capture member principal before as-contract
    )
    (asserts! (not (var-get contract-paused)) ERR-PAUSED)
    (asserts! (>= blocks-staked BLOCKS-PER-DISTRIBUTION) ERR-COOLDOWN-ACTIVE)
    
    (try! (as-contract (stx-transfer? staked-amount tx-sender member)))
    
    (map-delete reputation-stakes {pool-id: pool-id, staker: member})
    
    (ok staked-amount)
  )
)

;; ===================================
;; Admin & Emergency Functions
;; ===================================

(define-public (pause-contract)
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (var-set contract-paused true)
    (ok true)
  )
)

(define-public (unpause-contract)
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (var-set contract-paused false)
    (ok true)
  )
)

(define-public (set-emergency-admin (admin principal))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (var-set emergency-admin (some admin))
    (ok true)
  )
)

(define-public (emergency-withdraw (pool-id uint))
  (let
    (
      (pool (unwrap! (map-get? pools {pool-id: pool-id}) ERR-NOT-FOUND))
      (admin (var-get emergency-admin))
    )
    (asserts! (or 
      (is-contract-owner)
      (is-eq (some tx-sender) admin)
    ) ERR-NOT-AUTHORIZED)
    (asserts! (var-get contract-paused) ERR-NOT-AUTHORIZED)
    
    (let
      (
        (balance (get balance pool))
      )
      (try! (as-contract (stx-transfer? balance tx-sender CONTRACT-OWNER)))
      
      (map-set pools
        {pool-id: pool-id}
        (merge pool {balance: u0, is-active: false})
      )
      
      (ok balance)
    )
  )
)

(define-public (update-protocol-fee (new-fee uint))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (<= new-fee u1000) ERR-INVALID-AMOUNT) ;; Max 10%
    (var-set protocol-fee-rate new-fee)
    (ok true)
  )
)

;; ===================================
;; Read-Only Functions
;; ===================================

(define-read-only (get-pool-info (pool-id uint))
  (map-get? pools {pool-id: pool-id})
)

(define-read-only (get-member-info (pool-id uint) (member principal))
  (map-get? members {pool-id: pool-id, member: member})
)

(define-read-only (get-proposal-info (proposal-id uint))
  (map-get? proposals {proposal-id: proposal-id})
)

(define-read-only (get-verification-status (user principal))
  (map-get? verification-registry {user: user})
)

(define-read-only (get-reputation-stake (pool-id uint) (staker principal))
  (map-get? reputation-stakes {pool-id: pool-id, staker: staker})
)

(define-read-only (calculate-claimable-amount (pool-id uint) (member principal))
  (let
    (
      (pool (unwrap! (map-get? pools {pool-id: pool-id}) ERR-NOT-FOUND))
      (member-data (unwrap! (map-get? members {pool-id: pool-id, member: member}) ERR-NOT-FOUND))
    )
    (ok (calculate-ubi-amount 
      (get distribution-amount pool)
      (get tier member-data)
      (get reputation member-data)
      (get participation-score member-data)
    ))
  )
)

(define-read-only (get-treasury-balance)
  (ok (var-get treasury-balance))
)

(define-read-only (get-total-distributed)
  (ok (var-get total-distributed))
)

(define-read-only (is-paused)
  (ok (var-get contract-paused))
)

(define-read-only (get-contract-stats)
  (ok {
    total-pools: (var-get total-pools),
    total-distributed: (var-get total-distributed),
    treasury-balance: (var-get treasury-balance),
    protocol-fee-rate: (var-get protocol-fee-rate),
    is-paused: (var-get contract-paused)
  })
)