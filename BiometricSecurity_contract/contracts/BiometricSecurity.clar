;; title: BiometricSecurity
;; version: 1.0.0
;; summary: Smart contract for biometric authentication and identity verification
;; description: This contract manages biometric data hashes, identity verification status,
;;              and authentication events for secure identity management on Stacks blockchain

;; traits
;;

;; token definitions
;;

;; constants
(define-constant ERR_UNAUTHORIZED (err u401))
(define-constant ERR_NOT_FOUND (err u404))
(define-constant ERR_ALREADY_EXISTS (err u409))
(define-constant ERR_INVALID_BIOMETRIC (err u400))
(define-constant ERR_VERIFICATION_FAILED (err u403))

(define-constant CONTRACT_OWNER tx-sender)

;; data vars
(define-data-var total-registered-users uint u0)
(define-data-var total-verifications uint u0)
(define-data-var contract-paused bool false)

;; data maps
;; Store biometric hash and metadata for each user
(define-map user-biometrics
  { user: principal }
  {
    biometric-hash: (buff 64),
    verification-level: uint,
    registered-at: uint,
    last-verified: uint,
    is-active: bool
  }
)

;; Store verification attempts and results
(define-map verification-log
  { user: principal, attempt-id: uint }
  {
    timestamp: uint,
    success: bool,
    verification-type: (string-ascii 32),
    risk-score: uint
  }
)

;; Store authorized verifiers (could be institutions, apps, etc.)
(define-map authorized-verifiers
  { verifier: principal }
  {
    name: (string-ascii 64),
    verification-level: uint,
    is-active: bool,
    registered-at: uint
  }
)

;; Counter for verification attempts
(define-map user-attempt-counters
  { user: principal }
  { counter: uint }
)

;; public functions

;; Register biometric data for a user
(define-public (register-biometric (biometric-hash (buff 64)) (verification-level uint))
  (let (
    (user tx-sender)
    (current-block-height block-height)
  )
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (> (len biometric-hash) u0) ERR_INVALID_BIOMETRIC)
    (asserts! (<= verification-level u5) ERR_INVALID_BIOMETRIC)

    ;; Check if user already exists
    (asserts! (is-none (map-get? user-biometrics { user: user })) ERR_ALREADY_EXISTS)

    ;; Store biometric data
    (map-set user-biometrics
      { user: user }
      {
        biometric-hash: biometric-hash,
        verification-level: verification-level,
        registered-at: current-block-height,
        last-verified: current-block-height,
        is-active: true
      }
    )

    ;; Initialize attempt counter
    (map-set user-attempt-counters { user: user } { counter: u0 })

    ;; Increment total registered users
    (var-set total-registered-users (+ (var-get total-registered-users) u1))

    (ok true)
  )
)

;; Verify biometric data
(define-public (verify-biometric (user principal) (provided-hash (buff 64)) (verification-type (string-ascii 32)))
  (let (
    (user-data (unwrap! (map-get? user-biometrics { user: user }) ERR_NOT_FOUND))
    (current-attempt (get-next-attempt-id user))
    (is-valid (is-eq (get biometric-hash user-data) provided-hash))
    (risk-score (calculate-risk-score user provided-hash))
  )
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (get is-active user-data) ERR_UNAUTHORIZED)
    (asserts! (> (len provided-hash) u0) ERR_INVALID_BIOMETRIC)

    ;; Log verification attempt
    (map-set verification-log
      { user: user, attempt-id: current-attempt }
      {
        timestamp: block-height,
        success: is-valid,
        verification-type: verification-type,
        risk-score: risk-score
      }
    )

    ;; Update attempt counter
    (map-set user-attempt-counters { user: user } { counter: current-attempt })

    (if is-valid
      (begin
        ;; Update last verified timestamp
        (map-set user-biometrics
          { user: user }
          (merge user-data { last-verified: block-height })
        )
        ;; Increment total verifications
        (var-set total-verifications (+ (var-get total-verifications) u1))
        (ok { verified: true, risk-score: risk-score })
      )
      ERR_VERIFICATION_FAILED
    )
  )
)

;; Register an authorized verifier
(define-public (register-verifier (verifier principal) (name (string-ascii 64)) (verification-level uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (<= verification-level u5) ERR_INVALID_BIOMETRIC)

    (map-set authorized-verifiers
      { verifier: verifier }
      {
        name: name,
        verification-level: verification-level,
        is-active: true,
        registered-at: block-height
      }
    )

    (ok true)
  )
)

;; Update biometric data (only by user)
(define-public (update-biometric (new-biometric-hash (buff 64)))
  (let (
    (user tx-sender)
    (existing-data (unwrap! (map-get? user-biometrics { user: user }) ERR_NOT_FOUND))
  )
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (> (len new-biometric-hash) u0) ERR_INVALID_BIOMETRIC)

    (map-set user-biometrics
      { user: user }
      (merge existing-data {
        biometric-hash: new-biometric-hash,
        last-verified: block-height
      })
    )

    (ok true)
  )
)

;; Deactivate user account
(define-public (deactivate-user (user principal))
  (let (
    (user-data (unwrap! (map-get? user-biometrics { user: user }) ERR_NOT_FOUND))
  )
    (asserts! (or (is-eq tx-sender user) (is-eq tx-sender CONTRACT_OWNER)) ERR_UNAUTHORIZED)

    (map-set user-biometrics
      { user: user }
      (merge user-data { is-active: false })
    )

    (ok true)
  )
)

;; Emergency pause contract (only owner)
(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set contract-paused true)
    (ok true)
  )
)

;; Resume contract (only owner)
(define-public (resume-contract)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set contract-paused false)
    (ok true)
  )
)

;; read only functions

;; Get user biometric info (without sensitive hash)
(define-read-only (get-user-info (user principal))
  (match (map-get? user-biometrics { user: user })
    user-data (some {
      verification-level: (get verification-level user-data),
      registered-at: (get registered-at user-data),
      last-verified: (get last-verified user-data),
      is-active: (get is-active user-data)
    })
    none
  )
)

;; Get verification history for a user
(define-read-only (get-verification-attempt (user principal) (attempt-id uint))
  (map-get? verification-log { user: user, attempt-id: attempt-id })
)

;; Get authorized verifier info
(define-read-only (get-verifier-info (verifier principal))
  (map-get? authorized-verifiers { verifier: verifier })
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  {
    total-users: (var-get total-registered-users),
    total-verifications: (var-get total-verifications),
    is-paused: (var-get contract-paused)
  }
)

;; Check if user is registered and active
(define-read-only (is-user-active (user principal))
  (match (map-get? user-biometrics { user: user })
    user-data (get is-active user-data)
    false
  )
)

;; Get next attempt ID for user
(define-read-only (get-next-attempt-id (user principal))
  (match (map-get? user-attempt-counters { user: user })
    counter-data (+ (get counter counter-data) u1)
    u1
  )
)

;; private functions

;; Calculate risk score based on various factors
(define-private (calculate-risk-score (user principal) (provided-hash (buff 64)))
  (let (
    (user-data (unwrap-panic (map-get? user-biometrics { user: user })))
    (time-since-last-verification (- block-height (get last-verified user-data)))
    (base-risk u10)
  )
    ;; Simple risk calculation - can be enhanced
    (if (> time-since-last-verification u1000)
      (+ base-risk u20)  ;; Higher risk if not verified recently
      base-risk
    )
  )
)