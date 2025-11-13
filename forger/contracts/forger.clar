;; title: Nexus Forge
;; version: 1.0.0
;; summary: A decentralized consensus protocol for weighted governance and resource allocation
;; description: Nexus Forge implements a sophisticated voting mechanism that allows stakeholders
;;              to participate in governance decisions with weighted voting power based on their
;;              commitment level and historical participation metrics.

;; traits
(define-trait governance-participant
  (
    (get-voting-power (principal) (response uint uint))
    (cast-vote (uint bool) (response bool uint))
  )
)

;; token definitions
(define-fungible-token nexus-token)
(define-non-fungible-token governance-badge uint)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-invalid-proposal (err u102))
(define-constant err-already-voted (err u103))
(define-constant err-proposal-closed (err u104))
(define-constant err-insufficient-power (err u105))
(define-constant err-invalid-parameters (err u106))

(define-constant minimum-threshold u1000)
(define-constant quorum-percentage u40)
(define-constant voting-duration u1440) ;; blocks (~10 days)

;; data vars
(define-data-var proposal-nonce uint u0)
(define-data-var total-staked-power uint u0)
(define-data-var protocol-active bool true)
(define-data-var emergency-pause bool false)

;; data maps
(define-map proposals
  uint
  {
    initiator: principal,
    title: (string-ascii 256),
    description: (string-utf8 1024),
    votes-for: uint,
    votes-against: uint,
    start-height: uint,
    end-height: uint,
    executed: bool,
    status: (string-ascii 20)
  }
)

(define-map participant-stakes
  principal
  {
    staked-amount: uint,
    voting-power: uint,
    participation-count: uint,
    last-activity: uint,
    reputation-score: uint
  }
)

(define-map vote-records
  { proposal-id: uint, voter: principal }
  {
    vote-choice: bool,
    vote-weight: uint,
    timestamp: uint
  }
)

(define-map delegation-registry
  principal
  {
    delegate: principal,
    delegated-power: uint,
    active: bool
  }
)

;; public functions

(define-public (initialize-participant (initial-stake uint))
  (let
    (
      (caller tx-sender)
      (current-height block-height)
    )
    (asserts! (>= initial-stake minimum-threshold) err-insufficient-power)
    (try! (ft-mint? nexus-token initial-stake caller))
    (map-set participant-stakes
      caller
      {
        staked-amount: initial-stake,
        voting-power: (calculate-voting-power initial-stake u0),
        participation-count: u0,
        last-activity: current-height,
        reputation-score: u100
      }
    )
    (var-set total-staked-power (+ (var-get total-staked-power) initial-stake))
    (ok true)
  )
)

(define-public (create-proposal (title (string-ascii 256)) (description (string-utf8 1024)))
  (let
    (
      (proposal-id (+ (var-get proposal-nonce) u1))
      (caller tx-sender)
      (current-height block-height)
      (participant-data (unwrap! (map-get? participant-stakes caller) err-not-authorized))
    )
    (asserts! (var-get protocol-active) err-not-authorized)
    (asserts! (not (var-get emergency-pause)) err-not-authorized)
    (asserts! (>= (get voting-power participant-data) minimum-threshold) err-insufficient-power)
    
    (map-set proposals
      proposal-id
      {
        initiator: caller,
        title: title,
        description: description,
        votes-for: u0,
        votes-against: u0,
        start-height: current-height,
        end-height: (+ current-height voting-duration),
        executed: false,
        status: "active"
      }
    )
    (var-set proposal-nonce proposal-id)
    (ok proposal-id)
  )
)

(define-public (cast-ballot (proposal-id uint) (vote-affirmative bool))
  (let
    (
      (caller tx-sender)
      (proposal-data (unwrap! (map-get? proposals proposal-id) err-invalid-proposal))
      (participant-data (unwrap! (map-get? participant-stakes caller) err-not-authorized))
      (current-height block-height)
      (voter-power (get voting-power participant-data))
    )
    (asserts! (< current-height (get end-height proposal-data)) err-proposal-closed)
    (asserts! (is-none (map-get? vote-records { proposal-id: proposal-id, voter: caller })) err-already-voted)
    (asserts! (> voter-power u0) err-insufficient-power)
    
    (map-set vote-records
      { proposal-id: proposal-id, voter: caller }
      {
        vote-choice: vote-affirmative,
        vote-weight: voter-power,
        timestamp: current-height
      }
    )
    
    (map-set proposals
      proposal-id
      (merge proposal-data {
        votes-for: (if vote-affirmative (+ (get votes-for proposal-data) voter-power) (get votes-for proposal-data)),
        votes-against: (if vote-affirmative (get votes-against proposal-data) (+ (get votes-against proposal-data) voter-power))
      })
    )
    
    (map-set participant-stakes
      caller
      (merge participant-data {
        participation-count: (+ (get participation-count participant-data) u1),
        last-activity: current-height,
        reputation-score: (+ (get reputation-score participant-data) u10)
      })
    )
    
    (ok true)
  )
)

(define-public (finalize-proposal (proposal-id uint))
  (let
    (
      (proposal-data (unwrap! (map-get? proposals proposal-id) err-invalid-proposal))
      (current-height block-height)
      (total-votes (+ (get votes-for proposal-data) (get votes-against proposal-data)))
      (quorum-met (>= (* total-votes u100) (* (var-get total-staked-power) quorum-percentage)))
      (proposal-passed (> (get votes-for proposal-data) (get votes-against proposal-data)))
    )
    (asserts! (>= current-height (get end-height proposal-data)) err-proposal-closed)
    (asserts! (not (get executed proposal-data)) err-invalid-proposal)
    
    (map-set proposals
      proposal-id
      (merge proposal-data {
        executed: true,
        status: (if (and quorum-met proposal-passed) "approved" "rejected")
      })
    )
    
    (ok (and quorum-met proposal-passed))
  )
)

(define-public (delegate-voting-power (delegate principal) (power-amount uint))
  (let
    (
      (caller tx-sender)
      (participant-data (unwrap! (map-get? participant-stakes caller) err-not-authorized))
    )
    (asserts! (not (is-eq caller delegate)) err-invalid-parameters)
    (asserts! (<= power-amount (get voting-power participant-data)) err-insufficient-power)
    
    (map-set delegation-registry
      caller
      {
        delegate: delegate,
        delegated-power: power-amount,
        active: true
      }
    )
    (ok true)
  )
)

(define-public (increase-stake (additional-amount uint))
  (let
    (
      (caller tx-sender)
      (participant-data (unwrap! (map-get? participant-stakes caller) err-not-authorized))
      (new-stake (+ (get staked-amount participant-data) additional-amount))
      (new-power (calculate-voting-power new-stake (get participation-count participant-data)))
    )
    (try! (ft-mint? nexus-token additional-amount caller))
    (map-set participant-stakes
      caller
      (merge participant-data {
        staked-amount: new-stake,
        voting-power: new-power,
        last-activity: block-height
      })
    )
    (var-set total-staked-power (+ (var-get total-staked-power) additional-amount))
    (ok true)
  )
)

(define-public (emergency-shutdown)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set emergency-pause true)
    (var-set protocol-active false)
    (ok true)
  )
)

;; read only functions

(define-read-only (get-proposal-details (proposal-id uint))
  (map-get? proposals proposal-id)
)

(define-read-only (get-participant-info (participant principal))
  (map-get? participant-stakes participant)
)

(define-read-only (get-vote-record (proposal-id uint) (voter principal))
  (map-get? vote-records { proposal-id: proposal-id, voter: voter })
)

(define-read-only (get-delegation-info (participant principal))
  (map-get? delegation-registry participant)
)

(define-read-only (calculate-quorum-status (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal-data
      (let
        (
          (total-votes (+ (get votes-for proposal-data) (get votes-against proposal-data)))
          (required-quorum (* (var-get total-staked-power) quorum-percentage))
        )
        (ok {
          current-votes: total-votes,
          required-votes: (/ required-quorum u100),
          quorum-met: (>= (* total-votes u100) required-quorum)
        })
      )
    (err err-invalid-proposal)
  )
)

(define-read-only (get-protocol-status)
  (ok {
    active: (var-get protocol-active),
    emergency-pause: (var-get emergency-pause),
    total-staked: (var-get total-staked-power),
    proposal-count: (var-get proposal-nonce)
  })
)

(define-read-only (get-effective-voting-power (participant principal))
  (match (map-get? participant-stakes participant)
    participant-data
      (match (map-get? delegation-registry participant)
        delegation-data
          (if (get active delegation-data)
            (ok (- (get voting-power participant-data) (get delegated-power delegation-data)))
            (ok (get voting-power participant-data))
          )
        (ok (get voting-power participant-data))
      )
    (err err-not-authorized)
  )
)

;; private functions

(define-private (calculate-voting-power (stake-amount uint) (participation-count uint))
  (let
    (
      (base-power stake-amount)
      (participation-bonus (* participation-count u5))
    )
    (+ base-power participation-bonus)
  )
)

(define-private (is-proposal-active (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal-data
      (and
        (< block-height (get end-height proposal-data))
        (not (get executed proposal-data))
      )
    false
  )
)

(define-private (calculate-reputation-multiplier (reputation-score uint))
  (if (>= reputation-score u500)
    u150
    (if (>= reputation-score u250)
      u125
      u100
    )
  )
)