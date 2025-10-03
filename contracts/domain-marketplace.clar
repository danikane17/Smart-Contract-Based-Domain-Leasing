(define-constant marketplace-owner tx-sender)
(define-constant err-not-owner (err u200))
(define-constant err-not-listed (err u201))
(define-constant err-insufficient-payment (err u202))
(define-constant err-auction-ended (err u203))
(define-constant err-auction-active (err u204))
(define-constant err-self-bid (err u205))

(define-data-var marketplace-fee-rate uint u250)

(define-map listings
  { domain: (string-ascii 64) }
  { 
    seller: principal,
    price: uint,
    listed-at: uint
  }
)

(define-map auctions
  { domain: (string-ascii 64) }
  {
    seller: principal,
    starting-price: uint,
    current-bid: uint,
    highest-bidder: (optional principal),
    end-height: uint,
    started-at: uint
  }
)

(define-read-only (get-listing (domain (string-ascii 64)))
  (map-get? listings { domain: domain })
)

(define-read-only (get-auction (domain (string-ascii 64)))
  (map-get? auctions { domain: domain })
)

(define-read-only (calculate-marketplace-fee (amount uint))
  (/ (* amount (var-get marketplace-fee-rate)) u10000)
)

(define-public (list-domain (domain (string-ascii 64)) (price uint))
  (let ((domain-owner (contract-call? .Smart-Contract-Based-Domain-Leasing get-domain-owner domain)))
    (asserts! (is-eq (some tx-sender) domain-owner) err-not-owner)
    (map-set listings
      { domain: domain }
      { 
        seller: tx-sender,
        price: price,
        listed-at: stacks-block-height
      }
    )
    (ok true)
  )
)

(define-public (buy-domain (domain (string-ascii 64)))
  (let 
    (
      (listing (unwrap! (get-listing domain) err-not-listed))
      (price (get price listing))
      (seller (get seller listing))
      (fee (calculate-marketplace-fee price))
      (seller-amount (- price fee))
    )
    (try! (stx-transfer? price tx-sender (as-contract tx-sender)))
    (try! (as-contract (stx-transfer? seller-amount tx-sender seller)))
    (try! (as-contract (stx-transfer? fee tx-sender marketplace-owner)))
    (try! (contract-call? .Smart-Contract-Based-Domain-Leasing transfer-domain domain tx-sender))
    (map-delete listings { domain: domain })
    (ok true)
  )
)

(define-public (start-auction (domain (string-ascii 64)) (starting-price uint) (duration uint))
  (let ((domain-owner (contract-call? .Smart-Contract-Based-Domain-Leasing get-domain-owner domain)))
    (asserts! (is-eq (some tx-sender) domain-owner) err-not-owner)
    (map-set auctions
      { domain: domain }
      {
        seller: tx-sender,
        starting-price: starting-price,
        current-bid: starting-price,
        highest-bidder: none,
        end-height: (+ stacks-block-height duration),
        started-at: stacks-block-height
      }
    )
    (ok true)
  )
)

(define-public (place-bid (domain (string-ascii 64)) (bid-amount uint))
  (let 
    (
      (auction (unwrap! (get-auction domain) err-not-listed))
      (seller (get seller auction))
    )
    (asserts! (not (is-eq tx-sender seller)) err-self-bid)
    (asserts! (< stacks-block-height (get end-height auction)) err-auction-ended)
    (asserts! (> bid-amount (get current-bid auction)) err-insufficient-payment)
    (try! (stx-transfer? bid-amount tx-sender (as-contract tx-sender)))
    (match (get highest-bidder auction)
      previous-bidder (try! (as-contract (stx-transfer? (get current-bid auction) tx-sender previous-bidder)))
      true
    )
    (map-set auctions
      { domain: domain }
      (merge auction {
        current-bid: bid-amount,
        highest-bidder: (some tx-sender)
      })
    )
    (ok true)
  )
)

(define-public (finalize-auction (domain (string-ascii 64)))
  (let 
    (
      (auction (unwrap! (get-auction domain) err-not-listed))
      (seller (get seller auction))
      (winning-bid (get current-bid auction))
      (fee (calculate-marketplace-fee winning-bid))
      (seller-amount (- winning-bid fee))
    )
    (asserts! (>= stacks-block-height (get end-height auction)) err-auction-active)
    (match (get highest-bidder auction)
      winner (begin
        (try! (as-contract (stx-transfer? seller-amount tx-sender seller)))
        (try! (as-contract (stx-transfer? fee tx-sender marketplace-owner)))
        (try! (contract-call? .Smart-Contract-Based-Domain-Leasing transfer-domain domain winner))
      )
      (try! (as-contract (stx-transfer? winning-bid tx-sender seller)))
    )
    (map-delete auctions { domain: domain })
    (ok true)
  )
)
