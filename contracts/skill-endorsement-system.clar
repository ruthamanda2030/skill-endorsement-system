;; Skill Endorsement System
;; A blockchain platform where verified professionals earn tokens through peer skill endorsements

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-insufficient-balance (err u105))
(define-constant err-endorser-inactive (err u106))
(define-constant err-cannot-endorse-self (err u107))
(define-constant err-duplicate-endorsement (err u108))
(define-constant err-cooldown-active (err u109))
(define-constant err-invalid-skill (err u110))
(define-constant err-skill-not-in-profile (err u111))

;; Cooldown period between endorsements (in blocks)
(define-constant endorsement-cooldown u144) ;; ~24 hours

;; Data Variables
(define-data-var total-professionals uint u0)
(define-data-var total-endorsers uint u0)
(define-data-var total-skill-categories uint u0)
(define-data-var total-endorsements-given uint u0)
(define-data-var contract-initialized bool false)

;; Data Maps

;; Professional profiles
(define-map professionals
  principal
  {
    name: (string-ascii 100),
    total-endorsements: uint,
    reward-balance: uint,
    registration-block: uint,
    active: bool
  }
)

;; Professional skills mapping
(define-map professional-skills
  { professional: principal, skill-id: uint }
  {
    endorsement-count: uint,
    total-rewards-earned: uint,
    last-endorsed-block: uint
  }
)

;; Skill categories
(define-map skill-categories
  uint
  {
    name: (string-ascii 50),
    description: (string-ascii 200),
    reward-per-endorsement: uint,
    total-endorsements: uint,
    active: bool,
    created-block: uint
  }
)

;; Verified endorsers
(define-map endorsers
  principal
  {
    name: (string-ascii 100),
    domain-expertise: (string-ascii 100),
    total-endorsements-given: uint,
    reputation-score: uint,
    active: bool,
    registration-block: uint
  }
)

;; Endorsement records
(define-map endorsement-records
  { endorser: principal, professional: principal, skill-id: uint }
  {
    endorsed-at-block: uint,
    reward-amount: uint,
    verified: bool
  }
)

;; Cooldown tracking
(define-map endorsement-cooldowns
  { endorser: principal, professional: principal }
  uint
)

;; Read-only functions

(define-read-only (get-professional-info (professional principal))
  (map-get? professionals professional)
)

(define-read-only (get-professional-skill-stats (professional principal) (skill-id uint))
  (map-get? professional-skills { professional: professional, skill-id: skill-id })
)

(define-read-only (get-skill-category (skill-id uint))
  (map-get? skill-categories skill-id)
)

(define-read-only (get-endorser-info (endorser principal))
  (map-get? endorsers endorser)
)

(define-read-only (get-endorsement-record (endorser principal) (professional principal) (skill-id uint))
  (map-get? endorsement-records { endorser: endorser, professional: professional, skill-id: skill-id })
)

(define-read-only (check-cooldown (endorser principal) (professional principal))
  (let
    (
      (last-endorsement (default-to u0 (map-get? endorsement-cooldowns { endorser: endorser, professional: professional })))
      (current-block stacks-block-height)
    )
    (if (>= (- current-block last-endorsement) endorsement-cooldown)
      (ok true)
      (err (- endorsement-cooldown (- current-block last-endorsement)))
    )
  )
)

(define-read-only (get-total-stats)
  {
    total-professionals: (var-get total-professionals),
    total-endorsers: (var-get total-endorsers),
    total-skill-categories: (var-get total-skill-categories),
    total-endorsements: (var-get total-endorsements-given)
  }
)

(define-read-only (is-professional-registered (professional principal))
  (is-some (map-get? professionals professional))
)

(define-read-only (is-endorser-active (endorser principal))
  (match (map-get? endorsers endorser)
    endorser-data (get active endorser-data)
    false
  )
)

(define-read-only (has-skill-in-profile (professional principal) (skill-id uint))
  (is-some (map-get? professional-skills { professional: professional, skill-id: skill-id }))
)

(define-read-only (calculate-reputation-score (endorser principal))
  (match (map-get? endorsers endorser)
    endorser-data
      (let
        (
          (endorsements (get total-endorsements-given endorser-data))
          (base-score (/ (* endorsements u10) u1))
        )
        (ok base-score)
      )
    err-not-found
  )
)

;; Public functions

(define-public (initialize-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (var-get contract-initialized)) err-already-exists)
    (var-set contract-initialized true)
    (ok true)
  )
)

(define-public (add-skill-category (name (string-ascii 50)) (description (string-ascii 200)) (reward-amount uint))
  (let
    (
      (new-skill-id (+ (var-get total-skill-categories) u1))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> reward-amount u0) err-invalid-amount)
    (map-set skill-categories new-skill-id
      {
        name: name,
        description: description,
        reward-per-endorsement: reward-amount,
        total-endorsements: u0,
        active: true,
        created-block: stacks-block-height
      }
    )
    (var-set total-skill-categories new-skill-id)
    (ok new-skill-id)
  )
)

(define-public (update-skill-reward (skill-id uint) (new-reward uint))
  (let
    (
      (skill-data (unwrap! (map-get? skill-categories skill-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-reward u0) err-invalid-amount)
    (map-set skill-categories skill-id
      (merge skill-data { reward-per-endorsement: new-reward })
    )
    (ok true)
  )
)

(define-public (toggle-skill-status (skill-id uint))
  (let
    (
      (skill-data (unwrap! (map-get? skill-categories skill-id) err-not-found))
      (current-status (get active skill-data))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set skill-categories skill-id
      (merge skill-data { active: (not current-status) })
    )
    (ok (not current-status))
  )
)

(define-public (register-professional (name (string-ascii 100)))
  (begin
    (asserts! (is-none (map-get? professionals tx-sender)) err-already-exists)
    (map-set professionals tx-sender
      {
        name: name,
        total-endorsements: u0,
        reward-balance: u0,
        registration-block: stacks-block-height,
        active: true
      }
    )
    (var-set total-professionals (+ (var-get total-professionals) u1))
    (ok true)
  )
)

(define-public (add-skill-to-profile (skill-id uint))
  (let
    (
      (professional-data (unwrap! (map-get? professionals tx-sender) err-not-found))
      (skill-data (unwrap! (map-get? skill-categories skill-id) err-invalid-skill))
    )
    (asserts! (get active skill-data) err-invalid-skill)
    (asserts! (is-none (map-get? professional-skills { professional: tx-sender, skill-id: skill-id })) err-already-exists)
    (map-set professional-skills { professional: tx-sender, skill-id: skill-id }
      {
        endorsement-count: u0,
        total-rewards-earned: u0,
        last-endorsed-block: u0
      }
    )
    (ok true)
  )
)

(define-public (register-endorser (name (string-ascii 100)) (domain (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? endorsers tx-sender)) err-already-exists)
    (map-set endorsers tx-sender
      {
        name: name,
        domain-expertise: domain,
        total-endorsements-given: u0,
        reputation-score: u0,
        active: true,
        registration-block: stacks-block-height
      }
    )
    (var-set total-endorsers (+ (var-get total-endorsers) u1))
    (ok true)
  )
)

(define-public (approve-endorser (endorser principal) (name (string-ascii 100)) (domain (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? endorsers endorser)) err-already-exists)
    (map-set endorsers endorser
      {
        name: name,
        domain-expertise: domain,
        total-endorsements-given: u0,
        reputation-score: u0,
        active: true,
        registration-block: stacks-block-height
      }
    )
    (var-set total-endorsers (+ (var-get total-endorsers) u1))
    (ok true)
  )
)

(define-public (toggle-endorser-status (endorser principal))
  (let
    (
      (endorser-data (unwrap! (map-get? endorsers endorser) err-not-found))
      (current-status (get active endorser-data))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set endorsers endorser
      (merge endorser-data { active: (not current-status) })
    )
    (ok (not current-status))
  )
)

(define-public (endorse-skill (professional principal) (skill-id uint))
  (let
    (
      (endorser-data (unwrap! (map-get? endorsers tx-sender) err-unauthorized))
      (professional-data (unwrap! (map-get? professionals professional) err-not-found))
      (skill-data (unwrap! (map-get? skill-categories skill-id) err-invalid-skill))
      (professional-skill-data (unwrap! (map-get? professional-skills { professional: professional, skill-id: skill-id }) err-skill-not-in-profile))
      (reward-amount (get reward-per-endorsement skill-data))
    )
    (asserts! (get active endorser-data) err-endorser-inactive)
    (asserts! (get active skill-data) err-invalid-skill)
    (asserts! (not (is-eq tx-sender professional)) err-cannot-endorse-self)
    (asserts! (is-none (map-get? endorsement-records { endorser: tx-sender, professional: professional, skill-id: skill-id })) err-duplicate-endorsement)
    (asserts! (is-ok (check-cooldown tx-sender professional)) err-cooldown-active)
    
    ;; Record the endorsement
    (map-set endorsement-records { endorser: tx-sender, professional: professional, skill-id: skill-id }
      {
        endorsed-at-block: stacks-block-height,
        reward-amount: reward-amount,
        verified: true
      }
    )
    
    ;; Update cooldown
    (map-set endorsement-cooldowns { endorser: tx-sender, professional: professional } stacks-block-height)
    
    ;; Update professional skill stats
    (map-set professional-skills { professional: professional, skill-id: skill-id }
      (merge professional-skill-data
        {
          endorsement-count: (+ (get endorsement-count professional-skill-data) u1),
          total-rewards-earned: (+ (get total-rewards-earned professional-skill-data) reward-amount),
          last-endorsed-block: stacks-block-height
        }
      )
    )
    
    ;; Update professional profile
    (map-set professionals professional
      (merge professional-data
        {
          total-endorsements: (+ (get total-endorsements professional-data) u1),
          reward-balance: (+ (get reward-balance professional-data) reward-amount)
        }
      )
    )
    
    ;; Update endorser stats
    (map-set endorsers tx-sender
      (merge endorser-data
        {
          total-endorsements-given: (+ (get total-endorsements-given endorser-data) u1),
          reputation-score: (+ (get reputation-score endorser-data) u10)
        }
      )
    )
    
    ;; Update skill category stats
    (map-set skill-categories skill-id
      (merge skill-data
        {
          total-endorsements: (+ (get total-endorsements skill-data) u1)
        }
      )
    )
    
    ;; Update global stats
    (var-set total-endorsements-given (+ (var-get total-endorsements-given) u1))
    
    (ok reward-amount)
  )
)

(define-public (batch-endorse (professional principal) (skill-ids (list 10 uint)))
  (let
    (
      (endorser-data (unwrap! (map-get? endorsers tx-sender) err-unauthorized))
    )
    (asserts! (get active endorser-data) err-endorser-inactive)
    (ok (map batch-endorse-helper skill-ids))
  )
)

(define-private (batch-endorse-helper (skill-id uint))
  skill-id
)

(define-public (withdraw-rewards)
  (let
    (
      (professional-data (unwrap! (map-get? professionals tx-sender) err-not-found))
      (balance (get reward-balance professional-data))
    )
    (asserts! (> balance u0) err-insufficient-balance)
    (map-set professionals tx-sender
      (merge professional-data { reward-balance: u0 })
    )
    (ok balance)
  )
)

(define-public (update-professional-status (status bool))
  (let
    (
      (professional-data (unwrap! (map-get? professionals tx-sender) err-not-found))
    )
    (map-set professionals tx-sender
      (merge professional-data { active: status })
    )
    (ok status)
  )
)

(define-public (remove-skill-from-profile (skill-id uint))
  (let
    (
      (professional-skill-data (unwrap! (map-get? professional-skills { professional: tx-sender, skill-id: skill-id }) err-not-found))
    )
    (map-delete professional-skills { professional: tx-sender, skill-id: skill-id })
    (ok true)
  )
)

;; Admin emergency functions

(define-public (emergency-pause-professional (professional principal))
  (let
    (
      (professional-data (unwrap! (map-get? professionals professional) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set professionals professional
      (merge professional-data { active: false })
    )
    (ok true)
  )
)

(define-public (reset-cooldown (endorser principal) (professional principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-delete endorsement-cooldowns { endorser: endorser, professional: professional })
    (ok true)
  )
)

;; title: skill-endorsement-system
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

