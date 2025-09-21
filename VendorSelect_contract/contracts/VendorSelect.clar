
;; title: VendorSelect
;; version: 1.0.0
;; summary: Procurement democracy platform for supplier evaluation and contract award decisions
;; description: A decentralized platform that enables democratic evaluation and selection of vendors
;;              through transparent voting mechanisms and supplier management.

;; traits
;;

;; token definitions
;;

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_ALREADY_EXISTS (err u102))
(define-constant ERR_INVALID_PROPOSAL (err u103))
(define-constant ERR_VOTING_CLOSED (err u104))
(define-constant ERR_ALREADY_VOTED (err u105))
(define-constant ERR_INSUFFICIENT_STAKE (err u106))

;; Voting phases
(define-constant PHASE_REGISTRATION u0)
(define-constant PHASE_VOTING u1)
(define-constant PHASE_CLOSED u2)

;; Minimum stake required to create proposals (in microSTX)
(define-constant MIN_PROPOSAL_STAKE u1000000) ;; 1 STX

;; data vars
(define-data-var next-proposal-id uint u1)
(define-data-var next-vendor-id uint u1)

;; data maps

;; Vendor registry
(define-map vendors
  { vendor-id: uint }
  {
    name: (string-ascii 100),
    contact: (string-ascii 100),
    description: (string-ascii 500),
    reputation-score: uint,
    total-contracts: uint,
    owner: principal,
    active: bool
  }
)

;; Procurement proposals
(define-map proposals
  { proposal-id: uint }
  {
    title: (string-ascii 100),
    description: (string-ascii 1000),
    budget: uint,
    deadline: uint,
    creator: principal,
    phase: uint,
    total-votes: uint,
    created-at: uint,
    stake-amount: uint
  }
)

;; Vendor applications for proposals
(define-map vendor-applications
  { proposal-id: uint, vendor-id: uint }
  {
    proposal-details: (string-ascii 1000),
    quoted-price: uint,
    delivery-timeline: uint,
    submitted-at: uint,
    vote-count: uint
  }
)

;; Voting records
(define-map votes
  { proposal-id: uint, vendor-id: uint, voter: principal }
  {
    weight: uint,
    voted-at: uint
  }
)

;; Authorized voters for each proposal
(define-map authorized-voters
  { proposal-id: uint, voter: principal }
  {
    weight: uint,
    has-voted: bool
  }
)

;; Vendor ownership
(define-map vendor-owners
  { owner: principal }
  { vendor-id: uint }
)

;; public functions

;; Register a new vendor
(define-public (register-vendor (name (string-ascii 100)) (contact (string-ascii 100)) (description (string-ascii 500)))
  (let
    (
      (vendor-id (var-get next-vendor-id))
      (existing-vendor (map-get? vendor-owners { owner: tx-sender }))
    )
    (asserts! (is-none existing-vendor) ERR_ALREADY_EXISTS)
    (map-set vendors
      { vendor-id: vendor-id }
      {
        name: name,
        contact: contact,
        description: description,
        reputation-score: u100, ;; Starting reputation
        total-contracts: u0,
        owner: tx-sender,
        active: true
      }
    )
    (map-set vendor-owners { owner: tx-sender } { vendor-id: vendor-id })
    (var-set next-vendor-id (+ vendor-id u1))
    (ok vendor-id)
  )
)

;; Create a new procurement proposal
(define-public (create-proposal
  (title (string-ascii 100))
  (description (string-ascii 1000))
  (budget uint)
  (deadline uint)
  (voters (list 20 principal))
  (voter-weights (list 20 uint)))
  (let
    (
      (proposal-id (var-get next-proposal-id))
      (stake-amount MIN_PROPOSAL_STAKE)
    )
    (asserts! (>= budget u0) ERR_INVALID_PROPOSAL)
    (asserts! (> deadline block-height) ERR_INVALID_PROPOSAL)
    (asserts! (is-eq (len voters) (len voter-weights)) ERR_INVALID_PROPOSAL)

    ;; Transfer stake from creator
    (try! (stx-transfer? stake-amount tx-sender (as-contract tx-sender)))

    ;; Create proposal
    (map-set proposals
      { proposal-id: proposal-id }
      {
        title: title,
        description: description,
        budget: budget,
        deadline: deadline,
        creator: tx-sender,
        phase: PHASE_REGISTRATION,
        total-votes: u0,
        created-at: block-height,
        stake-amount: stake-amount
      }
    )

    ;; Set authorized voters
    (try! (set-authorized-voters proposal-id voters voter-weights))

    (var-set next-proposal-id (+ proposal-id u1))
    (ok proposal-id)
  )
)

;; Vendor applies for a proposal
(define-public (apply-for-proposal
  (proposal-id uint)
  (proposal-details (string-ascii 1000))
  (quoted-price uint)
  (delivery-timeline uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR_NOT_FOUND))
      (vendor-owner (unwrap! (map-get? vendor-owners { owner: tx-sender }) ERR_UNAUTHORIZED))
      (vendor-id (get vendor-id vendor-owner))
      (vendor (unwrap! (map-get? vendors { vendor-id: vendor-id }) ERR_NOT_FOUND))
    )
    (asserts! (get active vendor) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get phase proposal) PHASE_REGISTRATION) ERR_VOTING_CLOSED)
    (asserts! (> (get deadline proposal) block-height) ERR_VOTING_CLOSED)
    (asserts! (is-none (map-get? vendor-applications { proposal-id: proposal-id, vendor-id: vendor-id })) ERR_ALREADY_EXISTS)

    (map-set vendor-applications
      { proposal-id: proposal-id, vendor-id: vendor-id }
      {
        proposal-details: proposal-details,
        quoted-price: quoted-price,
        delivery-timeline: delivery-timeline,
        submitted-at: block-height,
        vote-count: u0
      }
    )
    (ok true)
  )
)

;; Start voting phase for a proposal
(define-public (start-voting (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get creator proposal)) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get phase proposal) PHASE_REGISTRATION) ERR_INVALID_PROPOSAL)

    (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal { phase: PHASE_VOTING })
    )
    (ok true)
  )
)

;; Vote for a vendor
(define-public (vote-for-vendor (proposal-id uint) (vendor-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR_NOT_FOUND))
      (voter-auth (unwrap! (map-get? authorized-voters { proposal-id: proposal-id, voter: tx-sender }) ERR_UNAUTHORIZED))
      (application (unwrap! (map-get? vendor-applications { proposal-id: proposal-id, vendor-id: vendor-id }) ERR_NOT_FOUND))
      (vote-weight (get weight voter-auth))
    )
    (asserts! (is-eq (get phase proposal) PHASE_VOTING) ERR_VOTING_CLOSED)
    (asserts! (> (get deadline proposal) block-height) ERR_VOTING_CLOSED)
    (asserts! (not (get has-voted voter-auth)) ERR_ALREADY_VOTED)

    ;; Record the vote
    (map-set votes
      { proposal-id: proposal-id, vendor-id: vendor-id, voter: tx-sender }
      {
        weight: vote-weight,
        voted-at: block-height
      }
    )

    ;; Update voter status
    (map-set authorized-voters
      { proposal-id: proposal-id, voter: tx-sender }
      (merge voter-auth { has-voted: true })
    )

    ;; Update application vote count
    (map-set vendor-applications
      { proposal-id: proposal-id, vendor-id: vendor-id }
      (merge application { vote-count: (+ (get vote-count application) vote-weight) })
    )

    ;; Update proposal total votes
    (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal { total-votes: (+ (get total-votes proposal) vote-weight) })
    )

    (ok true)
  )
)

;; Close voting and finalize proposal
(define-public (close-voting (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get creator proposal)) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get phase proposal) PHASE_VOTING) ERR_INVALID_PROPOSAL)

    (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal { phase: PHASE_CLOSED })
    )

    ;; Return stake to creator
    (try! (as-contract (stx-transfer? (get stake-amount proposal) tx-sender (get creator proposal))))

    (ok true)
  )
)

;; Update vendor reputation after contract completion
(define-public (update-vendor-reputation (vendor-id uint) (reputation-delta int))
  (let
    (
      (vendor (unwrap! (map-get? vendors { vendor-id: vendor-id }) ERR_NOT_FOUND))
      (current-reputation (get reputation-score vendor))
      (new-reputation (if (> reputation-delta 0)
                        (+ current-reputation (to-uint reputation-delta))
                        (if (> current-reputation (to-uint (- 0 reputation-delta)))
                          (- current-reputation (to-uint (- 0 reputation-delta)))
                          u0)))
    )
    ;; Only contract owner or vendor owner can update reputation
    (asserts! (or (is-eq tx-sender CONTRACT_OWNER) (is-eq tx-sender (get owner vendor))) ERR_UNAUTHORIZED)

    (map-set vendors
      { vendor-id: vendor-id }
      (merge vendor {
        reputation-score: new-reputation,
        total-contracts: (+ (get total-contracts vendor) u1)
      })
    )
    (ok new-reputation)
  )
)

;; read only functions

;; Get vendor details
(define-read-only (get-vendor (vendor-id uint))
  (map-get? vendors { vendor-id: vendor-id })
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals { proposal-id: proposal-id })
)

;; Get vendor application for proposal
(define-read-only (get-vendor-application (proposal-id uint) (vendor-id uint))
  (map-get? vendor-applications { proposal-id: proposal-id, vendor-id: vendor-id })
)

;; Get vote details
(define-read-only (get-vote (proposal-id uint) (vendor-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, vendor-id: vendor-id, voter: voter })
)

;; Get voter authorization
(define-read-only (get-voter-auth (proposal-id uint) (voter principal))
  (map-get? authorized-voters { proposal-id: proposal-id, voter: voter })
)

;; Get vendor by owner
(define-read-only (get-vendor-by-owner (owner principal))
  (map-get? vendor-owners { owner: owner })
)

;; Get current proposal ID
(define-read-only (get-current-proposal-id)
  (var-get next-proposal-id)
)

;; Get current vendor ID
(define-read-only (get-current-vendor-id)
  (var-get next-vendor-id)
)

;; private functions

;; Set authorized voters for a proposal
(define-private (set-authorized-voters (proposal-id uint) (voters (list 20 principal)) (weights (list 20 uint)))
  (let
    (
      (result (fold set-single-voter-auth
        (zip voters weights)
        { proposal-id: proposal-id, success: true }
      ))
    )
    (if (get success result)
      (ok true)
      (err u999)
    )
  )
)

;; Helper function to set individual voter authorization
(define-private (set-single-voter-auth
  (voter-weight { voter: principal, weight: uint })
  (acc { proposal-id: uint, success: bool }))
  (if (get success acc)
    (begin
      (map-set authorized-voters
        { proposal-id: (get proposal-id acc), voter: (get voter voter-weight) }
        { weight: (get weight voter-weight), has-voted: false }
      )
      acc
    )
    acc
  )
)

;; Helper function to zip two lists
(define-private (zip (voters (list 20 principal)) (weights (list 20 uint)))
  (map create-voter-weight-pair voters weights)
)

;; Create voter-weight pair
(define-private (create-voter-weight-pair (voter principal) (weight uint))
  { voter: voter, weight: weight }
)
