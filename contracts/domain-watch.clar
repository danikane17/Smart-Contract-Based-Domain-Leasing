(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u500))
(define-constant err-not-found (err u501))
(define-constant err-already-watching (err u502))
(define-constant err-max-watchlist (err u503))

(define-data-var max-watchlist-size uint u50)
(define-data-var total-watches uint u0)

(define-map domain-watchers
  { domain: (string-ascii 64), watcher: principal }
  { 
    added-at: uint,
    priority: uint,
    notify-before: uint
  }
)

(define-map user-watchlist
  { watcher: principal }
  { 
    watch-count: uint,
    total-claimed: uint,
    created-at: uint
  }
)

(define-map domain-watch-count
  { domain: (string-ascii 64) }
  { watchers: uint }
)

(define-read-only (get-watch-info (domain (string-ascii 64)) (watcher principal))
  (map-get? domain-watchers { domain: domain, watcher: watcher })
)

(define-read-only (get-user-watchlist-info (watcher principal))
  (default-to { watch-count: u0, total-claimed: u0, created-at: u0 }
    (map-get? user-watchlist { watcher: watcher }))
)

(define-read-only (get-domain-watcher-count (domain (string-ascii 64)))
  (default-to { watchers: u0 }
    (map-get? domain-watch-count { domain: domain }))
)

(define-read-only (is-watching (domain (string-ascii 64)) (watcher principal))
  (is-some (get-watch-info domain watcher))
)

(define-read-only (get-total-watches)
  (var-get total-watches)
)

(define-public (watch-domain (domain (string-ascii 64)) (priority uint) (notify-blocks uint))
  (let
    (
      (user-info (get-user-watchlist-info tx-sender))
      (domain-count (get-domain-watcher-count domain))
    )
    (asserts! (is-none (get-watch-info domain tx-sender)) err-already-watching)
    (asserts! (< (get watch-count user-info) (var-get max-watchlist-size)) err-max-watchlist)
    (map-set domain-watchers
      { domain: domain, watcher: tx-sender }
      { 
        added-at: stacks-block-height,
        priority: priority,
        notify-before: notify-blocks
      }
    )
    (map-set user-watchlist
      { watcher: tx-sender }
      { 
        watch-count: (+ (get watch-count user-info) u1),
        total-claimed: (get total-claimed user-info),
        created-at: (if (is-eq (get watch-count user-info) u0) 
                      stacks-block-height 
                      (get created-at user-info))
      }
    )
    (map-set domain-watch-count
      { domain: domain }
      { watchers: (+ (get watchers domain-count) u1) }
    )
    (var-set total-watches (+ (var-get total-watches) u1))
    (ok true)
  )
)

(define-public (unwatch-domain (domain (string-ascii 64)))
  (let
    (
      (watch-info (unwrap! (get-watch-info domain tx-sender) err-not-found))
      (user-info (get-user-watchlist-info tx-sender))
      (domain-count (get-domain-watcher-count domain))
    )
    (map-delete domain-watchers { domain: domain, watcher: tx-sender })
    (map-set user-watchlist
      { watcher: tx-sender }
      (merge user-info { watch-count: (- (get watch-count user-info) u1) })
    )
    (map-set domain-watch-count
      { domain: domain }
      { watchers: (- (get watchers domain-count) u1) }
    )
    (var-set total-watches (- (var-get total-watches) u1))
    (ok true)
  )
)

(define-public (mark-domain-claimed (domain (string-ascii 64)))
  (let
    (
      (watch-info (unwrap! (get-watch-info domain tx-sender) err-not-found))
      (user-info (get-user-watchlist-info tx-sender))
    )
    (map-set user-watchlist
      { watcher: tx-sender }
      (merge user-info { 
        total-claimed: (+ (get total-claimed user-info) u1),
        watch-count: (- (get watch-count user-info) u1)
      })
    )
    (map-delete domain-watchers { domain: domain, watcher: tx-sender })
    (ok true)
  )
)
