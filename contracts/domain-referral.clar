(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u400))
(define-constant err-not-found (err u401))
(define-constant err-code-exists (err u402))
(define-constant err-self-referral (err u403))
(define-constant err-insufficient-balance (err u404))

(define-data-var referral-percentage uint u1000)
(define-data-var total-rewards-distributed uint u0)

(define-map referral-codes
  { code: (string-ascii 32) }
  {
    owner: principal,
    total-referrals: uint,
    total-earned: uint,
    created-at: uint,
    active: bool
  }
)

(define-map user-referral-code
  { user: principal }
  { code: (string-ascii 32) }
)

(define-map referral-usage
  { referrer: principal, referee: principal }
  { used-at: uint, reward-amount: uint }
)

(define-read-only (get-referral-code-info (code (string-ascii 32)))
  (map-get? referral-codes { code: code })
)

(define-read-only (get-user-code (user principal))
  (map-get? user-referral-code { user: user })
)

(define-read-only (calculate-referral-reward (registration-amount uint))
  (/ (* registration-amount (var-get referral-percentage)) u10000)
)

(define-read-only (get-total-rewards-distributed)
  (var-get total-rewards-distributed)
)

(define-public (create-referral-code (code (string-ascii 32)))
  (begin
    (asserts! (is-none (get-referral-code-info code)) err-code-exists)
    (map-set referral-codes
      { code: code }
      {
        owner: tx-sender,
        total-referrals: u0,
        total-earned: u0,
        created-at: stacks-block-height,
        active: true
      }
    )
    (map-set user-referral-code
      { user: tx-sender }
      { code: code }
    )
    (ok true)
  )
)

(define-public (process-referral (code (string-ascii 32)) (referee principal) (registration-amount uint))
  (let
    (
      (code-info (unwrap! (get-referral-code-info code) err-not-found))
      (referrer (get owner code-info))
      (reward (calculate-referral-reward registration-amount))
    )
    (asserts! (get active code-info) err-not-found)
    (asserts! (not (is-eq referrer referee)) err-self-referral)
    (try! (as-contract (stx-transfer? reward tx-sender referrer)))
    (map-set referral-codes
      { code: code }
      (merge code-info {
        total-referrals: (+ (get total-referrals code-info) u1),
        total-earned: (+ (get total-earned code-info) reward)
      })
    )
    (map-set referral-usage
      { referrer: referrer, referee: referee }
      { used-at: stacks-block-height, reward-amount: reward }
    )
    (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) reward))
    (ok reward)
  )
)

(define-public (deactivate-code (code (string-ascii 32)))
  (let ((code-info (unwrap! (get-referral-code-info code) err-not-found)))
    (asserts! (is-eq tx-sender (get owner code-info)) err-owner-only)
    (map-set referral-codes
      { code: code }
      (merge code-info { active: false })
    )
    (ok true)
  )
)
