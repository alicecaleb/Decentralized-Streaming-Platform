;; Decentralized Streaming Platform
;; Enables content creators to upload, monetize content and viewers to subscribe/tip

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-insufficient-funds (err u104))
(define-constant err-invalid-amount (err u105))
(define-constant err-expired (err u106))
(define-constant err-invalid-params (err u107))

;; Data Variables
(define-data-var platform-fee-percent uint u5) ;; 5% platform fee
(define-data-var next-content-id uint u1)
(define-data-var next-creator-id uint u1)
(define-data-var total-revenue uint u0)

;; Data Maps
(define-map creators
    principal
    {
        creator-id: uint,
        name: (string-ascii 50),
        total-earnings: uint,
        subscriber-count: uint,
        content-count: uint,
        is-active: bool
    }
)

(define-map content
    uint
    {
        creator: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        content-hash: (string-ascii 64),
        price: uint,
        views: uint,
        tips-received: uint,
        created-at: uint,
        is-premium: bool
    }
)

(define-map subscriptions
    {subscriber: principal, creator: principal}
    {
        start-block: uint,
        end-block: uint,
        amount-paid: uint
    }
)

(define-map purchases
    {buyer: principal, content-id: uint}
    {
        purchased-at: uint,
        amount-paid: uint
    }
)

(define-map creator-earnings
    principal
    uint
)

;; Read-only functions
(define-read-only (get-creator (creator principal))
    (map-get? creators creator)
)

(define-read-only (get-content (content-id uint))
    (map-get? content content-id)
)

(define-read-only (get-subscription (subscriber principal) (creator principal))
    (map-get? subscriptions {subscriber: subscriber, creator: creator})
)

(define-read-only (has-access (user principal) (content-id uint))
    (let (
        (content-data (unwrap! (map-get? content content-id) false))
        (creator (get creator content-data))
        (is-premium (get is-premium content-data))
        (sub-data (map-get? subscriptions {subscriber: user, creator: creator}))
    )
    (if (is-eq user creator)
        true
        (if is-premium
            (match sub-data
                subscription (>= (get end-block subscription) block-height)
                false
            )
            (is-some (map-get? purchases {buyer: user, content-id: content-id}))
        )
    ))
)

(define-read-only (get-platform-fee)
    (var-get platform-fee-percent)
)

(define-read-only (calculate-platform-fee (amount uint))
    (/ (* amount (var-get platform-fee-percent)) u100)
)

(define-read-only (get-total-revenue)
    (var-get total-revenue)
)

(define-read-only (get-creator-balance (creator principal))
    (default-to u0 (map-get? creator-earnings creator))
)

;; Public functions
(define-public (register-creator (name (string-ascii 50)))
    (let (
        (creator-id (var-get next-creator-id))
    )
    (asserts! (is-none (map-get? creators tx-sender)) err-already-exists)
    (asserts! (> (len name) u0) err-invalid-params)
    (map-set creators tx-sender {
        creator-id: creator-id,
        name: name,
        total-earnings: u0,
        subscriber-count: u0,
        content-count: u0,
        is-active: true
    })
    (var-set next-creator-id (+ creator-id u1))
    (ok creator-id))
)

(define-public (upload-content 
    (title (string-ascii 100))
    (description (string-ascii 500))
    (content-hash (string-ascii 64))
    (price uint)
    (is-premium bool))
    (let (
        (content-id (var-get next-content-id))
        (creator-data (unwrap! (map-get? creators tx-sender) err-unauthorized))
    )
    (asserts! (> (len title) u0) err-invalid-params)
    (asserts! (> (len content-hash) u0) err-invalid-params)
    (map-set content content-id {
        creator: tx-sender,
        title: title,
        description: description,
        content-hash: content-hash,
        price: price,
        views: u0,
        tips-received: u0,
        created-at: block-height,
        is-premium: is-premium
    })
    (map-set creators tx-sender
        (merge creator-data {content-count: (+ (get content-count creator-data) u1)})
    )
    (var-set next-content-id (+ content-id u1))
    (ok content-id))
)

(define-public (subscribe-to-creator (creator principal) (duration uint))
    (let (
        (amount (* duration u1000000)) ;; 1 STX per block-period
        (platform-fee (calculate-platform-fee amount))
        (creator-amount (- amount platform-fee))
        (creator-data (unwrap! (map-get? creators creator) err-not-found))
    )
    (asserts! (> duration u0) err-invalid-params)
    (asserts! (not (is-eq tx-sender creator)) err-invalid-params)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set subscriptions {subscriber: tx-sender, creator: creator} {
        start-block: block-height,
        end-block: (+ block-height duration),
        amount-paid: amount
    })
    (map-set creator-earnings creator 
        (+ (default-to u0 (map-get? creator-earnings creator)) creator-amount)
    )
    (map-set creators creator
        (merge creator-data {
            total-earnings: (+ (get total-earnings creator-data) creator-amount),
            subscriber-count: (+ (get subscriber-count creator-data) u1)
        })
    )
    (var-set total-revenue (+ (var-get total-revenue) platform-fee))
    (ok true))
)

(define-public (purchase-content (content-id uint))
    (let (
        (content-data (unwrap! (map-get? content content-id) err-not-found))
        (creator (get creator content-data))
        (price (get price content-data))
        (platform-fee (calculate-platform-fee price))
        (creator-amount (- price platform-fee))
        (creator-data (unwrap! (map-get? creators creator) err-not-found))
    )
    (asserts! (not (is-eq tx-sender creator)) err-invalid-params)
    (asserts! (is-none (map-get? purchases {buyer: tx-sender, content-id: content-id})) err-already-exists)
    (asserts! (> price u0) err-invalid-amount)
    (try! (stx-transfer? price tx-sender (as-contract tx-sender)))
    (map-set purchases {buyer: tx-sender, content-id: content-id} {
        purchased-at: block-height,
        amount-paid: price
    })
    (map-set content content-id
        (merge content-data {views: (+ (get views content-data) u1)})
    )
    (map-set creator-earnings creator 
        (+ (default-to u0 (map-get? creator-earnings creator)) creator-amount)
    )
    (map-set creators creator
        (merge creator-data {total-earnings: (+ (get total-earnings creator-data) creator-amount)})
    )
    (var-set total-revenue (+ (var-get total-revenue) platform-fee))
    (ok true))
)

(define-public (tip-creator (creator principal) (amount uint))
    (let (
        (creator-data (unwrap! (map-get? creators creator) err-not-found))
        (platform-fee (calculate-platform-fee amount))
        (creator-amount (- amount platform-fee))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (not (is-eq tx-sender creator)) err-invalid-params)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set creator-earnings creator 
        (+ (default-to u0 (map-get? creator-earnings creator)) creator-amount)
    )
    (map-set creators creator
        (merge creator-data {total-earnings: (+ (get total-earnings creator-data) creator-amount)})
    )
    (var-set total-revenue (+ (var-get total-revenue) platform-fee))
    (ok true))
)

(define-public (withdraw-earnings)
    (let (
        (balance (default-to u0 (map-get? creator-earnings tx-sender)))
    )
    (asserts! (> balance u0) err-insufficient-funds)
    (try! (as-contract (stx-transfer? balance tx-sender tx-sender)))
    (map-set creator-earnings tx-sender u0)
    (ok balance))
)

(define-public (update-platform-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-fee u20) err-invalid-params)
        (var-set platform-fee-percent new-fee)
        (ok true))
)

(define-public (withdraw-platform-revenue (amount uint))
    (let (
        (total (var-get total-revenue))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= amount total) err-insufficient-funds)
    (try! (as-contract (stx-transfer? amount tx-sender contract-owner)))
    (var-set total-revenue (- total amount))
    (ok true))
)