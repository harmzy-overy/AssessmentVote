;; title: AssessmentVote
;; version: 1.0.0
;; summary: A decentralized system for property valuation disputes and taxation fairness
;; description: This contract allows property owners to dispute assessments,
;;              enables qualified assessors to vote on disputes, and provides
;;              a transparent mechanism for resolving property valuation conflicts

;; traits
;;

;; token definitions
;;

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_INVALID_AMOUNT (err u102))
(define-constant ERR_ALREADY_EXISTS (err u103))
(define-constant ERR_INVALID_STATUS (err u104))
(define-constant ERR_VOTING_CLOSED (err u105))
(define-constant ERR_ALREADY_VOTED (err u106))
(define-constant ERR_NOT_QUALIFIED (err u107))
(define-constant ERR_DISPUTE_ACTIVE (err u108))

;; Dispute status constants
(define-constant STATUS_PENDING u0)
(define-constant STATUS_VOTING u1)
(define-constant STATUS_RESOLVED u2)
(define-constant STATUS_REJECTED u3)

;; Voting constants
(define-constant VOTING_PERIOD u144) ;; ~24 hours in blocks (assuming 10min blocks)
(define-constant MIN_ASSESSORS u3)
(define-constant CONSENSUS_THRESHOLD u66) ;; 66% threshold for consensus

;; data vars
(define-data-var next-property-id uint u1)
(define-data-var next-dispute-id uint u1)
(define-data-var contract-admin principal CONTRACT_OWNER)

;; data maps

;; Property registration
(define-map properties
  uint ;; property-id
  {
    owner: principal,
    address: (string-ascii 256),
    current-assessment: uint,
    disputed-assessment: uint,
    created-at: uint,
    active-dispute: (optional uint)
  }
)

;; Property owner mapping for easy lookup
(define-map owner-properties
  principal ;; owner
  (list 50 uint) ;; property-ids (limited to 50 properties per owner)
)

;; Qualified assessors registry
(define-map qualified-assessors
  principal ;; assessor
  {
    qualified: bool,
    stake: uint,
    reputation: uint,
    votes-cast: uint,
    qualification-date: uint
  }
)

;; Disputes
(define-map disputes
  uint ;; dispute-id
  {
    property-id: uint,
    disputer: principal,
    current-assessment: uint,
    proposed-assessment: uint,
    reason: (string-ascii 512),
    status: uint,
    created-at: uint,
    voting-ends-at: uint,
    votes-for: uint,
    votes-against: uint,
    total-voters: uint,
    resolution: (optional (string-ascii 256))
  }
)

;; Voting records
(define-map votes
  { dispute-id: uint, voter: principal }
  {
    vote: bool, ;; true for supporting the dispute, false for rejecting
    stake-weight: uint,
    voted-at: uint
  }
)

;; public functions

;; Register a new property
(define-public (register-property (address (string-ascii 256)) (assessment uint))
  (let ((property-id (var-get next-property-id)))
    (asserts! (> assessment u0) ERR_INVALID_AMOUNT)
    (map-set properties property-id
      {
        owner: tx-sender,
        address: address,
        current-assessment: assessment,
        disputed-assessment: u0,
        created-at: block-height,
        active-dispute: none
      })

    ;; Add to owner's property list
    (let ((current-properties (default-to (list) (map-get? owner-properties tx-sender))))
      (map-set owner-properties tx-sender (unwrap! (as-max-len? (append current-properties property-id) u50) ERR_INVALID_AMOUNT)))

    (var-set next-property-id (+ property-id u1))
    (ok property-id)
  )
)

;; Create a dispute for a property assessment
(define-public (create-dispute (property-id uint) (proposed-assessment uint) (reason (string-ascii 512)))
  (let (
    (property (unwrap! (map-get? properties property-id) ERR_NOT_FOUND))
    (dispute-id (var-get next-dispute-id))
  )
    (asserts! (is-eq (get owner property) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-none (get active-dispute property)) ERR_DISPUTE_ACTIVE)
    (asserts! (> proposed-assessment u0) ERR_INVALID_AMOUNT)
    (asserts! (not (is-eq proposed-assessment (get current-assessment property))) ERR_INVALID_AMOUNT)

    ;; Create the dispute
    (map-set disputes dispute-id
      {
        property-id: property-id,
        disputer: tx-sender,
        current-assessment: (get current-assessment property),
        proposed-assessment: proposed-assessment,
        reason: reason,
        status: STATUS_PENDING,
        created-at: block-height,
        voting-ends-at: u0,
        votes-for: u0,
        votes-against: u0,
        total-voters: u0,
        resolution: none
      })

    ;; Update property with active dispute
    (map-set properties property-id
      (merge property {
        active-dispute: (some dispute-id),
        disputed-assessment: proposed-assessment
      }))

    (var-set next-dispute-id (+ dispute-id u1))
    (ok dispute-id)
  )
)

;; Register as a qualified assessor (requires stake)
(define-public (register-assessor (stake uint))
  (begin
    (asserts! (> stake u1000000) ERR_INVALID_AMOUNT) ;; Minimum 1 STX stake
    (asserts! (is-none (map-get? qualified-assessors tx-sender)) ERR_ALREADY_EXISTS)

    ;; In a real implementation, you would transfer STX to the contract here
    ;; (try! (stx-transfer? stake tx-sender (as-contract tx-sender)))

    (map-set qualified-assessors tx-sender
      {
        qualified: true,
        stake: stake,
        reputation: u100, ;; Starting reputation
        votes-cast: u0,
        qualification-date: block-height
      })

    (ok true)
  )
)

;; Start voting on a dispute (admin function)
(define-public (start-voting (dispute-id uint))
  (let ((dispute (unwrap! (map-get? disputes dispute-id) ERR_NOT_FOUND)))
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status dispute) STATUS_PENDING) ERR_INVALID_STATUS)

    (map-set disputes dispute-id
      (merge dispute {
        status: STATUS_VOTING,
        voting-ends-at: (+ block-height VOTING_PERIOD)
      }))

    (ok true)
  )
)

;; Cast a vote on a dispute
(define-public (cast-vote (dispute-id uint) (vote bool))
  (let (
    (dispute (unwrap! (map-get? disputes dispute-id) ERR_NOT_FOUND))
    (assessor (unwrap! (map-get? qualified-assessors tx-sender) ERR_NOT_QUALIFIED))
  )
    (asserts! (get qualified assessor) ERR_NOT_QUALIFIED)
    (asserts! (is-eq (get status dispute) STATUS_VOTING) ERR_VOTING_CLOSED)
    (asserts! (< block-height (get voting-ends-at dispute)) ERR_VOTING_CLOSED)
    (asserts! (is-none (map-get? votes { dispute-id: dispute-id, voter: tx-sender })) ERR_ALREADY_VOTED)

    ;; Record the vote
    (map-set votes { dispute-id: dispute-id, voter: tx-sender }
      {
        vote: vote,
        stake-weight: (get stake assessor),
        voted-at: block-height
      })

    ;; Update dispute vote counts
    (let (
      (new-votes-for (if vote (+ (get votes-for dispute) u1) (get votes-for dispute)))
      (new-votes-against (if vote (get votes-against dispute) (+ (get votes-against dispute) u1)))
      (new-total-voters (+ (get total-voters dispute) u1))
    )
      (map-set disputes dispute-id
        (merge dispute {
          votes-for: new-votes-for,
          votes-against: new-votes-against,
          total-voters: new-total-voters
        }))

      ;; Update assessor stats
      (map-set qualified-assessors tx-sender
        (merge assessor { votes-cast: (+ (get votes-cast assessor) u1) }))
    )

    (ok true)
  )
)

;; Resolve a dispute (can be called by anyone after voting period)
(define-public (resolve-dispute (dispute-id uint))
  (let (
    (dispute (unwrap! (map-get? disputes dispute-id) ERR_NOT_FOUND))
    (property (unwrap! (map-get? properties (get property-id dispute)) ERR_NOT_FOUND))
  )
    (asserts! (is-eq (get status dispute) STATUS_VOTING) ERR_INVALID_STATUS)
    (asserts! (>= block-height (get voting-ends-at dispute)) ERR_VOTING_CLOSED)
    (asserts! (>= (get total-voters dispute) MIN_ASSESSORS) ERR_NOT_QUALIFIED)

    (let (
      (total-votes (get total-voters dispute))
      (votes-for-percentage (/ (* (get votes-for dispute) u100) total-votes))
      (dispute-approved (>= votes-for-percentage CONSENSUS_THRESHOLD))
    )
      (if dispute-approved
        ;; Dispute approved - update property assessment
        (begin
          (map-set properties (get property-id dispute)
            (merge property {
              current-assessment: (get proposed-assessment dispute),
              active-dispute: none,
              disputed-assessment: u0
            }))
          (map-set disputes dispute-id
            (merge dispute {
              status: STATUS_RESOLVED,
              resolution: (some "Dispute approved - assessment updated")
            }))
        )
        ;; Dispute rejected - clear active dispute
        (begin
          (map-set properties (get property-id dispute)
            (merge property {
              active-dispute: none,
              disputed-assessment: u0
            }))
          (map-set disputes dispute-id
            (merge dispute {
              status: STATUS_REJECTED,
              resolution: (some "Dispute rejected - assessment unchanged")
            }))
        )
      )

      (ok dispute-approved)
    )
  )
)

;; Admin function to update assessor qualification
(define-public (update-assessor-qualification (assessor principal) (qualified bool))
  (let ((assessor-data (unwrap! (map-get? qualified-assessors assessor) ERR_NOT_FOUND)))
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR_UNAUTHORIZED)

    (map-set qualified-assessors assessor
      (merge assessor-data { qualified: qualified }))

    (ok true)
  )
)

;; read only functions

;; Get property information
(define-read-only (get-property (property-id uint))
  (map-get? properties property-id)
)

;; Get properties owned by a principal
(define-read-only (get-owner-properties (owner principal))
  (map-get? owner-properties owner)
)

;; Get dispute information
(define-read-only (get-dispute (dispute-id uint))
  (map-get? disputes dispute-id)
)

;; Get assessor information
(define-read-only (get-assessor (assessor principal))
  (map-get? qualified-assessors assessor)
)

;; Get vote information
(define-read-only (get-vote (dispute-id uint) (voter principal))
  (map-get? votes { dispute-id: dispute-id, voter: voter })
)

;; Check if voting is active for a dispute
(define-read-only (is-voting-active (dispute-id uint))
  (match (map-get? disputes dispute-id)
    dispute (and
              (is-eq (get status dispute) STATUS_VOTING)
              (< block-height (get voting-ends-at dispute)))
    false
  )
)

;; Get current dispute statistics
(define-read-only (get-dispute-stats (dispute-id uint))
  (match (map-get? disputes dispute-id)
    dispute (let (
      (total-votes (get total-voters dispute))
      (votes-for-percentage (if (> total-votes u0) (/ (* (get votes-for dispute) u100) total-votes) u0))
    )
    (some {
      total-voters: total-votes,
      votes-for: (get votes-for dispute),
      votes-against: (get votes-against dispute),
      support-percentage: votes-for-percentage,
      consensus-reached: (>= votes-for-percentage CONSENSUS_THRESHOLD),
      min-voters-met: (>= total-votes MIN_ASSESSORS)
    }))
    none
  )
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  {
    total-properties: (- (var-get next-property-id) u1),
    total-disputes: (- (var-get next-dispute-id) u1),
    contract-admin: (var-get contract-admin)
  }
)

;; private functions
;;