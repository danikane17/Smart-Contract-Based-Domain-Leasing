(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-expired (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-insufficient-payment (err u104))
(define-constant err-unauthorized (err u105))

(define-data-var lease-price uint u1000000)
(define-data-var renewal-price uint u500000)
(define-data-var lease-duration uint u52560)

(define-map domains 
  { name: (string-ascii 64) }
  { 
    owner: principal,
    expires-at: uint,
    created-at: uint
  }
)

(define-map domain-resolvers
  { name: (string-ascii 64) }
  { resolver: (string-ascii 256) }
)

(define-read-only (get-domain (name (string-ascii 64)))
  (map-get? domains { name: name })
)

(define-read-only (get-resolver (name (string-ascii 64)))
  (map-get? domain-resolvers { name: name })
)

(define-read-only (is-domain-available (name (string-ascii 64)))
  (match (get-domain name)
    domain-info (< (get expires-at domain-info) stacks-block-height)
    true
  )
)

(define-read-only (get-domain-owner (name (string-ascii 64)))
  (match (get-domain name)
    domain-info 
      (if (>= stacks-block-height (get expires-at domain-info))
        none
        (some (get owner domain-info))
      )
    none
  )
)

(define-read-only (get-lease-price)
  (var-get lease-price)
)

(define-read-only (get-renewal-price)
  (var-get renewal-price)
)

(define-read-only (get-lease-duration)
  (var-get lease-duration)
)

(define-public (register-domain (name (string-ascii 64)) (resolver (string-ascii 256)))
  (let 
    (
      (current-height stacks-block-height)
      (expires-at (+ current-height (var-get lease-duration)))
    )
    (asserts! (is-domain-available name) err-already-exists)
    (try! (stx-transfer? (var-get lease-price) tx-sender contract-owner))
    (map-set domains 
      { name: name }
      { 
        owner: tx-sender,
        expires-at: expires-at,
        created-at: current-height
      }
    )
    (map-set domain-resolvers
      { name: name }
      { resolver: resolver }
    )
    (ok true)
  )
)

(define-public (renew-domain (name (string-ascii 64)))
  (let 
    (
      (domain-info (unwrap! (get-domain name) err-not-found))
      (current-height stacks-block-height)
      (new-expires-at (+ (get expires-at domain-info) (var-get lease-duration)))
    )
    (asserts! (is-eq tx-sender (get owner domain-info)) err-unauthorized)
    (try! (stx-transfer? (var-get renewal-price) tx-sender contract-owner))
    (map-set domains 
      { name: name }
      { 
        owner: (get owner domain-info),
        expires-at: new-expires-at,
        created-at: (get created-at domain-info)
      }
    )
    (ok true)
  )
)

(define-public (update-resolver (name (string-ascii 64)) (resolver (string-ascii 256)))
  (let 
    (
      (domain-info (unwrap! (get-domain name) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner domain-info)) err-unauthorized)
    (asserts! (>= (get expires-at domain-info) stacks-block-height) err-expired)
    (map-set domain-resolvers
      { name: name }
      { resolver: resolver }
    )
    (ok true)
  )
)

(define-public (transfer-domain (name (string-ascii 64)) (new-owner principal))
  (let 
    (
      (domain-info (unwrap! (get-domain name) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner domain-info)) err-unauthorized)
    (asserts! (>= (get expires-at domain-info) stacks-block-height) err-expired)
    (map-set domains 
      { name: name }
      { 
        owner: new-owner,
        expires-at: (get expires-at domain-info),
        created-at: (get created-at domain-info)
      }
    )
    (ok true)
  )
)

(define-public (set-lease-price (price uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set lease-price price)
    (ok true)
  )
)

(define-public (set-renewal-price (price uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set renewal-price price)
    (ok true)
  )
)

(define-public (set-lease-duration (duration uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set lease-duration duration)
    (ok true)
  )
)

(define-public (claim-expired-domain (name (string-ascii 64)) (resolver (string-ascii 256)))
  (let 
    (
      (domain-info (unwrap! (get-domain name) err-not-found))
      (current-height stacks-block-height)
      (expires-at (+ current-height (var-get lease-duration)))
    )
    (asserts! (< (get expires-at domain-info) current-height) err-not-found)
    (try! (stx-transfer? (var-get lease-price) tx-sender contract-owner))
    (map-set domains 
      { name: name }
      { 
        owner: tx-sender,
        expires-at: expires-at,
        created-at: current-height
      }
    )
    (map-set domain-resolvers
      { name: name }
      { resolver: resolver }
    )
    (ok true)
  )
)
