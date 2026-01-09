;; GrantAI - Decentralized AI Grants Smart Contract
;; A platform for funding ethical AI model research through community-driven grants

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-VOTED (err u102))
(define-constant ERR-VOTING-CLOSED (err u103))
(define-constant ERR-INSUFFICIENT-FUNDS (err u104))
(define-constant ERR-MILESTONE-NOT-FOUND (err u105))
(define-constant ERR-MILESTONE-ALREADY-COMPLETED (err u106))
(define-constant ERR-INVALID-PROPOSAL-STATUS (err u107))
(define-constant ERR-INVALID-AMOUNT (err u108))
(define-constant ERR-PROPOSAL-ALREADY-EXISTS (err u109))

;; Proposal status constants
(define-constant STATUS-PENDING u0)
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-APPROVED u2)
(define-constant STATUS-REJECTED u3)
(define-constant STATUS-FUNDED u4)
(define-constant STATUS-COMPLETED u5)

;; Vote types
(define-constant VOTE-APPROVE u1)
(define-constant VOTE-REJECT u0)

;; Minimum voting period in blocks
(define-constant MIN-VOTING-PERIOD u144) ;; ~24 hours

;; Data structures
(define-map proposals 
    uint 
    {
        researcher: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        funding-requested: uint,
        total-milestones: uint,
        milestones-completed: uint,
        status: uint,
        votes-for: uint,
        votes-against: uint,
        voting-ends-at: uint,
        created-at: uint,
        funded-amount: uint
    }
)

(define-map votes 
    {proposal-id: uint, voter: principal} 
    {vote: uint, voting-power: uint}
)

(define-map milestones 
    {proposal-id: uint, milestone-id: uint}
    {
        description: (string-ascii 200),
        payment-amount: uint,
        is-completed: bool,
        is-verified: bool,
        completed-at: (optional uint)
    }
)

(define-map user-stakes principal uint)
(define-map proposal-funders {proposal-id: uint, funder: principal} uint)

;; Data variables
(define-data-var next-proposal-id uint u1)
(define-data-var total-pool-funds uint u0)
(define-data-var platform-fee-percentage uint u5) ;; 5% platform fee

;; Helper functions
(define-private (is-proposal-active (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (and 
            (is-eq (get status proposal) STATUS-ACTIVE)
            (< stacks-block-height (get voting-ends-at proposal))
        )
        false
    )
)

(define-private (has-user-voted (proposal-id uint) (voter principal))
    (is-some (map-get? votes {proposal-id: proposal-id, voter: voter}))
)

(define-private (get-voting-power (user principal))
    (default-to u1 (map-get? user-stakes user))
)

(define-private (calculate-platform-fee (amount uint))
    (/ (* amount (var-get platform-fee-percentage)) u100)
)

;; Read-only functions
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes {proposal-id: proposal-id, voter: voter})
)

(define-read-only (get-milestone (proposal-id uint) (milestone-id uint))
    (map-get? milestones {proposal-id: proposal-id, milestone-id: milestone-id})
)

(define-read-only (get-user-stake (user principal))
    (default-to u0 (map-get? user-stakes user))
)

(define-read-only (get-total-pool-funds)
    (var-get total-pool-funds)
)

(define-read-only (get-next-proposal-id)
    (var-get next-proposal-id)
)

(define-read-only (get-platform-fee-percentage)
    (var-get platform-fee-percentage)
)

(define-read-only (is-voting-active (proposal-id uint))
    (is-proposal-active proposal-id)
)

;; Public functions

;; Submit a new grant proposal
(define-public (submit-proposal 
    (title (string-ascii 100))
    (description (string-ascii 500))
    (funding-requested uint)
    (total-milestones uint)
    (voting-duration uint)
)
    (let (
        (proposal-id (var-get next-proposal-id))
        (voting-ends-at (+ stacks-block-height (if (> voting-duration MIN-VOTING-PERIOD) voting-duration MIN-VOTING-PERIOD)))
    )
        (asserts! (> funding-requested u0) ERR-INVALID-AMOUNT)
        (asserts! (> total-milestones u0) ERR-INVALID-AMOUNT)
        
        ;; Create proposal
        (map-set proposals proposal-id {
            researcher: tx-sender,
            title: title,
            description: description,
            funding-requested: funding-requested,
            total-milestones: total-milestones,
            milestones-completed: u0,
            status: STATUS-ACTIVE,
            votes-for: u0,
            votes-against: u0,
            voting-ends-at: voting-ends-at,
            created-at: stacks-block-height,
            funded-amount: u0
        })
        
        ;; Increment proposal counter
        (var-set next-proposal-id (+ proposal-id u1))
        (ok proposal-id)
    )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote uint))
    (let (
        (voter tx-sender)
        (voting-power (get-voting-power voter))
        (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
    )
        (asserts! (is-proposal-active proposal-id) ERR-VOTING-CLOSED)
        (asserts! (not (has-user-voted proposal-id voter)) ERR-ALREADY-VOTED)
        (asserts! (or (is-eq vote VOTE-APPROVE) (is-eq vote VOTE-REJECT)) ERR-INVALID-AMOUNT)
        
        ;; Record vote
        (map-set votes 
            {proposal-id: proposal-id, voter: voter}
            {vote: vote, voting-power: voting-power}
        )
        
        ;; Update proposal vote counts
        (if (is-eq vote VOTE-APPROVE)
            (map-set proposals proposal-id
                (merge proposal {votes-for: (+ (get votes-for proposal) voting-power)})
            )
            (map-set proposals proposal-id
                (merge proposal {votes-against: (+ (get votes-against proposal) voting-power)})
            )
        )
        (ok true)
    )
)

;; Finalize voting and determine proposal outcome
(define-public (finalize-proposal (proposal-id uint))
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        (votes-for (get votes-for proposal))
        (votes-against (get votes-against proposal))
        (new-status (if (> votes-for votes-against) STATUS-APPROVED STATUS-REJECTED))
    )
        (asserts! (is-eq (get status proposal) STATUS-ACTIVE) ERR-INVALID-PROPOSAL-STATUS)
        (asserts! (>= stacks-block-height (get voting-ends-at proposal)) ERR-VOTING-CLOSED)
        
        ;; Update proposal status
        (map-set proposals proposal-id 
            (merge proposal {status: new-status})
        )
        (ok new-status)
    )
)

;; Contribute funds to the grant pool
(define-public (contribute-funds (amount uint))
    (begin
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (var-set total-pool-funds (+ (var-get total-pool-funds) amount))
        (ok true)
    )
)

;; Fund an approved proposal
(define-public (fund-proposal (proposal-id uint) (amount uint))
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        (total-funds (var-get total-pool-funds))
    )
        (asserts! (is-eq (get status proposal) STATUS-APPROVED) ERR-INVALID-PROPOSAL-STATUS)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (<= amount total-funds) ERR-INSUFFICIENT-FUNDS)
        
        ;; Record funding contribution
        (map-set proposal-funders 
            {proposal-id: proposal-id, funder: tx-sender}
            amount
        )
        
        ;; Update proposal status and funded amount
        (map-set proposals proposal-id
            (merge proposal {
                status: STATUS-FUNDED,
                funded-amount: (+ (get funded-amount proposal) amount)
            })
        )
        
        ;; Deduct from pool
        (var-set total-pool-funds (- total-funds amount))
        (ok true)
    )
)

;; Submit milestone completion
(define-public (submit-milestone 
    (proposal-id uint)
    (milestone-id uint)
    (description (string-ascii 200))
    (payment-amount uint)
)
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
    )
        (asserts! (is-eq tx-sender (get researcher proposal)) ERR-UNAUTHORIZED)
        (asserts! (is-eq (get status proposal) STATUS-FUNDED) ERR-INVALID-PROPOSAL-STATUS)
        (asserts! (> payment-amount u0) ERR-INVALID-AMOUNT)
        
        ;; Create milestone
        (map-set milestones 
            {proposal-id: proposal-id, milestone-id: milestone-id}
            {
                description: description,
                payment-amount: payment-amount,
                is-completed: true,
                is-verified: false,
                completed-at: (some stacks-block-height)
            }
        )
        (ok true)
    )
)

;; Verify and approve milestone payment
(define-public (verify-milestone (proposal-id uint) (milestone-id uint))
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        (milestone (unwrap! (map-get? milestones {proposal-id: proposal-id, milestone-id: milestone-id}) ERR-MILESTONE-NOT-FOUND))
        (payment-amount (get payment-amount milestone))
        (platform-fee (calculate-platform-fee payment-amount))
        (net-payment (- payment-amount platform-fee))
    )
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
        (asserts! (get is-completed milestone) ERR-MILESTONE-NOT-FOUND)
        (asserts! (not (get is-verified milestone)) ERR-MILESTONE-ALREADY-COMPLETED)
        
        ;; Mark milestone as verified
        (map-set milestones 
            {proposal-id: proposal-id, milestone-id: milestone-id}
            (merge milestone {is-verified: true})
        )
        
        ;; Transfer payment to researcher
        (try! (as-contract (stx-transfer? net-payment tx-sender (get researcher proposal))))
        
        ;; Update milestones completed
        (map-set proposals proposal-id
            (merge proposal {
                milestones-completed: (+ (get milestones-completed proposal) u1)
            })
        )
        
        ;; Check if all milestones completed
        (if (is-eq (+ (get milestones-completed proposal) u1) (get total-milestones proposal))
            (map-set proposals proposal-id
                (merge proposal {status: STATUS-COMPLETED})
            )
            true
        )
        (ok net-payment)
    )
)

;; Stake tokens to increase voting power
(define-public (stake-tokens (amount uint))
    (let (
        (current-stake (get-user-stake tx-sender))
    )
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (map-set user-stakes tx-sender (+ current-stake amount))
        (ok true)
    )
)

;; Unstake tokens
(define-public (unstake-tokens (amount uint))
    (let (
        (current-stake (get-user-stake tx-sender))
    )
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (<= amount current-stake) ERR-INSUFFICIENT-FUNDS)
        (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
        (map-set user-stakes tx-sender (- current-stake amount))
        (ok true)
    )
)

;; Emergency withdraw (contract owner only)
(define-public (emergency-withdraw (amount uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (<= amount (var-get total-pool-funds)) ERR-INSUFFICIENT-FUNDS)
        (try! (as-contract (stx-transfer? amount tx-sender CONTRACT-OWNER)))
        (var-set total-pool-funds (- (var-get total-pool-funds) amount))
        (ok true)
    )
)

;; title: grant-ai
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

