(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u300))
(define-constant err-not-found (err u301))
(define-constant err-self-review (err u302))
(define-constant err-already-reviewed (err u303))
(define-constant err-invalid-score (err u304))

(define-data-var base-reputation uint u50)
(define-data-var max-reputation uint u100)
(define-data-var min-reputation uint u0)

(define-map domain-reputation
  { domain: (string-ascii 64) }
  {
    score: uint,
    total-reviews: uint,
    positive-reviews: uint,
    last-updated: uint,
    owner-duration: uint
  }
)

(define-map user-reviews
  { reviewer: principal, domain: (string-ascii 64) }
  { score: uint, reviewed-at: uint }
)

(define-read-only (get-reputation (domain (string-ascii 64)))
  (default-to 
    { score: (var-get base-reputation), total-reviews: u0, positive-reviews: u0, 
      last-updated: u0, owner-duration: u0 }
    (map-get? domain-reputation { domain: domain })
  )
)

(define-read-only (get-user-review (reviewer principal) (domain (string-ascii 64)))
  (map-get? user-reviews { reviewer: reviewer, domain: domain })
)

(define-read-only (calculate-trust-score (domain (string-ascii 64)))
  (let 
    (
      (reputation (get-reputation domain))
      (base-score (get score reputation))
      (review-count (get total-reviews reputation))
      (positive-ratio (if (> review-count u0) 
                       (/ (* (get positive-reviews reputation) u100) review-count) 
                       u50))
      (longevity-bonus (if (>= (get owner-duration reputation) u2628) u20 (/ (get owner-duration reputation) u2628)))
      (activity-bonus (if (> review-count u0) u10 (/ review-count u2)))
    )
    (if (>= base-score (var-get max-reputation)) 
         (+ base-score longevity-bonus activity-bonus 
            (/ (* positive-ratio u30) u100))
         (+ base-score longevity-bonus activity-bonus))
  )
)

(define-public (submit-review (domain (string-ascii 64)) (score uint))
  (let 
    (
      (domain-owner-opt (contract-call? .Smart-Contract-Based-Domain-Leasing get-domain-owner domain))
      (current-reputation (get-reputation domain))
      (existing-review (get-user-review tx-sender domain))
    )
    (asserts! (is-some domain-owner-opt) err-not-found)
    (asserts! (not (is-eq tx-sender (unwrap-panic domain-owner-opt))) err-self-review)
    (asserts! (and (>= score u1) (<= score u5)) err-invalid-score)
    (asserts! (is-none existing-review) err-already-reviewed)
    
    (let 
      (
        (new-total-reviews (+ (get total-reviews current-reputation) u1))
        (new-positive-reviews (if (>= score u4) 
                               (+ (get positive-reviews current-reputation) u1)
                               (get positive-reviews current-reputation)))
        (weighted-score (/ (+ (* (get score current-reputation) (get total-reviews current-reputation))
                              (* score u20))
                           (+ (get total-reviews current-reputation) u1)))
      )
      (map-set domain-reputation
        { domain: domain }
        (merge current-reputation {
          score: weighted-score,
          total-reviews: new-total-reviews,
          positive-reviews: new-positive-reviews,
          last-updated: stacks-block-height
        })
      )
      (map-set user-reviews
        { reviewer: tx-sender, domain: domain }
        { score: score, reviewed-at: stacks-block-height }
      )
      (ok true)
    )
  )
)

(define-public (update-owner-duration (domain (string-ascii 64)))
  (let 
    (
      (domain-info-opt (contract-call? .Smart-Contract-Based-Domain-Leasing get-domain domain))
      (current-reputation (get-reputation domain))
    )
    (asserts! (is-some domain-info-opt) err-not-found)
    (let 
      (
        (domain-info (unwrap-panic domain-info-opt))
        (ownership-duration (- stacks-block-height (get created-at domain-info)))
      )
      (map-set domain-reputation
        { domain: domain }
        (merge current-reputation { owner-duration: ownership-duration })
      )
      (ok true)
    )
  )
)