;; InvestDAO - On-Chain Investment Club
;; A decentralized investment club for collective portfolio management
;; Members can pool funds, propose investments, vote on decisions, and share profits

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-MEMBER (err u101))
(define-constant ERR-NOT-MEMBER (err u102))
(define-constant ERR-INSUFFICIENT-FUNDS (err u103))
(define-constant ERR-INVALID-PROPOSAL (err u104))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u105))
(define-constant ERR-VOTING-ENDED (err u106))
(define-constant ERR-ALREADY-VOTED (err u107))
(define-constant ERR-PROPOSAL-NOT-APPROVED (err u108))
(define-constant ERR-PROPOSAL-ALREADY-EXECUTED (err u109))
(define-constant ERR-MINIMUM-STAKE-NOT-MET (err u110))
(define-constant ERR-CLUB-PAUSED (err u111))
(define-constant ERR-WITHDRAWAL-FAILED (err u112))

(define-constant MIN-STAKE u1000000) ;; 1 STX minimum stake
(define-constant VOTING-PERIOD u10080) ;; ~7 days in blocks
(define-constant EXECUTION-DELAY u144) ;; ~24 hours in blocks
(define-constant MAX-PROPOSAL-AMOUNT u100000000000) ;; 100,000 STX max per proposal

;; Data Variables
(define-data-var club-paused bool false)
(define-data-var total-members uint u0)
(define-data-var total-club-funds uint u0)
(define-data-var total-invested uint u0)
(define-data-var proposal-nonce uint u0)

;; Data Maps
(define-map members
  principal
  {
    stake: uint,
    joined-at: uint,
    votes-cast: uint,
    last-profit-claim: uint,
    active: bool
  }
)

(define-map proposals
  uint
  {
    proposer: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    amount: uint,
    target: (string-ascii 100),
    created-at: uint,
    voting-ends: uint,
    execution-ready: uint,
    votes-for: uint,
    votes-against: uint,
    total-voting-power: uint,
    executed: bool,
    approved: bool
  }
)

(define-map member-votes
  { proposal-id: uint, voter: principal }
  { vote: bool, power: uint }
)

(define-map investment-records
  uint
  {
    proposal-id: uint,
    amount: uint,
    timestamp: uint,
    returns: uint,
    active: bool
  }
)

;; Private Functions
(define-private (is-member (user principal))
  (match (map-get? members user)
    member (get active member)
    false
  )
)

(define-private (get-member-stake (user principal))
  (match (map-get? members user)
    member (get stake member)
    u0
  )
)

(define-private (calculate-voting-power (user principal))
  (let ((stake (get-member-stake user)))
    (if (>= stake MIN-STAKE)
      stake
      u0
    )
  )
)

(define-private (proposal-approved (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal
    (let (
      (votes-for (get votes-for proposal))
      (total-power (get total-voting-power proposal))
    )
    (and 
      (> total-power u0)
      (> (* votes-for u2) total-power) ;; More than 50% approval
    ))
    false
  )
)

(define-private (distribute-to-member (member principal) (amount uint))
  (let (
    (member-data (map-get? members member))
    (member-stake (match member-data data (get stake data) u0))
    (total-funds (var-get total-club-funds))
    (share (if (> total-funds u0)
             (/ (* amount member-stake) total-funds)
             u0))
  )
  (if (and (is-some member-data) (> share u0))
    (match (as-contract (stx-transfer? share tx-sender member))
      success true
      error false
    )
    true
  )
  )
)

;; Public Functions

;; Join the investment club
(define-public (join-club (initial-stake uint))
  (let (
    (sender tx-sender)
    (current-balance (stx-get-balance sender))
  )
  (asserts! (not (var-get club-paused)) ERR-CLUB-PAUSED)
  (asserts! (not (is-member sender)) ERR-ALREADY-MEMBER)
  (asserts! (>= initial-stake MIN-STAKE) ERR-MINIMUM-STAKE-NOT-MET)
  (asserts! (>= current-balance initial-stake) ERR-INSUFFICIENT-FUNDS)
  
  ;; Transfer stake to contract
  (try! (stx-transfer? initial-stake sender (as-contract tx-sender)))
  
  ;; Add member to map
  (map-set members sender {
    stake: initial-stake,
    joined-at: stacks-block-height,
    votes-cast: u0,
    last-profit-claim: stacks-block-height,
    active: true
  })
  
  ;; Update club totals
  (var-set total-members (+ (var-get total-members) u1))
  (var-set total-club-funds (+ (var-get total-club-funds) initial-stake))
  
  (ok true)
  )
)

;; Create investment proposal
(define-public (create-proposal 
  (title (string-ascii 100))
  (description (string-ascii 500))
  (amount uint)
  (target (string-ascii 100))
)
  (let (
    (sender tx-sender)
    (proposal-id (var-get proposal-nonce))
    (voting-ends (+ stacks-block-height VOTING-PERIOD))
    (execution-ready (+ voting-ends EXECUTION-DELAY))
  )
  (asserts! (not (var-get club-paused)) ERR-CLUB-PAUSED)
  (asserts! (is-member sender) ERR-NOT-MEMBER)
  (asserts! (> amount u0) ERR-INVALID-PROPOSAL)
  (asserts! (<= amount MAX-PROPOSAL-AMOUNT) ERR-INVALID-PROPOSAL)
  (asserts! (<= amount (var-get total-club-funds)) ERR-INSUFFICIENT-FUNDS)
  
  ;; Create proposal
  (map-set proposals proposal-id {
    proposer: sender,
    title: title,
    description: description,
    amount: amount,
    target: target,
    created-at: stacks-block-height,
    voting-ends: voting-ends,
    execution-ready: execution-ready,
    votes-for: u0,
    votes-against: u0,
    total-voting-power: u0,
    executed: false,
    approved: false
  })
  
  ;; Increment proposal nonce
  (var-set proposal-nonce (+ proposal-id u1))
  
  (ok proposal-id)
  )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote bool))
  (let (
    (sender tx-sender)
    (voting-power (calculate-voting-power sender))
    (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
  )
  (asserts! (not (var-get club-paused)) ERR-CLUB-PAUSED)
  (asserts! (is-member sender) ERR-NOT-MEMBER)
  (asserts! (> voting-power u0) ERR-MINIMUM-STAKE-NOT-MET)
  (asserts! (<= stacks-block-height (get voting-ends proposal)) ERR-VOTING-ENDED)
  (asserts! (is-none (map-get? member-votes { proposal-id: proposal-id, voter: sender })) ERR-ALREADY-VOTED)
  
  ;; Record vote
  (map-set member-votes { proposal-id: proposal-id, voter: sender } {
    vote: vote,
    power: voting-power
  })
  
  ;; Update proposal vote counts
  (let (
    (new-votes-for (if vote (+ (get votes-for proposal) voting-power) (get votes-for proposal)))
    (new-votes-against (if vote (get votes-against proposal) (+ (get votes-against proposal) voting-power)))
    (new-total-power (+ (get total-voting-power proposal) voting-power))
  )
  (map-set proposals proposal-id (merge proposal {
    votes-for: new-votes-for,
    votes-against: new-votes-against,
    total-voting-power: new-total-power
  }))
  )
  
  ;; Update member vote count
  (let ((member-data (unwrap! (map-get? members sender) ERR-NOT-MEMBER)))
    (map-set members sender (merge member-data {
      votes-cast: (+ (get votes-cast member-data) u1)
    }))
  )
  
  (ok true)
  )
)

;; Execute approved proposal
(define-public (execute-proposal (proposal-id uint))
  (let (
    (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
    (amount (get amount proposal))
  )
  (asserts! (not (var-get club-paused)) ERR-CLUB-PAUSED)
  (asserts! (> stacks-block-height (get voting-ends proposal)) ERR-VOTING-ENDED)
  (asserts! (>= stacks-block-height (get execution-ready proposal)) ERR-VOTING-ENDED)
  (asserts! (not (get executed proposal)) ERR-PROPOSAL-ALREADY-EXECUTED)
  (asserts! (proposal-approved proposal-id) ERR-PROPOSAL-NOT-APPROVED)
  (asserts! (>= (var-get total-club-funds) amount) ERR-INSUFFICIENT-FUNDS)
  
  ;; Mark proposal as executed and approved
  (map-set proposals proposal-id (merge proposal {
    executed: true,
    approved: true
  }))
  
  ;; Update club funds
  (var-set total-club-funds (- (var-get total-club-funds) amount))
  (var-set total-invested (+ (var-get total-invested) amount))
  
  ;; Record investment
  (map-set investment-records proposal-id {
    proposal-id: proposal-id,
    amount: amount,
    timestamp: stacks-block-height,
    returns: u0,
    active: true
  })
  
  (ok true)
  )
)

;; Distribute profits to all members
(define-public (distribute-profits (total-profit uint))
  (begin
  (asserts! (not (var-get club-paused)) ERR-CLUB-PAUSED)
  (asserts! (or (is-eq tx-sender CONTRACT-OWNER) (is-member tx-sender)) ERR-NOT-AUTHORIZED)
  (asserts! (> total-profit u0) ERR-INVALID-PROPOSAL)
  
  ;; Add profits to club funds
  (var-set total-club-funds (+ (var-get total-club-funds) total-profit))
  
  (ok true)
  )
)

;; Leave the club and withdraw funds
(define-public (leave-club)
  (let (
    (sender tx-sender)
    (member-data (unwrap! (map-get? members sender) ERR-NOT-MEMBER))
    (stake (get stake member-data))
    (total-funds (var-get total-club-funds))
    (total-members-count (var-get total-members))
    (withdrawal-amount (if (and (> total-funds u0) (> total-members-count u0))
                        (/ (* stake total-funds) 
                           (+ (var-get total-invested) total-funds))
                        stake))
  )
  (asserts! (not (var-get club-paused)) ERR-CLUB-PAUSED)
  (asserts! (get active member-data) ERR-NOT-MEMBER)
  (asserts! (> withdrawal-amount u0) ERR-INSUFFICIENT-FUNDS)
  
  ;; Transfer funds back to member
  (try! (as-contract (stx-transfer? withdrawal-amount tx-sender sender)))
  
  ;; Mark member as inactive
  (map-set members sender (merge member-data { active: false }))
  
  ;; Update club totals
  (var-set total-members (- (var-get total-members) u1))
  (var-set total-club-funds (- (var-get total-club-funds) withdrawal-amount))
  
  (ok withdrawal-amount)
  )
)

;; Emergency pause function (only contract owner)
(define-public (toggle-pause)
  (begin
  (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
  (var-set club-paused (not (var-get club-paused)))
  (ok (var-get club-paused))
  )
)

;; Read-only functions

;; Get member information
(define-read-only (get-member-info (member principal))
  (map-get? members member)
)

;; Get proposal information
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

;; Get club statistics
(define-read-only (get-club-stats)
  {
    total-members: (var-get total-members),
    total-club-funds: (var-get total-club-funds),
    total-invested: (var-get total-invested),
    club-paused: (var-get club-paused),
    proposal-count: (var-get proposal-nonce)
  }
)

;; Calculate member's portfolio share
(define-read-only (calculate-member-share (member principal))
  (let (
    (member-data (map-get? members member))
    (total-funds (var-get total-club-funds))
  )
  (match member-data
    member-info
    (if (and (get active member-info) (> total-funds u0))
      (some (/ (* (get stake member-info) u10000) total-funds)) ;; Return as basis points
      none)
    none
  )
  )
)

;; Get member's vote on proposal
(define-read-only (get-member-vote (proposal-id uint) (member principal))
  (map-get? member-votes { proposal-id: proposal-id, voter: member })
)

;; Get investment record
(define-read-only (get-investment-record (proposal-id uint))
  (map-get? investment-records proposal-id)
)

;; Check if proposal is ready for execution
(define-read-only (is-proposal-executable (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal
    (and 
      (> stacks-block-height (get voting-ends proposal))
      (>= stacks-block-height (get execution-ready proposal))
      (not (get executed proposal))
      (proposal-approved proposal-id)
    )
    false
  )
)

