;; title: GrantGov
;; version: 1.0.0
;; summary: Community-driven governance platform for decentralized fund management
;; description: A comprehensive governance system for grant applications with scoring,
;;              voting, and batched distribution mechanics

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-voting-closed (err u106))
(define-constant err-voting-open (err u107))
(define-constant err-already-voted (err u108))
(define-constant err-invalid-status (err u109))
(define-constant err-batch-not-ready (err u110))

;; Grant application statuses
(define-constant status-pending u0)
(define-constant status-voting u1)
(define-constant status-approved u2)
(define-constant status-rejected u3)
(define-constant status-distributed u4)

;; Voting parameters
(define-constant min-votes-required u3)
(define-constant approval-threshold u60) ;; 60% approval needed

;; data vars
;;
(define-data-var next-grant-id uint u0)
(define-data-var next-batch-id uint u0)
(define-data-var treasury-balance uint u0)
(define-data-var total-grants-funded uint u0)

;; data maps
;;

;; Grant application data
(define-map grants
  { grant-id: uint }
  {
    applicant: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    amount-requested: uint,
    status: uint,
    total-votes: uint,
    approval-votes: uint,
    rejection-votes: uint,
    score: uint,
    created-at: uint,
    voting-ends-at: uint
  }
)

;; Track voter participation per grant
(define-map grant-votes
  { grant-id: uint, voter: principal }
  { approved: bool, score-given: uint }
)

;; Governance members (voters)
(define-map governance-members
  { member: principal }
  {
    active: bool,
    votes-cast: uint,
    joined-at: uint
  }
)

;; Batch distribution tracking
(define-map distribution-batches
  { batch-id: uint }
  {
    grant-ids: (list 20 uint),
    total-amount: uint,
    distributed: bool,
    created-at: uint
  }
)

;; Treasury contributions tracking
(define-map contributions
  { contributor: principal }
  { total-contributed: uint }
)

;; public functions
;;

;; Treasury management
(define-public (contribute-to-treasury (amount uint))
  (let
    (
      (current-contribution (default-to { total-contributed: u0 }
        (map-get? contributions { contributor: tx-sender })))
    )
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set treasury-balance (+ (var-get treasury-balance) amount))
    (map-set contributions
      { contributor: tx-sender }
      { total-contributed: (+ (get total-contributed current-contribution) amount) }
    )
    (ok amount)
  )
)

;; Governance member management
(define-public (add-governance-member (member principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? governance-members { member: member })) err-already-exists)
    (map-set governance-members
      { member: member }
      {
        active: true,
        votes-cast: u0,
        joined-at: stacks-block-height
      }
    )
    (ok true)
  )
)

(define-public (remove-governance-member (member principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-some (map-get? governance-members { member: member })) err-not-found)
    (ok (map-set governance-members
      { member: member }
      {
        active: false,
        votes-cast: (default-to u0 (get votes-cast (map-get? governance-members { member: member }))),
        joined-at: (default-to u0 (get joined-at (map-get? governance-members { member: member })))
      }
    ))
  )
)

;; Grant application submission
(define-public (submit-grant-application
  (title (string-ascii 100))
  (description (string-ascii 500))
  (amount-requested uint))
  (let
    (
      (grant-id (var-get next-grant-id))
    )
    (asserts! (> amount-requested u0) err-invalid-amount)
    (map-set grants
      { grant-id: grant-id }
      {
        applicant: tx-sender,
        title: title,
        description: description,
        amount-requested: amount-requested,
        status: status-pending,
        total-votes: u0,
        approval-votes: u0,
        rejection-votes: u0,
        score: u0,
        created-at: stacks-block-height,
        voting-ends-at: u0
      }
    )
    (var-set next-grant-id (+ grant-id u1))
    (ok grant-id)
  )
)

;; Open voting for a grant application
(define-public (open-voting (grant-id uint) (voting-duration uint))
  (let
    (
      (grant (unwrap! (map-get? grants { grant-id: grant-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status grant) status-pending) err-invalid-status)
    (ok (map-set grants
      { grant-id: grant-id }
      (merge grant {
        status: status-voting,
        voting-ends-at: (+ stacks-block-height voting-duration)
      })
    ))
  )
)

;; Vote on a grant application with scoring
(define-public (vote-on-grant (grant-id uint) (approve bool) (score uint))
  (let
    (
      (grant (unwrap! (map-get? grants { grant-id: grant-id }) err-not-found))
      (member-data (unwrap! (map-get? governance-members { member: tx-sender }) err-unauthorized))
    )
    (asserts! (get active member-data) err-unauthorized)
    (asserts! (is-eq (get status grant) status-voting) err-voting-closed)
    (asserts! (< stacks-block-height (get voting-ends-at grant)) err-voting-closed)
    (asserts! (is-none (map-get? grant-votes { grant-id: grant-id, voter: tx-sender })) err-already-voted)
    (asserts! (<= score u100) err-invalid-amount)

    ;; Record the vote
    (map-set grant-votes
      { grant-id: grant-id, voter: tx-sender }
      { approved: approve, score-given: score }
    )

    ;; Update grant statistics
    (map-set grants
      { grant-id: grant-id }
      (merge grant {
        total-votes: (+ (get total-votes grant) u1),
        approval-votes: (if approve (+ (get approval-votes grant) u1) (get approval-votes grant)),
        rejection-votes: (if approve (get rejection-votes grant) (+ (get rejection-votes grant) u1)),
        score: (+ (get score grant) score)
      })
    )

    ;; Update member statistics
    (map-set governance-members
      { member: tx-sender }
      (merge member-data {
        votes-cast: (+ (get votes-cast member-data) u1)
      })
    )

    (ok true)
  )
)

;; Finalize voting and determine grant status
(define-public (finalize-grant-voting (grant-id uint))
  (let
    (
      (grant (unwrap! (map-get? grants { grant-id: grant-id }) err-not-found))
      (approval-percentage (if (> (get total-votes grant) u0)
        (/ (* (get approval-votes grant) u100) (get total-votes grant))
        u0))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status grant) status-voting) err-invalid-status)
    (asserts! (>= stacks-block-height (get voting-ends-at grant)) err-voting-open)
    (asserts! (>= (get total-votes grant) min-votes-required) err-invalid-status)

    (ok (map-set grants
      { grant-id: grant-id }
      (merge grant {
        status: (if (>= approval-percentage approval-threshold) status-approved status-rejected)
      })
    ))
  )
)

;; Create a distribution batch
(define-public (create-distribution-batch (grant-ids (list 20 uint)))
  (let
    (
      (batch-id (var-get next-batch-id))
      (total-amount (fold calculate-batch-total grant-ids u0))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (>= (var-get treasury-balance) total-amount) err-insufficient-funds)

    (map-set distribution-batches
      { batch-id: batch-id }
      {
        grant-ids: grant-ids,
        total-amount: total-amount,
        distributed: false,
        created-at: stacks-block-height
      }
    )
    (var-set next-batch-id (+ batch-id u1))
    (ok batch-id)
  )
)

;; Execute batch distribution
(define-public (execute-batch-distribution (batch-id uint))
  (let
    (
      (batch (unwrap! (map-get? distribution-batches { batch-id: batch-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (get distributed batch)) err-invalid-status)
    (asserts! (>= (var-get treasury-balance) (get total-amount batch)) err-insufficient-funds)

    ;; Distribute to all grants in batch
    (try! (fold distribute-grant-payment (get grant-ids batch) (ok true)))

    ;; Update batch status
    (map-set distribution-batches
      { batch-id: batch-id }
      (merge batch { distributed: true })
    )

    ;; Update treasury balance
    (var-set treasury-balance (- (var-get treasury-balance) (get total-amount batch)))
    (var-set total-grants-funded (+ (var-get total-grants-funded) (len (get grant-ids batch))))

    (ok true)
  )
)

;; Emergency withdrawal (owner only)
(define-public (emergency-withdraw (amount uint) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= amount (var-get treasury-balance)) err-insufficient-funds)
    (try! (as-contract (stx-transfer? amount tx-sender recipient)))
    (var-set treasury-balance (- (var-get treasury-balance) amount))
    (ok amount)
  )
)

;; read only functions
;;

(define-read-only (get-grant (grant-id uint))
  (ok (map-get? grants { grant-id: grant-id }))
)

(define-read-only (get-grant-vote (grant-id uint) (voter principal))
  (ok (map-get? grant-votes { grant-id: grant-id, voter: voter }))
)

(define-read-only (get-governance-member (member principal))
  (ok (map-get? governance-members { member: member }))
)

(define-read-only (is-governance-member (member principal))
  (match (map-get? governance-members { member: member })
    member-data (ok (get active member-data))
    (ok false)
  )
)

(define-read-only (get-distribution-batch (batch-id uint))
  (ok (map-get? distribution-batches { batch-id: batch-id }))
)

(define-read-only (get-treasury-balance)
  (ok (var-get treasury-balance))
)

(define-read-only (get-contribution (contributor principal))
  (ok (map-get? contributions { contributor: contributor }))
)

(define-read-only (get-next-grant-id)
  (ok (var-get next-grant-id))
)

(define-read-only (get-total-grants-funded)
  (ok (var-get total-grants-funded))
)

(define-read-only (calculate-grant-average-score (grant-id uint))
  (match (map-get? grants { grant-id: grant-id })
    grant (ok (if (> (get total-votes grant) u0)
      (/ (get score grant) (get total-votes grant))
      u0))
    err-not-found
  )
)

;; private functions
;;

;; Calculate total amount for batch distribution
(define-private (calculate-batch-total (grant-id uint) (current-total uint))
  (match (map-get? grants { grant-id: grant-id })
    grant (if (is-eq (get status grant) status-approved)
      (+ current-total (get amount-requested grant))
      current-total)
    current-total
  )
)

;; Distribute payment to individual grant
(define-private (distribute-grant-payment (grant-id uint) (previous-result (response bool uint)))
  (match previous-result
    success
      (match (map-get? grants { grant-id: grant-id })
        grant (if (is-eq (get status grant) status-approved)
          (begin
            (unwrap! (as-contract (stx-transfer?
              (get amount-requested grant)
              tx-sender
              (get applicant grant)))
              err-insufficient-funds)
            (map-set grants
              { grant-id: grant-id }
              (merge grant { status: status-distributed })
            )
            (ok true)
          )
          (ok true))
        (ok true))
    error previous-result
  )
)
