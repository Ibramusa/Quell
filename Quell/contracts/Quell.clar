;; Quell - Dispute Suppression Contract for ServiceSats
;; A subsidiary contract to Resolver that focuses on early dispute prevention and rapid resolution

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_DISPUTE_NOT_FOUND (err u101))
(define-constant ERR_INVALID_STATUS (err u102))
(define-constant ERR_INSUFFICIENT_FUNDS (err u103))
(define-constant ERR_INVALID_PARAMETERS (err u104))
(define-constant ERR_ALREADY_RESOLVED (err u105))
(define-constant ERR_TIME_EXPIRED (err u106))
(define-constant ERR_INVALID_MEDIATOR (err u107))
(define-constant ERR_ALREADY_ACCEPTED (err u108))
(define-constant ERR_COOLING_PERIOD_ACTIVE (err u109))
(define-constant ERR_INVALID_AMOUNT (err u110))

;; Data Variables
(define-data-var dispute-counter uint u0)
(define-data-var mediator-counter uint u0)
(define-data-var quick-resolution-fee uint u1000000) ;; 1 STX
(define-data-var cooling-period uint u144) ;; 24 hours in blocks (10 min blocks)
(define-data-var auto-resolution-threshold uint u50000000) ;; 50 STX
(define-data-var mediation-timeout uint u1440) ;; 10 days in blocks

;; Status Constants
(define-constant DISPUTE_ACTIVE u0)
(define-constant DISPUTE_COOLING u1)
(define-constant DISPUTE_MEDIATION u2)
(define-constant DISPUTE_RESOLVED u3)
(define-constant DISPUTE_ESCALATED u4)

(define-constant RESOLUTION_FULL_REFUND u0)
(define-constant RESOLUTION_PARTIAL_REFUND u1)
(define-constant RESOLUTION_NO_REFUND u2)
(define-constant RESOLUTION_SPLIT_PAYMENT u3)

(define-constant MEDIATOR_ACTIVE u0)
(define-constant MEDIATOR_BUSY u1)
(define-constant MEDIATOR_INACTIVE u2)

;; Data Maps
(define-map quick-disputes
  { dispute-id: uint }
  {
    client: principal,
    freelancer: principal,
    amount: uint,
    description: (string-ascii 512),
    status: uint,
    created-at: uint,
    cooling-end: uint,
    resolution-deadline: uint,
    proposed-resolution: (optional uint),
    resolution-amount: (optional uint),
    resolved-at: (optional uint),
    escalated-to-resolver: bool
  }
)

(define-map mediators
  { mediator-id: uint }
  {
    address: principal,
    name: (string-ascii 64),
    status: uint,
    total-cases: uint,
    successful-resolutions: uint,
    average-time: uint,
    stake: uint,
    reputation-score: uint,
    joined-at: uint
  }
)

(define-map dispute-offers
  { dispute-id: uint, offer-id: uint }
  {
    proposer: principal,
    resolution-type: uint,
    amount: uint,
    message: (string-ascii 256),
    proposed-at: uint,
    accepted: bool,
    counter-offer: (optional uint)
  }
)

(define-map dispute-votes
  { dispute-id: uint, voter: principal }
  {
    resolution-type: uint,
    voted-at: uint,
    weight: uint
  }
)

(define-map cooling-violations
  { violator: principal }
  {
    violation-count: uint,
    last-violation: uint,
    penalty-amount: uint
  }
)

(define-map mediator-assignments
  { dispute-id: uint }
  {
    mediator: principal,
    assigned-at: uint,
    accepted: bool,
    resolution-proposed: bool
  }
)

(define-map auto-resolution-settings
  { user: principal }
  {
    enabled: bool,
    max-amount: uint,
    preferred-resolution: uint,
    auto-accept-partial: bool
  }
)

;; Read-only functions
(define-read-only (get-dispute (dispute-id uint))
  (map-get? quick-disputes { dispute-id: dispute-id })
)

(define-read-only (get-mediator (mediator-id uint))
  (map-get? mediators { mediator-id: mediator-id })
)

(define-read-only (get-dispute-offer (dispute-id uint) (offer-id uint))
  (map-get? dispute-offers { dispute-id: dispute-id, offer-id: offer-id })
)

(define-read-only (get-dispute-vote (dispute-id uint) (voter principal))
  (map-get? dispute-votes { dispute-id: dispute-id, voter: voter })
)

(define-read-only (get-cooling-violations (user principal))
  (map-get? cooling-violations { violator: user })
)

(define-read-only (get-mediator-assignment (dispute-id uint))
  (map-get? mediator-assignments { dispute-id: dispute-id })
)

(define-read-only (get-auto-resolution-settings (user principal))
  (map-get? auto-resolution-settings { user: user })
)

(define-read-only (get-quick-resolution-fee)
  (var-get quick-resolution-fee)
)

(define-read-only (get-cooling-period)
  (var-get cooling-period)
)

(define-read-only (get-auto-resolution-threshold)
  (var-get auto-resolution-threshold)
)

(define-read-only (can-propose-resolution (dispute-id uint) (proposer principal))
  (match (map-get? quick-disputes { dispute-id: dispute-id })
    dispute
    (and
      (or (is-eq proposer (get client dispute)) (is-eq proposer (get freelancer dispute)))
      (is-eq (get status dispute) DISPUTE_ACTIVE)
      (>= stacks-block-height (get cooling-end dispute))
    )
    false
  )
)

(define-read-only (calculate-reputation-score (total-cases uint) (successful-resolutions uint) (average-time uint))
  (if (is-eq total-cases u0)
    u5000 ;; Starting score 50.00
    (let
      (
        (success-rate (/ (* successful-resolutions u10000) total-cases))
        (time-bonus (if (<= average-time u720) u1000 u0)) ;; Bonus for quick resolution
      )
      (+ success-rate time-bonus)
    )
  )
)

;; Private functions
(define-private (is-in-cooling-period (dispute-id uint))
  (match (map-get? quick-disputes { dispute-id: dispute-id })
    dispute
    (< stacks-block-height (get cooling-end dispute))
    false
  )
)

(define-private (auto-resolve-dispute (dispute-id uint))
  (match (map-get? quick-disputes { dispute-id: dispute-id })
    dispute
    (let
      (
        (client-settings (get-auto-resolution-settings (get client dispute)))
        (freelancer-settings (get-auto-resolution-settings (get freelancer dispute)))
        (amount (get amount dispute))
      )
      (if (and 
            (is-some client-settings)
            (is-some freelancer-settings)
            (<= amount (var-get auto-resolution-threshold)))
        (let
          (
            (client-prefs (unwrap-panic client-settings))
            (freelancer-prefs (unwrap-panic freelancer-settings))
          )
          (if (and 
                (get enabled client-prefs)
                (get enabled freelancer-prefs)
                (>= amount (get max-amount client-prefs))
                (>= amount (get max-amount freelancer-prefs)))
            ;; Auto-resolve with split payment
            (begin
              (map-set quick-disputes { dispute-id: dispute-id }
                (merge dispute {
                  status: DISPUTE_RESOLVED,
                  proposed-resolution: (some RESOLUTION_SPLIT_PAYMENT),
                  resolution-amount: (some (/ amount u2)),
                  resolved-at: (some stacks-block-height)
                })
              )
              true
            )
            false
          )
        )
        false
      )
    )
    false
  )
)

;; Public functions

;; Create quick dispute
(define-public (create-quick-dispute 
  (client principal) 
  (freelancer principal) 
  (amount uint) 
  (description (string-ascii 512))
)
  (let
    (
      (dispute-id (+ (var-get dispute-counter) u1))
      (cooling-end (+ stacks-block-height (var-get cooling-period)))
      (resolution-deadline (+ stacks-block-height (var-get mediation-timeout)))
    )
    (begin
      (asserts! (> amount u0) ERR_INVALID_AMOUNT)
      (asserts! (not (is-eq client freelancer)) ERR_INVALID_PARAMETERS)
      (asserts! (or (is-eq tx-sender client) (is-eq tx-sender freelancer)) ERR_UNAUTHORIZED)
      (asserts! (> (len description) u0) ERR_INVALID_PARAMETERS)
      
      ;; Check for cooling period violations
      (match (get-cooling-violations tx-sender)
        violations
        (asserts! (not (and 
              (> (get violation-count violations) u2)
              (< (- stacks-block-height (get last-violation violations)) (var-get cooling-period))))
          ERR_COOLING_PERIOD_ACTIVE)
        true
      )
      
      ;; Create dispute
      (map-set quick-disputes { dispute-id: dispute-id }
        {
          client: client,
          freelancer: freelancer,
          amount: amount,
          description: description,
          status: DISPUTE_COOLING,
          created-at: stacks-block-height,
          cooling-end: cooling-end,
          resolution-deadline: resolution-deadline,
          proposed-resolution: none,
          resolution-amount: none,
          resolved-at: none,
          escalated-to-resolver: false
        }
      )
      
      ;; Update counter
      (var-set dispute-counter dispute-id)
      
      ;; Try auto-resolution after cooling period
      (if (>= stacks-block-height cooling-end)
        (auto-resolve-dispute dispute-id)
        false
      )
      
      (ok dispute-id)
    )
  )
)

;; Register as mediator
(define-public (register-mediator (name (string-ascii 64)) (stake-amount uint))
  (let
    (
      (mediator-id (+ (var-get mediator-counter) u1))
    )
    (begin
      (asserts! (> (len name) u0) ERR_INVALID_PARAMETERS)
      (asserts! (>= stake-amount (var-get quick-resolution-fee)) ERR_INSUFFICIENT_FUNDS)
      
      ;; Transfer stake to contract
      (try! (stx-transfer? stake-amount tx-sender (as-contract tx-sender)))
      
      ;; Create mediator profile
      (ok (begin
        (map-set mediators { mediator-id: mediator-id }
          {
            address: tx-sender,
            name: name,
            status: MEDIATOR_ACTIVE,
            total-cases: u0,
            successful-resolutions: u0,
            average-time: u0,
            stake: stake-amount,
            reputation-score: u5000,
            joined-at: stacks-block-height
          }
        )
        
        ;; Update counter
        (var-set mediator-counter mediator-id)
        
        mediator-id
      ))
    )
  )
)

;; Propose resolution
(define-public (propose-resolution 
  (dispute-id uint) 
  (resolution-type uint) 
  (resolution-amount uint) 
  (message (string-ascii 256))
)
  (match (map-get? quick-disputes { dispute-id: dispute-id })
    dispute
    (begin
      (asserts! (can-propose-resolution dispute-id tx-sender) ERR_UNAUTHORIZED)
      (asserts! (<= resolution-type u3) ERR_INVALID_PARAMETERS)
      (asserts! (<= resolution-amount (get amount dispute)) ERR_INVALID_AMOUNT)
      (asserts! (not (is-in-cooling-period dispute-id)) ERR_COOLING_PERIOD_ACTIVE)
      
      ;; Pay quick resolution fee
      (try! (stx-transfer? (var-get quick-resolution-fee) tx-sender (as-contract tx-sender)))
      
      ;; Update dispute with proposal
      (ok (map-set quick-disputes { dispute-id: dispute-id }
        (merge dispute {
          status: DISPUTE_MEDIATION,
          proposed-resolution: (some resolution-type),
          resolution-amount: (some resolution-amount)
        })
      ))
    )
    ERR_DISPUTE_NOT_FOUND
  )
)

;; Accept resolution
(define-public (accept-resolution (dispute-id uint))
  (match (map-get? quick-disputes { dispute-id: dispute-id })
    dispute
    (begin
      (asserts! (is-eq (get status dispute) DISPUTE_MEDIATION) ERR_INVALID_STATUS)
      (asserts! (or (is-eq tx-sender (get client dispute)) (is-eq tx-sender (get freelancer dispute))) ERR_UNAUTHORIZED)
      (asserts! (is-some (get proposed-resolution dispute)) ERR_INVALID_PARAMETERS)
      
      ;; Mark as resolved
      (ok (map-set quick-disputes { dispute-id: dispute-id }
        (merge dispute {
          status: DISPUTE_RESOLVED,
          resolved-at: (some stacks-block-height)
        })
      ))
    )
    ERR_DISPUTE_NOT_FOUND
  )
)

;; Request mediation
(define-public (request-mediation (dispute-id uint) (preferred-mediator (optional principal)))
  (match (map-get? quick-disputes { dispute-id: dispute-id })
    dispute
    (begin
      (asserts! (is-eq (get status dispute) DISPUTE_ACTIVE) ERR_INVALID_STATUS)
      (asserts! (or (is-eq tx-sender (get client dispute)) (is-eq tx-sender (get freelancer dispute))) ERR_UNAUTHORIZED)
      (asserts! (not (is-in-cooling-period dispute-id)) ERR_COOLING_PERIOD_ACTIVE)
      
      ;; Pay mediation fee
      (try! (stx-transfer? (* (var-get quick-resolution-fee) u2) tx-sender (as-contract tx-sender)))
      
      ;; Update dispute status
      (map-set quick-disputes { dispute-id: dispute-id }
        (merge dispute { status: DISPUTE_MEDIATION })
      )
      
      ;; Assign mediator if specified
      (ok (match preferred-mediator
        mediator-addr
        (map-set mediator-assignments { dispute-id: dispute-id }
          {
            mediator: mediator-addr,
            assigned-at: stacks-block-height,
            accepted: false,
            resolution-proposed: false
          }
        )
        true
      ))
    )
    ERR_DISPUTE_NOT_FOUND
  )
)

;; Escalate to Resolver contract
(define-public (escalate-dispute (dispute-id uint))
  (match (map-get? quick-disputes { dispute-id: dispute-id })
    dispute
    (begin
      (asserts! (or (is-eq tx-sender (get client dispute)) (is-eq tx-sender (get freelancer dispute))) ERR_UNAUTHORIZED)
      (asserts! (>= stacks-block-height (get resolution-deadline dispute)) ERR_TIME_EXPIRED)
      (asserts! (not (get escalated-to-resolver dispute)) ERR_ALREADY_RESOLVED)
      
      ;; Mark as escalated
      (ok (map-set quick-disputes { dispute-id: dispute-id }
        (merge dispute {
          status: DISPUTE_ESCALATED,
          escalated-to-resolver: true
        })
      ))
    )
    ERR_DISPUTE_NOT_FOUND
  )
)

;; Set auto-resolution preferences
(define-public (set-auto-resolution 
  (enabled bool) 
  (max-amount uint) 
  (preferred-resolution uint) 
  (auto-accept-partial bool)
)
  (begin
    (asserts! (<= preferred-resolution u3) ERR_INVALID_PARAMETERS)
    (asserts! (> max-amount u0) ERR_INVALID_AMOUNT)
    
    (ok (map-set auto-resolution-settings { user: tx-sender }
      {
        enabled: enabled,
        max-amount: max-amount,
        preferred-resolution: preferred-resolution,
        auto-accept-partial: auto-accept-partial
      }
    ))
  )
)

;; Vote on resolution (for community disputes)
(define-public (vote-resolution (dispute-id uint) (resolution-type uint))
  (match (map-get? quick-disputes { dispute-id: dispute-id })
    dispute
    (begin
      (asserts! (is-eq (get status dispute) DISPUTE_MEDIATION) ERR_INVALID_STATUS)
      (asserts! (<= resolution-type u3) ERR_INVALID_PARAMETERS)
      (asserts! (is-none (get-dispute-vote dispute-id tx-sender)) ERR_ALREADY_ACCEPTED)
      
      ;; Record vote
      (ok (map-set dispute-votes { dispute-id: dispute-id, voter: tx-sender }
        {
          resolution-type: resolution-type,
          voted-at: stacks-block-height,
          weight: u1
        }
      ))
    )
    ERR_DISPUTE_NOT_FOUND
  )
)

;; Admin functions
(define-public (set-quick-resolution-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (ok (var-set quick-resolution-fee new-fee))
  )
)

(define-public (set-cooling-period (new-period uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (ok (var-set cooling-period new-period))
  )
)

(define-public (set-auto-resolution-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (ok (var-set auto-resolution-threshold new-threshold))
  )
)

(define-public (withdraw-fees (amount uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (try! (as-contract (stx-transfer? amount tx-sender CONTRACT_OWNER)))
    (ok true)
  )
)