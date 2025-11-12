;; title: market-clearing
;; version: 1.0.0
;; summary: Auction-based clearing with minimum price floors
;; description: Manages the auction-based marketplace where credits are traded between 
;;              buyers and sellers with transparent price discovery

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u300))
(define-constant err-invalid-order (err u301))
(define-constant err-order-exists (err u302))
(define-constant err-not-found (err u303))
(define-constant err-insufficient-balance (err u304))
(define-constant err-price-below-floor (err u305))
(define-constant err-order-inactive (err u306))
(define-constant err-unauthorized (err u307))

;; Price and quantity limits
(define-constant min-price u1000)  ;; Minimum price floor in micro-STX per credit
(define-constant max-price u1000000000)  ;; Maximum price
(define-constant min-quantity u1)
(define-constant max-quantity u1000000)

;; Order types
(define-constant order-type-buy u1)
(define-constant order-type-sell u2)

;; data vars
;;
(define-data-var order-id-nonce uint u0)
(define-data-var total-orders uint u0)
(define-data-var total-trades uint u0)
(define-data-var total-volume uint u0)
(define-data-var current-price-floor uint u10000)  ;; 0.01 STX per credit

;; data maps
;;
;; Credit balances
(define-map credit-balances
  { owner: principal }
  { balance: uint }
)

;; Orders
(define-map orders
  { order-id: uint }
  {
    owner: principal,
    order-type: uint,    ;; 1=buy, 2=sell
    quantity: uint,
    price: uint,         ;; price per credit in micro-STX
    filled: uint,
    status: (string-ascii 20),  ;; "active", "filled", "cancelled"
    created-at: uint
  }
)

;; Trade history
(define-map trades
  { trade-id: uint }
  {
    buy-order-id: uint,
    sell-order-id: uint,
    buyer: principal,
    seller: principal,
    quantity: uint,
    price: uint,
    timestamp: uint
  }
)

;; Price history by block
(define-map price-history
  { block: uint }
  {
    high-price: uint,
    low-price: uint,
    avg-price: uint,
    volume: uint,
    trade-count: uint
  }
)

;; Market statistics
(define-map market-stats
  { period: uint }
  {
    total-volume: uint,
    avg-price: uint,
    trade-count: uint,
    unique-buyers: uint,
    unique-sellers: uint
  }
)

;; public functions
;;

;; Mint credits (owner only - typically called after performance validation)
(define-public (mint-credits (recipient principal) (amount uint))
  (let
    (
      (current-balance (default-to { balance: u0 } (map-get? credit-balances { owner: recipient })))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (and (>= amount min-quantity) (<= amount max-quantity)) err-invalid-order)
    
    (map-set credit-balances
      { owner: recipient }
      { balance: (+ (get balance current-balance) amount) }
    )
    (ok amount)
  )
)

;; Place buy order
(define-public (place-buy-order (quantity uint) (price uint))
  (let
    (
      (new-order-id (+ (var-get order-id-nonce) u1))
    )
    (asserts! (and (>= quantity min-quantity) (<= quantity max-quantity)) err-invalid-order)
    (asserts! (>= price (var-get current-price-floor)) err-price-below-floor)
    (asserts! (and (>= price min-price) (<= price max-price)) err-invalid-order)
    
    (map-set orders
      { order-id: new-order-id }
      {
        owner: tx-sender,
        order-type: order-type-buy,
        quantity: quantity,
        price: price,
        filled: u0,
        status: "active",
        created-at: stacks-block-height
      }
    )
    
    (var-set order-id-nonce new-order-id)
    (var-set total-orders (+ (var-get total-orders) u1))
    (ok new-order-id)
  )
)

;; Place sell order
(define-public (place-sell-order (quantity uint) (price uint))
  (let
    (
      (seller-balance (default-to { balance: u0 } (map-get? credit-balances { owner: tx-sender })))
      (new-order-id (+ (var-get order-id-nonce) u1))
    )
    (asserts! (>= (get balance seller-balance) quantity) err-insufficient-balance)
    (asserts! (and (>= quantity min-quantity) (<= quantity max-quantity)) err-invalid-order)
    (asserts! (>= price (var-get current-price-floor)) err-price-below-floor)
    (asserts! (and (>= price min-price) (<= price max-price)) err-invalid-order)
    
    (map-set orders
      { order-id: new-order-id }
      {
        owner: tx-sender,
        order-type: order-type-sell,
        quantity: quantity,
        price: price,
        filled: u0,
        status: "active",
        created-at: stacks-block-height
      }
    )
    
    (var-set order-id-nonce new-order-id)
    (var-set total-orders (+ (var-get total-orders) u1))
    (ok new-order-id)
  )
)

;; Execute trade (owner only - matches orders)
(define-public (execute-trade (buy-order-id uint) (sell-order-id uint) (quantity uint))
  (let
    (
      (buy-order (unwrap! (map-get? orders { order-id: buy-order-id }) err-not-found))
      (sell-order (unwrap! (map-get? orders { order-id: sell-order-id }) err-not-found))
      (buyer (get owner buy-order))
      (seller (get owner sell-order))
      (trade-price (get price sell-order))
      (new-trade-id (+ (var-get total-trades) u1))
      (seller-balance (default-to { balance: u0 } (map-get? credit-balances { owner: seller })))
      (buyer-balance (default-to { balance: u0 } (map-get? credit-balances { owner: buyer })))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status buy-order) "active") err-order-inactive)
    (asserts! (is-eq (get status sell-order) "active") err-order-inactive)
    (asserts! (>= (get balance seller-balance) quantity) err-insufficient-balance)
    (asserts! (>= (get price buy-order) trade-price) err-invalid-order)
    
    ;; Transfer credits
    (map-set credit-balances
      { owner: seller }
      { balance: (- (get balance seller-balance) quantity) }
    )
    (map-set credit-balances
      { owner: buyer }
      { balance: (+ (get balance buyer-balance) quantity) }
    )
    
    ;; Update orders
    (map-set orders
      { order-id: buy-order-id }
      (merge buy-order { 
        filled: (+ (get filled buy-order) quantity),
        status: (if (>= (+ (get filled buy-order) quantity) (get quantity buy-order)) "filled" "active")
      })
    )
    (map-set orders
      { order-id: sell-order-id }
      (merge sell-order { 
        filled: (+ (get filled sell-order) quantity),
        status: (if (>= (+ (get filled sell-order) quantity) (get quantity sell-order)) "filled" "active")
      })
    )
    
    ;; Record trade
    (map-set trades
      { trade-id: new-trade-id }
      {
        buy-order-id: buy-order-id,
        sell-order-id: sell-order-id,
        buyer: buyer,
        seller: seller,
        quantity: quantity,
        price: trade-price,
        timestamp: stacks-block-height
      }
    )
    
    (var-set total-trades new-trade-id)
    (var-set total-volume (+ (var-get total-volume) quantity))
    (ok new-trade-id)
  )
)

;; Cancel order
(define-public (cancel-order (order-id uint))
  (let
    (
      (order (unwrap! (map-get? orders { order-id: order-id }) err-not-found))
    )
    (asserts! (is-eq (get owner order) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status order) "active") err-order-inactive)
    
    (map-set orders
      { order-id: order-id }
      (merge order { status: "cancelled" })
    )
    (ok true)
  )
)

;; Update price floor (owner only)
(define-public (update-price-floor (new-floor uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (>= new-floor min-price) err-price-below-floor)
    (var-set current-price-floor new-floor)
    (ok new-floor)
  )
)

;; read only functions
;;

(define-read-only (get-balance (owner principal))
  (ok (default-to { balance: u0 } (map-get? credit-balances { owner: owner })))
)

(define-read-only (get-order (order-id uint))
  (ok (map-get? orders { order-id: order-id }))
)

(define-read-only (get-trade (trade-id uint))
  (ok (map-get? trades { trade-id: trade-id }))
)

(define-read-only (get-price-floor)
  (ok (var-get current-price-floor))
)

(define-read-only (get-total-volume)
  (ok (var-get total-volume))
)

(define-read-only (get-total-trades)
  (ok (var-get total-trades))
)

(define-read-only (get-price-history (block uint))
  (ok (map-get? price-history { block: block }))
)

;; private functions
;;

;; Calculate average price
(define-private (calculate-average-price (total-value uint) (total-quantity uint))
  (if (> total-quantity u0)
    (/ total-value total-quantity)
    u0
  )
)


