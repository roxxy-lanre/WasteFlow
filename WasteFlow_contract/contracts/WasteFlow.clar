;; title: WasteFlow
;; version: 1.0.0
;; summary: A core protocol that tokenizes recycling processes
;; description: Provides on-chain proof of circular economy metrics and material flow tracking

;; traits
;;

;; token definitions
;; Recycling Credit Token (fungible token representing recycling efforts)
(define-fungible-token recycling-credit)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-invalid-material (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-batch-not-found (err u104))
(define-constant err-already-verified (err u105))
(define-constant err-not-verified (err u106))
(define-constant err-insufficient-credits (err u107))

;; Material types supported by the protocol
(define-constant MATERIAL-PLASTIC u1)
(define-constant MATERIAL-GLASS u2)
(define-constant MATERIAL-METAL u3)
(define-constant MATERIAL-PAPER u4)
(define-constant MATERIAL-ORGANIC u5)

;; Credit multipliers per material type (base 100 = 1x)
(define-constant PLASTIC-MULTIPLIER u150)  ;; 1.5x credits
(define-constant GLASS-MULTIPLIER u120)    ;; 1.2x credits
(define-constant METAL-MULTIPLIER u200)    ;; 2.0x credits
(define-constant PAPER-MULTIPLIER u100)    ;; 1.0x credits
(define-constant ORGANIC-MULTIPLIER u80)   ;; 0.8x credits

;; data vars
(define-data-var batch-nonce uint u0)
(define-data-var total-recycled-weight uint u0)
(define-data-var protocol-active bool true)
(define-data-var verifier-count uint u0)

;; data maps
;; Track authorized verifiers (recycling facilities, auditors)
(define-map verifiers principal bool)

;; Track recycling batches
(define-map recycling-batches
  uint
  {
    recycler: principal,
    material-type: uint,
    weight-kg: uint,
    timestamp: uint,
    verified: bool,
    verifier: (optional principal),
    credits-issued: uint,
    metadata-uri: (optional (string-ascii 256))
  }
)

;; Track user recycling statistics
(define-map user-stats
  principal
  {
    total-batches: uint,
    total-weight: uint,
    total-credits-earned: uint,
    last-activity: uint
  }
)

;; Track material type statistics
(define-map material-stats
  uint
  {
    total-weight: uint,
    total-batches: uint,
    total-credits: uint
  }
)

;; public functions

;; Initialize or update verifier status
(define-public (set-verifier (verifier principal) (authorized bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (if authorized
      (begin
        (if (is-none (map-get? verifiers verifier))
          (var-set verifier-count (+ (var-get verifier-count) u1))
          true
        )
        (ok (map-set verifiers verifier true))
      )
      (begin
        (if (is-some (map-get? verifiers verifier))
          (var-set verifier-count (- (var-get verifier-count) u1))
          true
        )
        (ok (map-delete verifiers verifier))
      )
    )
  )
)

;; Toggle protocol active status
(define-public (set-protocol-status (active bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (var-set protocol-active active))
  )
)

;; Submit a new recycling batch
(define-public (submit-batch (material-type uint) (weight-kg uint) (metadata-uri (optional (string-ascii 256))))
  (let
    (
      (batch-id (+ (var-get batch-nonce) u1))
      (current-time stacks-block-height)
    )
    (asserts! (var-get protocol-active) err-not-authorized)
    (asserts! (> weight-kg u0) err-invalid-amount)
    (asserts! (is-valid-material material-type) err-invalid-material)

    ;; Create batch record
    (map-set recycling-batches batch-id {
      recycler: tx-sender,
      material-type: material-type,
      weight-kg: weight-kg,
      timestamp: current-time,
      verified: false,
      verifier: none,
      credits-issued: u0,
      metadata-uri: metadata-uri
    })

    ;; Update batch nonce
    (var-set batch-nonce batch-id)

    ;; Update user stats
    (update-user-stats tx-sender weight-kg u0 current-time)

    (ok batch-id)
  )
)

;; Verify a recycling batch (only authorized verifiers)
(define-public (verify-batch (batch-id uint))
  (let
    (
      (batch (unwrap! (map-get? recycling-batches batch-id) err-batch-not-found))
      (credits (calculate-credits (get material-type batch) (get weight-kg batch)))
    )
    (asserts! (is-verifier tx-sender) err-not-authorized)
    (asserts! (not (get verified batch)) err-already-verified)

    ;; Update batch as verified
    (map-set recycling-batches batch-id
      (merge batch {
        verified: true,
        verifier: (some tx-sender),
        credits-issued: credits
      })
    )

    ;; Mint recycling credits to the recycler
    (try! (ft-mint? recycling-credit credits (get recycler batch)))

    ;; Update statistics
    (var-set total-recycled-weight (+ (var-get total-recycled-weight) (get weight-kg batch)))
    (update-user-stats (get recycler batch) u0 credits (get timestamp batch))
    (update-material-stats (get material-type batch) (get weight-kg batch) credits)

    (ok credits)
  )
)

;; Transfer recycling credits
(define-public (transfer (amount uint) (sender principal) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender sender) err-not-authorized)
    (ft-transfer? recycling-credit amount sender recipient)
  )
)

;; Burn recycling credits (for redemption or offset purposes)
(define-public (burn (amount uint))
  (begin
    (asserts! (>= (ft-get-balance recycling-credit tx-sender) amount) err-insufficient-credits)
    (ft-burn? recycling-credit amount tx-sender)
  )
)

;; read only functions

;; Check if an address is an authorized verifier
(define-read-only (is-verifier (address principal))
  (default-to false (map-get? verifiers address))
)

;; Get batch details
(define-read-only (get-batch (batch-id uint))
  (map-get? recycling-batches batch-id)
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (map-get? user-stats user)
)

;; Get material statistics
(define-read-only (get-material-stats (material-type uint))
  (map-get? material-stats material-type)
)

;; Get recycling credit balance
(define-read-only (get-credit-balance (account principal))
  (ok (ft-get-balance recycling-credit account))
)

;; Get total supply of recycling credits
(define-read-only (get-total-credits)
  (ok (ft-get-supply recycling-credit))
)

;; Get protocol statistics
(define-read-only (get-protocol-stats)
  (ok {
    total-batches: (var-get batch-nonce),
    total-recycled-weight: (var-get total-recycled-weight),
    total-credits-issued: (ft-get-supply recycling-credit),
    verifier-count: (var-get verifier-count),
    protocol-active: (var-get protocol-active)
  })
)

;; Get the contract owner
(define-read-only (get-contract-owner)
  (ok contract-owner)
)

;; Validate material type
(define-read-only (is-valid-material (material-type uint))
  (or
    (is-eq material-type MATERIAL-PLASTIC)
    (or
      (is-eq material-type MATERIAL-GLASS)
      (or
        (is-eq material-type MATERIAL-METAL)
        (or
          (is-eq material-type MATERIAL-PAPER)
          (is-eq material-type MATERIAL-ORGANIC)
        )
      )
    )
  )
)

;; Calculate credits based on material type and weight
(define-read-only (calculate-credits (material-type uint) (weight-kg uint))
  (let
    (
      (multiplier (get-material-multiplier material-type))
      ;; Base calculation: 1 kg = 10 credits, then apply multiplier
      (base-credits (* weight-kg u10))
    )
    (/ (* base-credits multiplier) u100)
  )
)

;; private functions

;; Get material multiplier
(define-private (get-material-multiplier (material-type uint))
  (if (is-eq material-type MATERIAL-PLASTIC)
    PLASTIC-MULTIPLIER
    (if (is-eq material-type MATERIAL-GLASS)
      GLASS-MULTIPLIER
      (if (is-eq material-type MATERIAL-METAL)
        METAL-MULTIPLIER
        (if (is-eq material-type MATERIAL-PAPER)
          PAPER-MULTIPLIER
          ORGANIC-MULTIPLIER
        )
      )
    )
  )
)

;; Update user statistics
(define-private (update-user-stats (user principal) (weight uint) (credits uint) (timestamp uint))
  (let
    (
      (current-stats (default-to
        { total-batches: u0, total-weight: u0, total-credits-earned: u0, last-activity: u0 }
        (map-get? user-stats user)
      ))
    )
    (map-set user-stats user {
      total-batches: (if (> weight u0) (+ (get total-batches current-stats) u1) (get total-batches current-stats)),
      total-weight: (+ (get total-weight current-stats) weight),
      total-credits-earned: (+ (get total-credits-earned current-stats) credits),
      last-activity: timestamp
    })
  )
)

;; Update material statistics
(define-private (update-material-stats (material-type uint) (weight uint) (credits uint))
  (let
    (
      (current-stats (default-to
        { total-weight: u0, total-batches: u0, total-credits: u0 }
        (map-get? material-stats material-type)
      ))
    )
    (map-set material-stats material-type {
      total-weight: (+ (get total-weight current-stats) weight),
      total-batches: (+ (get total-batches current-stats) u1),
      total-credits: (+ (get total-credits current-stats) credits)
    })
  )
)
