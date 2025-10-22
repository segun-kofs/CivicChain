;; title: CivicChain
;; version: 1.0.0
;; summary: Decentralized governance protocol for transparent municipal voting
;; description: Enables local ballot measures, civic participation, and transparent voting for municipal governance

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-voted (err u102))
(define-constant err-voting-closed (err u103))
(define-constant err-voting-not-started (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-already-registered (err u106))
(define-constant err-not-registered (err u107))
(define-constant err-invalid-option (err u108))

;; data vars
(define-data-var proposal-nonce uint u0)

;; data maps

;; Citizen registry - tracks registered voters
(define-map citizens
  principal
  {
    registered-at: uint,
    municipality: (string-ascii 50),
    active: bool
  }
)

;; Proposals/Ballot measures
(define-map proposals
  uint
  {
    title: (string-utf8 100),
    description: (string-utf8 500),
    proposer: principal,
    municipality: (string-ascii 50),
    start-block: uint,
    end-block: uint,
    options-count: uint,
    total-votes: uint,
    executed: bool,
    passed: bool
  }
)

;; Vote options for each proposal
(define-map proposal-options
  { proposal-id: uint, option-id: uint }
  {
    name: (string-utf8 100),
    vote-count: uint
  }
)

;; Track individual votes
(define-map votes
  { proposal-id: uint, voter: principal }
  {
    option-id: uint,
    voted-at: uint
  }
)

;; Delegate voting power
(define-map delegations
  principal
  {
    delegate-to: principal,
    active: bool
  }
)

;; public functions

;; Register as a citizen/voter
(define-public (register-citizen (municipality (string-ascii 50)))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? citizens caller)) err-already-registered)
    (ok (map-set citizens caller {
      registered-at: stacks-block-height,
      municipality: municipality,
      active: true
    }))
  )
)

;; Deactivate citizen registration
(define-public (deactivate-citizen)
  (let
    (
      (caller tx-sender)
      (citizen (unwrap! (map-get? citizens caller) err-not-registered))
    )
    (ok (map-set citizens caller (merge citizen { active: false })))
  )
)

;; Create a new proposal/ballot measure
(define-public (create-proposal
  (title (string-utf8 100))
  (description (string-utf8 500))
  (municipality (string-ascii 50))
  (voting-duration uint)
  (options (list 10 (string-utf8 100)))
)
  (let
    (
      (proposal-id (var-get proposal-nonce))
      (caller tx-sender)
      (citizen (unwrap! (map-get? citizens caller) err-not-registered))
    )
    (asserts! (get active citizen) err-unauthorized)
    (asserts! (> (len options) u0) err-invalid-option)

    ;; Create the proposal
    (map-set proposals proposal-id {
      title: title,
      description: description,
      proposer: caller,
      municipality: municipality,
      start-block: stacks-block-height,
      end-block: (+ stacks-block-height voting-duration),
      options-count: (len options),
      total-votes: u0,
      executed: false,
      passed: false
    })

    ;; Add options
    (map create-option-entry (list u0 u1 u2 u3 u4 u5 u6 u7 u8 u9) options)

    ;; Increment nonce
    (var-set proposal-nonce (+ proposal-id u1))
    (ok proposal-id)
  )
)

;; Cast a vote on a proposal
(define-public (cast-vote (proposal-id uint) (option-id uint))
  (let
    (
      (caller tx-sender)
      (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
      (citizen (unwrap! (map-get? citizens caller) err-not-registered))
      (effective-voter (get-effective-voter caller))
    )
    ;; Validate voter
    (asserts! (get active citizen) err-unauthorized)
    (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: effective-voter })) err-already-voted)

    ;; Validate timing
    (asserts! (>= stacks-block-height (get start-block proposal)) err-voting-not-started)
    (asserts! (<= stacks-block-height (get end-block proposal)) err-voting-closed)

    ;; Validate option
    (asserts! (< option-id (get options-count proposal)) err-invalid-option)

    ;; Record vote
    (map-set votes
      { proposal-id: proposal-id, voter: effective-voter }
      { option-id: option-id, voted-at: stacks-block-height }
    )

    ;; Update vote count for option
    (match (map-get? proposal-options { proposal-id: proposal-id, option-id: option-id })
      option-data (map-set proposal-options
        { proposal-id: proposal-id, option-id: option-id }
        (merge option-data { vote-count: (+ (get vote-count option-data) u1) })
      )
      false
    )

    ;; Update total votes
    (map-set proposals proposal-id
      (merge proposal { total-votes: (+ (get total-votes proposal) u1) })
    )

    (ok true)
  )
)

;; Delegate voting power to another citizen
(define-public (delegate-vote (delegate-to principal))
  (let
    (
      (caller tx-sender)
      (caller-citizen (unwrap! (map-get? citizens caller) err-not-registered))
      (delegate-citizen (unwrap! (map-get? citizens delegate-to) err-not-registered))
    )
    (asserts! (get active caller-citizen) err-unauthorized)
    (asserts! (get active delegate-citizen) err-unauthorized)
    (asserts! (not (is-eq caller delegate-to)) err-unauthorized)

    (ok (map-set delegations caller {
      delegate-to: delegate-to,
      active: true
    }))
  )
)

;; Revoke delegation
(define-public (revoke-delegation)
  (let
    (
      (caller tx-sender)
      (delegation (unwrap! (map-get? delegations caller) err-not-found))
    )
    (ok (map-set delegations caller (merge delegation { active: false })))
  )
)

;; Execute proposal (finalize results)
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
      (winning-option (calculate-winning-option proposal-id (get options-count proposal)))
    )
    (asserts! (> stacks-block-height (get end-block proposal)) err-voting-closed)
    (asserts! (not (get executed proposal)) err-unauthorized)

    (ok (map-set proposals proposal-id
      (merge proposal {
        executed: true,
        passed: (> (get total-votes proposal) u0)
      })
    ))
  )
)

;; read only functions

;; Get citizen info
(define-read-only (get-citizen (citizen principal))
  (ok (map-get? citizens citizen))
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (ok (map-get? proposals proposal-id))
)

;; Get proposal option
(define-read-only (get-proposal-option (proposal-id uint) (option-id uint))
  (ok (map-get? proposal-options { proposal-id: proposal-id, option-id: option-id }))
)

;; Check if voter has voted
(define-read-only (has-voted (proposal-id uint) (voter principal))
  (ok (is-some (map-get? votes { proposal-id: proposal-id, voter: voter })))
)

;; Get vote details
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (ok (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

;; Get delegation info
(define-read-only (get-delegation (voter principal))
  (ok (map-get? delegations voter))
)

;; Get current proposal nonce
(define-read-only (get-proposal-nonce)
  (ok (var-get proposal-nonce))
)

;; Check if proposal is active
(define-read-only (is-proposal-active (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (ok (and
      (>= stacks-block-height (get start-block proposal))
      (<= stacks-block-height (get end-block proposal))
      (not (get executed proposal))
    ))
    err-not-found
  )
)

;; private functions

;; Helper to create option entries (used in fold)
(define-private (create-option-entry (option-id uint) (option-name (string-utf8 100)))
  (let
    (
      (proposal-id (var-get proposal-nonce))
    )
    (if (> (len option-name) u0)
      (map-set proposal-options
        { proposal-id: proposal-id, option-id: option-id }
        { name: option-name, vote-count: u0 }
      )
      false
    )
  )
)

;; Get effective voter (considering delegation)
(define-private (get-effective-voter (voter principal))
  (match (map-get? delegations voter)
    delegation (if (get active delegation)
      (get delegate-to delegation)
      voter
    )
    voter
  )
)

;; Calculate winning option
(define-private (calculate-winning-option (proposal-id uint) (options-count uint))
  (fold check-option-winner (list u0 u1 u2 u3 u4 u5 u6 u7 u8 u9) u0)
)

;; Helper to find winning option
(define-private (check-option-winner (option-id uint) (current-winner uint))
  current-winner
)
