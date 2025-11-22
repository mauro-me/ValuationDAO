;; title: ValuationDAO
;; version: 1.0.0
;; summary: Decentralized arbitration contract for property valuation disputes
;; description: Expert validators can submit evidence and vote on property valuations
;;              for taxation fairness determination

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-already-voted (err u105))
(define-constant err-not-validator (err u106))
(define-constant err-dispute-closed (err u107))
(define-constant err-invalid-valuation (err u108))

;; Dispute status constants
(define-constant status-open u1)
(define-constant status-voting u2)
(define-constant status-resolved u3)
(define-constant status-closed u4)

;; data vars
(define-data-var dispute-nonce uint u0)
(define-data-var min-validators uint u3)
(define-data-var voting-period uint u144) ;; ~24 hours in blocks (10 min blocks)

;; data maps

;; Track registered expert validators
(define-map validators
  principal
  {
    active: bool,
    reputation: uint,
    disputes-participated: uint
  }
)

;; Store property valuation disputes
(define-map disputes
  uint ;; dispute-id
  {
    property-id: (string-ascii 64),
    owner: principal,
    initial-valuation: uint,
    disputed-valuation: uint,
    status: uint,
    votes-for: uint,
    votes-against: uint,
    created-at: uint,
    voting-deadline: uint,
    final-valuation: (optional uint)
  }
)

;; Track evidence submissions for each dispute
(define-map evidence
  { dispute-id: uint, evidence-id: uint }
  {
    submitter: principal,
    evidence-hash: (buff 32),
    description: (string-utf8 256),
    submitted-at: uint
  }
)

;; Counter for evidence per dispute
(define-map evidence-count uint uint)

;; Track validator votes on disputes
(define-map votes
  { dispute-id: uint, validator: principal }
  {
    vote: bool, ;; true = support disputed valuation, false = support initial
    voted-at: uint
  }
)

;; public functions

;; Register as an expert validator (only contract owner can approve)
(define-public (register-validator (validator principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? validators validator)) err-already-exists)
    (ok (map-set validators validator {
      active: true,
      reputation: u0,
      disputes-participated: u0
    }))
  )
)

;; Deactivate a validator
(define-public (deactivate-validator (validator principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (match (map-get? validators validator)
      validator-data
        (ok (map-set validators validator
          (merge validator-data { active: false })))
      err-not-found
    )
  )
)

;; Create a new property valuation dispute
(define-public (create-dispute
  (property-id (string-ascii 64))
  (initial-valuation uint)
  (disputed-valuation uint)
)
  (let
    (
      (dispute-id (+ (var-get dispute-nonce) u1))
      (current-block stacks-block-height)
    )
    (asserts! (> disputed-valuation u0) err-invalid-valuation)
    (asserts! (> initial-valuation u0) err-invalid-valuation)
    (asserts! (not (is-eq disputed-valuation initial-valuation)) err-invalid-valuation)

    (map-set disputes dispute-id {
      property-id: property-id,
      owner: tx-sender,
      initial-valuation: initial-valuation,
      disputed-valuation: disputed-valuation,
      status: status-open,
      votes-for: u0,
      votes-against: u0,
      created-at: current-block,
      voting-deadline: (+ current-block (var-get voting-period)),
      final-valuation: none
    })

    (var-set dispute-nonce dispute-id)
    (ok dispute-id)
  )
)

;; Submit evidence for a dispute
(define-public (submit-evidence
  (dispute-id uint)
  (evidence-hash (buff 32))
  (description (string-utf8 256))
)
  (let
    (
      (dispute (unwrap! (map-get? disputes dispute-id) err-not-found))
      (current-evidence-count (default-to u0 (map-get? evidence-count dispute-id)))
      (evidence-id (+ current-evidence-count u1))
    )
    (asserts! (or (is-eq (get status dispute) status-open)
                  (is-eq (get status dispute) status-voting))
              err-dispute-closed)

    (map-set evidence
      { dispute-id: dispute-id, evidence-id: evidence-id }
      {
        submitter: tx-sender,
        evidence-hash: evidence-hash,
        description: description,
        submitted-at: stacks-block-height
      }
    )

    (map-set evidence-count dispute-id evidence-id)
    (ok evidence-id)
  )
)

;; Move dispute to voting phase
(define-public (start-voting (dispute-id uint))
  (let
    (
      (dispute (unwrap! (map-get? disputes dispute-id) err-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner)
                  (is-eq tx-sender (get owner dispute)))
              err-unauthorized)
    (asserts! (is-eq (get status dispute) status-open) err-invalid-status)

    (ok (map-set disputes dispute-id
      (merge dispute {
        status: status-voting,
        voting-deadline: (+ stacks-block-height (var-get voting-period))
      })
    ))
  )
)

;; Validator casts vote on a dispute
(define-public (cast-vote (dispute-id uint) (vote-for-disputed bool))
  (let
    (
      (dispute (unwrap! (map-get? disputes dispute-id) err-not-found))
      (validator-data (unwrap! (map-get? validators tx-sender) err-not-validator))
    )
    (asserts! (get active validator-data) err-not-validator)
    (asserts! (is-eq (get status dispute) status-voting) err-invalid-status)
    (asserts! (<= stacks-block-height (get voting-deadline dispute)) err-dispute-closed)
    (asserts! (is-none (map-get? votes { dispute-id: dispute-id, validator: tx-sender }))
              err-already-voted)

    ;; Record the vote
    (map-set votes
      { dispute-id: dispute-id, validator: tx-sender }
      {
        vote: vote-for-disputed,
        voted-at: stacks-block-height
      }
    )

    ;; Update vote counts
    (map-set disputes dispute-id
      (merge dispute {
        votes-for: (if vote-for-disputed
                      (+ (get votes-for dispute) u1)
                      (get votes-for dispute)),
        votes-against: (if vote-for-disputed
                          (get votes-against dispute)
                          (+ (get votes-against dispute) u1))
      })
    )

    ;; Update validator stats
    (map-set validators tx-sender
      (merge validator-data {
        disputes-participated: (+ (get disputes-participated validator-data) u1)
      })
    )

    (ok true)
  )
)

;; Resolve dispute after voting period
(define-public (resolve-dispute (dispute-id uint))
  (let
    (
      (dispute (unwrap! (map-get? disputes dispute-id) err-not-found))
      (votes-for (get votes-for dispute))
      (votes-against (get votes-against dispute))
      (final-val (if (> votes-for votes-against)
                    (get disputed-valuation dispute)
                    (get initial-valuation dispute)))
    )
    (asserts! (is-eq (get status dispute) status-voting) err-invalid-status)
    (asserts! (> stacks-block-height (get voting-deadline dispute)) err-invalid-status)

    (ok (map-set disputes dispute-id
      (merge dispute {
        status: status-resolved,
        final-valuation: (some final-val)
      })
    ))
  )
)

;; Close a dispute (admin function)
(define-public (close-dispute (dispute-id uint))
  (let
    (
      (dispute (unwrap! (map-get? disputes dispute-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)

    (ok (map-set disputes dispute-id
      (merge dispute { status: status-closed })
    ))
  )
)

;; Update minimum validators requirement
(define-public (set-min-validators (new-min uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (var-set min-validators new-min))
  )
)

;; Update voting period
(define-public (set-voting-period (new-period uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (var-set voting-period new-period))
  )
)

;; read only functions

;; Get dispute details
(define-read-only (get-dispute (dispute-id uint))
  (map-get? disputes dispute-id)
)

;; Get validator information
(define-read-only (get-validator (validator principal))
  (map-get? validators validator)
)

;; Get evidence for a dispute
(define-read-only (get-evidence (dispute-id uint) (evidence-id uint))
  (map-get? evidence { dispute-id: dispute-id, evidence-id: evidence-id })
)

;; Get vote information
(define-read-only (get-vote (dispute-id uint) (validator principal))
  (map-get? votes { dispute-id: dispute-id, validator: validator })
)

;; Get total evidence count for a dispute
(define-read-only (get-evidence-count (dispute-id uint))
  (default-to u0 (map-get? evidence-count dispute-id))
)

;; Get current dispute nonce
(define-read-only (get-dispute-nonce)
  (var-get dispute-nonce)
)

;; Get minimum validators requirement
(define-read-only (get-min-validators)
  (var-get min-validators)
)

;; Get voting period
(define-read-only (get-voting-period)
  (var-get voting-period)
)

;; Check if address is an active validator
(define-read-only (is-active-validator (validator principal))
  (match (map-get? validators validator)
    validator-data (get active validator-data)
    false
  )
)

;; Get dispute result
(define-read-only (get-dispute-result (dispute-id uint))
  (match (map-get? disputes dispute-id)
    dispute (some {
      status: (get status dispute),
      final-valuation: (get final-valuation dispute),
      votes-for: (get votes-for dispute),
      votes-against: (get votes-against dispute)
    })
    none
  )
)
