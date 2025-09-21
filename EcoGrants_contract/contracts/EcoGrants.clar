
;; title: EcoGrants
;; version: 1.0.0
;; summary: A transparent funding system for environmental initiatives and sustainability research projects
;; description: This contract enables the submission, approval, funding, and tracking of environmental grants with full transparency

;; traits
;;

;; token definitions
;;

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u1000))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u1001))
(define-constant ERR_INVALID_AMOUNT (err u1002))
(define-constant ERR_PROPOSAL_ALREADY_FUNDED (err u1003))
(define-constant ERR_PROPOSAL_NOT_APPROVED (err u1004))
(define-constant ERR_INSUFFICIENT_FUNDS (err u1005))
(define-constant ERR_MILESTONE_NOT_FOUND (err u1006))
(define-constant ERR_INVALID_STATUS (err u1007))
(define-constant ERR_PROPOSAL_EXPIRED (err u1008))

;; Proposal status constants
(define-constant STATUS_PENDING u0)
(define-constant STATUS_APPROVED u1)
(define-constant STATUS_REJECTED u2)
(define-constant STATUS_FUNDED u3)
(define-constant STATUS_COMPLETED u4)
(define-constant STATUS_CANCELLED u5)

;; data vars
(define-data-var proposal-counter uint u0)
(define-data-var milestone-counter uint u0)
(define-data-var total-funds-allocated uint u0)
(define-data-var contract-balance uint u0)

;; data maps
;; Store grant proposals
(define-map proposals
  uint
  {
    applicant: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    category: (string-ascii 50),
    amount-requested: uint,
    duration-blocks: uint,
    submission-block: uint,
    status: uint,
    approved-by: (optional principal),
    amount-funded: uint,
    completion-percentage: uint
  }
)

;; Store milestones for each proposal
(define-map milestones
  uint
  {
    proposal-id: uint,
    title: (string-ascii 100),
    description: (string-ascii 300),
    target-block: uint,
    completion-block: (optional uint),
    is-completed: bool,
    funds-released: uint
  }
)

;; Track proposal milestones
(define-map proposal-milestones uint (list 10 uint))

;; Store approved reviewers/admins
(define-map authorized-reviewers principal bool)

;; Track funding contributions
(define-map funding-contributions
  {contributor: principal, proposal-id: uint}
  uint
)

;; Track total contributions per user
(define-map total-contributions principal uint)

;; public functions

;; Initialize contract with authorized reviewers
(define-public (add-reviewer (reviewer principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (ok (map-set authorized-reviewers reviewer true))
  )
)

;; Remove reviewer authorization
(define-public (remove-reviewer (reviewer principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (ok (map-delete authorized-reviewers reviewer))
  )
)

;; Submit a new grant proposal
(define-public (submit-proposal
  (title (string-ascii 100))
  (description (string-ascii 500))
  (category (string-ascii 50))
  (amount-requested uint)
  (duration-blocks uint)
)
  (let
    (
      (proposal-id (+ (var-get proposal-counter) u1))
    )
    (asserts! (> amount-requested u0) ERR_INVALID_AMOUNT)
    (asserts! (> duration-blocks u0) ERR_INVALID_AMOUNT)

    ;; Create the proposal
    (map-set proposals proposal-id
      {
        applicant: tx-sender,
        title: title,
        description: description,
        category: category,
        amount-requested: amount-requested,
        duration-blocks: duration-blocks,
        submission-block: block-height,
        status: STATUS_PENDING,
        approved-by: none,
        amount-funded: u0,
        completion-percentage: u0
      }
    )

    ;; Update counter
    (var-set proposal-counter proposal-id)

    (ok proposal-id)
  )
)

;; Approve or reject a proposal (only authorized reviewers)
(define-public (review-proposal (proposal-id uint) (approve bool))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
    )
    (asserts! (default-to false (map-get? authorized-reviewers tx-sender)) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status proposal) STATUS_PENDING) ERR_INVALID_STATUS)

    (map-set proposals proposal-id
      (merge proposal
        {
          status: (if approve STATUS_APPROVED STATUS_REJECTED),
          approved-by: (if approve (some tx-sender) none)
        }
      )
    )

    (ok approve)
  )
)

;; Fund an approved proposal
(define-public (fund-proposal (proposal-id uint) (amount uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
      (current-contribution (default-to u0 (map-get? funding-contributions {contributor: tx-sender, proposal-id: proposal-id})))
      (user-total-contributions (default-to u0 (map-get? total-contributions tx-sender)))
    )
    (asserts! (is-eq (get status proposal) STATUS_APPROVED) ERR_PROPOSAL_NOT_APPROVED)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (<= (+ (get amount-funded proposal) amount) (get amount-requested proposal)) ERR_INVALID_AMOUNT)

    ;; Update funding records
    (map-set funding-contributions
      {contributor: tx-sender, proposal-id: proposal-id}
      (+ current-contribution amount)
    )

    (map-set total-contributions tx-sender (+ user-total-contributions amount))

    ;; Update proposal funding
    (let ((new-amount-funded (+ (get amount-funded proposal) amount)))
      (map-set proposals proposal-id
        (merge proposal
          {
            amount-funded: new-amount-funded,
            status: (if (is-eq new-amount-funded (get amount-requested proposal)) STATUS_FUNDED (get status proposal))
          }
        )
      )
    )

    ;; Update contract totals
    (var-set total-funds-allocated (+ (var-get total-funds-allocated) amount))
    (var-set contract-balance (+ (var-get contract-balance) amount))

    (ok amount)
  )
)

;; Add milestone to a funded proposal
(define-public (add-milestone
  (proposal-id uint)
  (title (string-ascii 100))
  (description (string-ascii 300))
  (target-block uint)
  (funds-to-release uint)
)
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
      (milestone-id (+ (var-get milestone-counter) u1))
      (current-milestones (default-to (list) (map-get? proposal-milestones proposal-id)))
    )
    (asserts! (is-eq tx-sender (get applicant proposal)) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status proposal) STATUS_FUNDED) ERR_INVALID_STATUS)
    (asserts! (> target-block block-height) ERR_INVALID_AMOUNT)

    ;; Create milestone
    (map-set milestones milestone-id
      {
        proposal-id: proposal-id,
        title: title,
        description: description,
        target-block: target-block,
        completion-block: none,
        is-completed: false,
        funds-released: funds-to-release
      }
    )

    ;; Add milestone to proposal's milestone list
    (map-set proposal-milestones proposal-id
      (unwrap! (as-max-len? (append current-milestones milestone-id) u10) ERR_INVALID_AMOUNT))

    (var-set milestone-counter milestone-id)

    (ok milestone-id)
  )
)

;; Mark milestone as completed (only proposal applicant)
(define-public (complete-milestone (milestone-id uint))
  (let
    (
      (milestone (unwrap! (map-get? milestones milestone-id) ERR_MILESTONE_NOT_FOUND))
      (proposal (unwrap! (map-get? proposals (get proposal-id milestone)) ERR_PROPOSAL_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get applicant proposal)) ERR_UNAUTHORIZED)
    (asserts! (not (get is-completed milestone)) ERR_INVALID_STATUS)

    ;; Mark milestone as completed
    (map-set milestones milestone-id
      (merge milestone
        {
          completion-block: (some block-height),
          is-completed: true
        }
      )
    )

    ;; Update contract balance (simulate fund release)
    (var-set contract-balance (- (var-get contract-balance) (get funds-released milestone)))

    (ok true)
  )
)

;; Update proposal completion percentage
(define-public (update-completion-percentage (proposal-id uint) (percentage uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get applicant proposal)) ERR_UNAUTHORIZED)
    (asserts! (<= percentage u100) ERR_INVALID_AMOUNT)

    (map-set proposals proposal-id
      (merge proposal
        {
          completion-percentage: percentage,
          status: (if (is-eq percentage u100) STATUS_COMPLETED (get status proposal))
        }
      )
    )

    (ok percentage)
  )
)

;; read only functions

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

;; Get milestone details
(define-read-only (get-milestone (milestone-id uint))
  (map-get? milestones milestone-id)
)

;; Get proposal milestones
(define-read-only (get-proposal-milestones (proposal-id uint))
  (map-get? proposal-milestones proposal-id)
)

;; Check if user is authorized reviewer
(define-read-only (is-authorized-reviewer (user principal))
  (default-to false (map-get? authorized-reviewers user))
)

;; Get funding contribution by user for specific proposal
(define-read-only (get-funding-contribution (contributor principal) (proposal-id uint))
  (default-to u0 (map-get? funding-contributions {contributor: contributor, proposal-id: proposal-id}))
)

;; Get total contributions by user
(define-read-only (get-total-contributions (contributor principal))
  (default-to u0 (map-get? total-contributions contributor))
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  {
    total-proposals: (var-get proposal-counter),
    total-milestones: (var-get milestone-counter),
    total-funds-allocated: (var-get total-funds-allocated),
    contract-balance: (var-get contract-balance)
  }
)

;; Get current proposal counter
(define-read-only (get-proposal-count)
  (var-get proposal-counter)
)

;; Check if proposal is expired
(define-read-only (is-proposal-expired (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (> block-height (+ (get submission-block proposal) (get duration-blocks proposal)))
    false
  )
)

;; private functions

;; Calculate total funded amount for a proposal
(define-private (calculate-proposal-funding (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (get amount-funded proposal)
    u0
  )
)

;; Check if proposal is fully funded
(define-private (is-proposal-fully-funded (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (is-eq (get amount-funded proposal) (get amount-requested proposal))
    false
  )
)
