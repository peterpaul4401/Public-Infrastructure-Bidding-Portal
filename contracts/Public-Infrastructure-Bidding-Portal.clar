(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-bidding-closed (err u104))
(define-constant err-bidding-open (err u105))
(define-constant err-already-bid (err u106))
(define-constant err-insufficient-funds (err u107))
(define-constant weight-price u40)
(define-constant weight-reputation u35)
(define-constant weight-proposal u25)
(define-constant max-score u100)

(define-constant err-slash-not-eligible (err u111))
(define-constant err-already-slashed (err u112))
(define-constant err-no-slash-config (err u113))

(define-constant err-not-approver (err u114))
(define-constant err-already-approved (err u115))
(define-constant err-threshold-not-met (err u116))
(define-constant err-action-not-found (err u117))

(define-data-var approval-threshold uint u2)
(define-data-var action-counter uint u0)

(define-data-var project-counter uint u0)
(define-data-var bid-counter uint u0)

(define-map projects
  { project-id: uint }
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    budget: uint,
    deadline: uint,
    creator: principal,
    status: (string-ascii 20),
    winning-bid: (optional uint),
    created-at: uint
  }
)

(define-map bids
  { bid-id: uint }
  {
    project-id: uint,
    bidder: principal,
    amount: uint,
    proposal: (string-ascii 300),
    submitted-at: uint,
    status: (string-ascii 20)
  }
)

(define-map project-bids
  { project-id: uint, bidder: principal }
  { bid-id: uint }
)

(define-map user-deposits
  { user: principal }
  { amount: uint }
)

(define-public (create-project (title (string-ascii 100)) (description (string-ascii 500)) (budget uint) (deadline uint))
  (let
    (
      (project-id (+ (var-get project-counter) u1))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> budget u0) err-invalid-amount)
    (asserts! (> deadline stacks-block-height) err-invalid-amount)
    
    (map-set projects
      { project-id: project-id }
      {
        title: title,
        description: description,
        budget: budget,
        deadline: deadline,
        creator: tx-sender,
        status: "open",
        winning-bid: none,
        created-at: stacks-block-height
      }
    )
    
    (var-set project-counter project-id)
    (ok project-id)
  )
)

(define-public (deposit-funds (amount uint))
  (let
    (
      (current-deposit (default-to u0 (get amount (map-get? user-deposits { user: tx-sender }))))
    )
    (asserts! (> amount u0) err-invalid-amount)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (map-set user-deposits
      { user: tx-sender }
      { amount: (+ current-deposit amount) }
    )
    
    (ok true)
  )
)

(define-public (submit-bid (project-id uint) (amount uint) (proposal (string-ascii 300)))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
      (bid-id (+ (var-get bid-counter) u1))
      (user-deposit (default-to u0 (get amount (map-get? user-deposits { user: tx-sender }))))
      (required-deposit (/ amount u10))
    )
    (asserts! (is-eq (get status project) "open") err-bidding-closed)
    (asserts! (< stacks-block-height (get deadline project)) err-bidding-closed)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (is-none (map-get? project-bids { project-id: project-id, bidder: tx-sender })) err-already-bid)
    (asserts! (>= user-deposit required-deposit) err-insufficient-funds)
    
    (map-set bids
      { bid-id: bid-id }
      {
        project-id: project-id,
        bidder: tx-sender,
        amount: amount,
        proposal: proposal,
        submitted-at: stacks-block-height,
        status: "pending"
      }
    )
    
    (map-set project-bids
      { project-id: project-id, bidder: tx-sender }
      { bid-id: bid-id }
    )
    
    (map-set user-deposits
      { user: tx-sender }
      { amount: (- user-deposit required-deposit) }
    )
    
    (var-set bid-counter bid-id)
    (ok bid-id)
  )
)

(define-public (select-winning-bid (project-id uint) (bid-id uint))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
      (bid (unwrap! (map-get? bids { bid-id: bid-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status project) "open") err-bidding-closed)
    (asserts! (is-eq (get project-id bid) project-id) err-not-found)
    
    (map-set projects
      { project-id: project-id }
      (merge project {
        status: "awarded",
        winning-bid: (some bid-id)
      })
    )
    
    (map-set bids
      { bid-id: bid-id }
      (merge bid { status: "won" })
    )
    
    (ok true)
  )
)

(define-public (close-project (project-id uint))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status project) "open") err-bidding-closed)
    
    (map-set projects
      { project-id: project-id }
      (merge project { status: "closed" })
    )
    
    (ok true)
  )
)

(define-public (withdraw-funds (amount uint))
  (let
    (
      (user-deposit (default-to u0 (get amount (map-get? user-deposits { user: tx-sender }))))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= user-deposit amount) err-insufficient-funds)
    
    (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
    
    (map-set user-deposits
      { user: tx-sender }
      { amount: (- user-deposit amount) }
    )
    
    (ok true)
  )
)

(define-read-only (get-project (project-id uint))
  (map-get? projects { project-id: project-id })
)

(define-read-only (get-bid (bid-id uint))
  (map-get? bids { bid-id: bid-id })
)

(define-read-only (get-user-bid (project-id uint) (bidder principal))
  (match (map-get? project-bids { project-id: project-id, bidder: bidder })
    entry (map-get? bids { bid-id: (get bid-id entry) })
    none
  )
)

(define-read-only (get-user-deposit (user principal))
  (default-to u0 (get amount (map-get? user-deposits { user: user })))
)

(define-read-only (get-project-count)
  (var-get project-counter)
)

(define-read-only (get-bid-count)
  (var-get bid-counter)
)

(define-read-only (get-contract-balance)
  (stx-get-balance (as-contract tx-sender))
)

(define-map bidder-reputation
  { bidder: principal }
  { 
    total-projects: uint,
    successful-projects: uint,
    reputation-score: uint
  }
)

(define-map bid-evaluations
  { bid-id: uint }
  {
    price-score: uint,
    reputation-score: uint,
    proposal-score: uint,
    composite-score: uint,
    rank: uint
  }
)


(define-private (calculate-price-score (bid-amount uint) (project-budget uint))
  (let
    (
      (price-ratio (/ (* bid-amount u100) project-budget))
    )
    (if (<= price-ratio u70)
      max-score
      (if (<= price-ratio u85)
        u75
        (if (<= price-ratio u100)
          u50
          u25
        )
      )
    )
  )
)

(define-private (get-reputation-score (bidder principal))
  (let
    (
      (reputation (map-get? bidder-reputation { bidder: bidder }))
    )
    (match reputation
      rep-data (get reputation-score rep-data)
      u50
    )
  )
)

(define-private (calculate-proposal-score (proposal (string-ascii 300)))
  (let
    (
      (proposal-length (len proposal))
    )
    (if (>= proposal-length u200)
      u90
      (if (>= proposal-length u100)
        u70
        (if (>= proposal-length u50)
          u50
          u30
        )
      )
    )
  )
)

(define-public (evaluate-bid (bid-id uint))
  (let
    (
      (bid (unwrap! (map-get? bids { bid-id: bid-id }) err-not-found))
      (project (unwrap! (map-get? projects { project-id: (get project-id bid) }) err-not-found))
      (price-score (calculate-price-score (get amount bid) (get budget project)))
      (reputation-score (get-reputation-score (get bidder bid)))
      (proposal-score (calculate-proposal-score (get proposal bid)))
      (composite-score (/ (+ (* price-score weight-price) 
                            (* reputation-score weight-reputation) 
                            (* proposal-score weight-proposal)) u100))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set bid-evaluations
      { bid-id: bid-id }
      {
        price-score: price-score,
        reputation-score: reputation-score,
        proposal-score: proposal-score,
        composite-score: composite-score,
        rank: u0
      }
    )
    
    (ok composite-score)
  )
)

(define-public (update-bidder-reputation (bidder principal) (project-successful bool))
  (let
    (
      (current-rep (default-to { total-projects: u0, successful-projects: u0, reputation-score: u50 }
                               (map-get? bidder-reputation { bidder: bidder })))
      (new-total (+ (get total-projects current-rep) u1))
      (new-successful (if project-successful 
                        (+ (get successful-projects current-rep) u1)
                        (get successful-projects current-rep)))
      (new-score (if (> new-total u0) (/ (* new-successful u100) new-total) u50))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set bidder-reputation
      { bidder: bidder }
      {
        total-projects: new-total,
        successful-projects: new-successful,
        reputation-score: new-score
      }
    )
    
    (ok new-score)
  )
)

(define-read-only (get-bid-evaluation (bid-id uint))
  (map-get? bid-evaluations { bid-id: bid-id })
)

(define-read-only (get-bidder-reputation-info (bidder principal))
  (map-get? bidder-reputation { bidder: bidder })
)

(define-data-var activity-counter uint u0)

(define-map project-activities
  { activity-id: uint }
  {
    project-id: uint,
    activity-type: (string-ascii 20),
    actor: principal,
    timestamp: uint,
    details: (string-ascii 100)
  }
)

(define-map project-activity-count
  { project-id: uint }
  { count: uint }
)

(define-private (log-activity (project-id uint) (activity-type (string-ascii 20)) (details (string-ascii 100)))
  (let
    (
      (activity-id (+ (var-get activity-counter) u1))
      (current-count (default-to u0 (get count (map-get? project-activity-count { project-id: project-id }))))
    )
    (map-set project-activities
      { activity-id: activity-id }
      {
        project-id: project-id,
        activity-type: activity-type,
        actor: tx-sender,
        timestamp: stacks-block-height,
        details: details
      }
    )
    
    (map-set project-activity-count
      { project-id: project-id }
      { count: (+ current-count u1) }
    )
    
    (var-set activity-counter activity-id)
    activity-id
  )
)

(define-read-only (get-project-activity (activity-id uint))
  (map-get? project-activities { activity-id: activity-id })
)

(define-read-only (get-project-activity-count (project-id uint))
  (default-to u0 (get count (map-get? project-activity-count { project-id: project-id })))
)

(define-read-only (get-recent-activities (project-id uint) (limit uint))
  (let
    (
      (total-activities (get-project-activity-count project-id))
      (start-id (if (> total-activities limit) (- total-activities limit) u1))
    )
    {
      total: total-activities,
      start: start-id,
      limit: limit
    }
  )
)

(define-constant err-milestone-not-found (err u108))
(define-constant err-milestone-completed (err u109))
(define-constant err-invalid-milestone (err u110))

(define-data-var milestone-counter uint u0)

(define-map project-milestones
  { project-id: uint, milestone-id: uint }
  {
    description: (string-ascii 200),
    payment-percent: uint,
    status: (string-ascii 20),
    completed-at: (optional uint),
    approved-by: (optional principal)
  }
)

(define-map project-milestone-count
  { project-id: uint }
  { total: uint, completed: uint }
)

(define-map project-escrow
  { project-id: uint }
  { total-amount: uint, released-amount: uint }
)

(define-public (setup-project-milestones (project-id uint) (description-1 (string-ascii 200)) (percent-1 uint) (description-2 (optional (string-ascii 200))) (percent-2 (optional uint)))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
      (winning-bid-id (unwrap! (get winning-bid project) err-not-found))
      (winning-bid (unwrap! (map-get? bids { bid-id: winning-bid-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status project) "awarded") err-invalid-milestone)
    
    (map-set project-escrow
      { project-id: project-id }
      { total-amount: (get amount winning-bid), released-amount: u0 }
    )
    
    (map-set project-milestones
      { project-id: project-id, milestone-id: u1 }
      {
        description: description-1,
        payment-percent: percent-1,
        status: "pending",
        completed-at: none,
        approved-by: none
      }
    )
    
    (match description-2
      desc-2 (match percent-2
               perc-2 (map-set project-milestones
                        { project-id: project-id, milestone-id: u2 }
                        {
                          description: desc-2,
                          payment-percent: perc-2,
                          status: "pending",
                          completed-at: none,
                          approved-by: none
                        })
               false)
      false)
    
    (ok true)
  )
)



(define-public (complete-milestone (project-id uint) (milestone-id uint))
  (let
    (
      (milestone (unwrap! (map-get? project-milestones { project-id: project-id, milestone-id: milestone-id }) err-milestone-not-found))
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
      (winning-bid-id (unwrap! (get winning-bid project) err-not-found))
      (winning-bid (unwrap! (map-get? bids { bid-id: winning-bid-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get bidder winning-bid)) err-unauthorized)
    (asserts! (is-eq (get status milestone) "pending") err-milestone-completed)
    
    (map-set project-milestones
      { project-id: project-id, milestone-id: milestone-id }
      (merge milestone { status: "completed", completed-at: (some stacks-block-height) })
    )
    
    (ok true)
  )
)

(define-public (approve-milestone (project-id uint) (milestone-id uint))
  (let
    (
      (milestone (unwrap! (map-get? project-milestones { project-id: project-id, milestone-id: milestone-id }) err-milestone-not-found))
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
      (escrow (unwrap! (map-get? project-escrow { project-id: project-id }) err-not-found))
      (payment-amount (/ (* (get total-amount escrow) (get payment-percent milestone)) u100))
      (winning-bid-id (unwrap! (get winning-bid project) err-not-found))
      (winning-bid (unwrap! (map-get? bids { bid-id: winning-bid-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status milestone) "completed") err-invalid-milestone)
    
    (try! (as-contract (stx-transfer? payment-amount tx-sender (get bidder winning-bid))))
    
    (map-set project-milestones
      { project-id: project-id, milestone-id: milestone-id }
      (merge milestone { status: "approved", approved-by: (some tx-sender) })
    )
    
    (map-set project-escrow
      { project-id: project-id }
      { total-amount: (get total-amount escrow), released-amount: (+ (get released-amount escrow) payment-amount) }
    )
    
    (ok payment-amount)
  )
)

(define-read-only (get-project-milestone (project-id uint) (milestone-id uint))
  (map-get? project-milestones { project-id: project-id, milestone-id: milestone-id })
)

(define-read-only (get-project-escrow-status (project-id uint))
  (map-get? project-escrow { project-id: project-id })
)


(define-map bid-slash-config
  { project-id: uint }
  {
    grace-blocks: uint,
    penalty-percent: uint,
    slash-enabled: bool
  }
)

(define-map slashed-deposits
  { project-id: uint }
  {
    slashed-bidder: principal,
    slashed-amount: uint,
    slashed-at: uint,
    reason: (string-ascii 50)
  }
)

(define-public (enable-bid-slashing (project-id uint) (grace-blocks uint) (penalty-percent uint))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status project) "awarded") err-invalid-milestone)
    (asserts! (<= penalty-percent u100) err-invalid-amount)
    
    (map-set bid-slash-config
      { project-id: project-id }
      {
        grace-blocks: grace-blocks,
        penalty-percent: penalty-percent,
        slash-enabled: true
      }
    )
    (ok true)
  )
)

(define-public (slash-and-reopen (project-id uint))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
      (slash-config (unwrap! (map-get? bid-slash-config { project-id: project-id }) err-no-slash-config))
      (winning-bid-id (unwrap! (get winning-bid project) err-not-found))
      (winning-bid (unwrap! (map-get? bids { bid-id: winning-bid-id }) err-not-found))
      (first-milestone (map-get? project-milestones { project-id: project-id, milestone-id: u1 }))
      (escrow (unwrap! (map-get? project-escrow { project-id: project-id }) err-not-found))
      (slash-amount (/ (* (get total-amount escrow) (get penalty-percent slash-config)) u100))
      (blocks-since-award (- stacks-block-height (unwrap! (get submitted-at (some winning-bid)) err-not-found)))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (get slash-enabled slash-config) err-slash-not-eligible)
    (asserts! (is-none (map-get? slashed-deposits { project-id: project-id })) err-already-slashed)
    (asserts! (> blocks-since-award (get grace-blocks slash-config)) err-slash-not-eligible)
    (asserts! (match first-milestone
                m (not (is-eq (get status m) "approved"))
                true)
              err-slash-not-eligible)
    
    (try! (as-contract (stx-transfer? slash-amount tx-sender contract-owner)))
    
    (map-set slashed-deposits
      { project-id: project-id }
      {
        slashed-bidder: (get bidder winning-bid),
        slashed-amount: slash-amount,
        slashed-at: stacks-block-height,
        reason: "failed-to-commence"
      }
    )
    
    (map-set projects
      { project-id: project-id }
      (merge project { status: "open", winning-bid: none })
    )
    
    (ok slash-amount)
  )
)

(define-read-only (get-slash-config (project-id uint))
  (map-get? bid-slash-config { project-id: project-id })
)

(define-read-only (get-slashed-deposit-info (project-id uint))
  (map-get? slashed-deposits { project-id: project-id })
)

(define-map authorized-approvers
  { approver: principal }
  { is-active: bool, added-at: uint }
)

(define-map pending-actions
  { action-id: uint }
  {
    action-type: (string-ascii 30),
    target-id: uint,
    proposer: principal,
    approval-count: uint,
    executed: bool,
    created-at: uint,
    aux-data: uint
  }
)

(define-map action-approvals
  { action-id: uint, approver: principal }
  { approved-at: uint }
)

(define-public (add-approver (new-approver principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set authorized-approvers
      { approver: new-approver }
      { is-active: true, added-at: stacks-block-height }
    )
    (ok true)
  )
)

(define-public (set-approval-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set approval-threshold new-threshold)
    (ok new-threshold)
  )
)

(define-public (propose-action (action-type (string-ascii 30)) (target-id uint) (aux-data uint))
  (let
    (
      (action-id (+ (var-get action-counter) u1))
      (approver-info (map-get? authorized-approvers { approver: tx-sender }))
    )
    (asserts! (is-some approver-info) err-not-approver)
    (asserts! (get is-active (unwrap! approver-info err-not-approver)) err-not-approver)
    
    (map-set pending-actions
      { action-id: action-id }
      {
        action-type: action-type,
        target-id: target-id,
        proposer: tx-sender,
        approval-count: u1,
        executed: false,
        created-at: stacks-block-height,
        aux-data: aux-data
      }
    )
    
    (map-set action-approvals
      { action-id: action-id, approver: tx-sender }
      { approved-at: stacks-block-height }
    )
    
    (var-set action-counter action-id)
    (ok action-id)
  )
)

(define-public (approve-action (action-id uint))
  (let
    (
      (action (unwrap! (map-get? pending-actions { action-id: action-id }) err-action-not-found))
      (approver-info (map-get? authorized-approvers { approver: tx-sender }))
      (existing-approval (map-get? action-approvals { action-id: action-id, approver: tx-sender }))
    )
    (asserts! (is-some approver-info) err-not-approver)
    (asserts! (get is-active (unwrap! approver-info err-not-approver)) err-not-approver)
    (asserts! (not (get executed action)) err-invalid-milestone)
    (asserts! (is-none existing-approval) err-already-approved)
    
    (map-set action-approvals
      { action-id: action-id, approver: tx-sender }
      { approved-at: stacks-block-height }
    )
    
    (map-set pending-actions
      { action-id: action-id }
      (merge action { approval-count: (+ (get approval-count action) u1) })
    )
    
    (ok (+ (get approval-count action) u1))
  )
)

(define-public (execute-multisig-bid-selection (action-id uint))
  (let
    (
      (action (unwrap! (map-get? pending-actions { action-id: action-id }) err-action-not-found))
      (threshold (var-get approval-threshold))
    )
    (asserts! (>= (get approval-count action) threshold) err-threshold-not-met)
    (asserts! (not (get executed action)) err-invalid-milestone)
    (asserts! (is-eq (get action-type action) "select-bid") err-invalid-milestone)
    
    (try! (select-winning-bid (get target-id action) (get aux-data action)))
    
    (map-set pending-actions
      { action-id: action-id }
      (merge action { executed: true })
    )
    
    (ok true)
  )
)

(define-read-only (get-approver-status (approver principal))
  (map-get? authorized-approvers { approver: approver })
)

(define-read-only (get-pending-action (action-id uint))
  (map-get? pending-actions { action-id: action-id })
)

(define-read-only (has-approved (action-id uint) (approver principal))
  (is-some (map-get? action-approvals { action-id: action-id, approver: approver }))
)

(define-read-only (get-current-threshold)
  (var-get approval-threshold)
)