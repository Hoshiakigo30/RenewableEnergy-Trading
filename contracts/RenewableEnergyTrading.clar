;; Renewable Energy Trading Contract
;; A decentralized platform for trading renewable energy credits

;; Define the energy credit token
(define-fungible-token energy-credit)

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-amount (err u101))
(define-constant err-insufficient-balance (err u102))
(define-constant err-invalid-producer (err u103))
(define-constant err-trade-not-found (err u104))

;; Data variables
(define-data-var total-energy-credits uint u0)
(define-data-var trade-id-counter uint u0)

;; Maps for tracking energy producers and trades
(define-map energy-producers principal {
  name: (string-ascii 50),
  energy-type: (string-ascii 20),
  verified: bool,
  total-generated: uint
})

(define-map energy-trades uint {
  seller: principal,
  buyer: (optional principal),
  amount: uint,
  price-per-credit: uint,
  energy-type: (string-ascii 20),
  status: (string-ascii 10)
})

;; Register as an energy producer
(define-public (register-energy-producer 
    (name (string-ascii 50)) 
    (energy-type (string-ascii 20)))
  (begin
    (asserts! (> (len name) u0) err-invalid-amount)
    (asserts! (> (len energy-type) u0) err-invalid-amount)
    (map-set energy-producers tx-sender {
      name: name,
      energy-type: energy-type,
      verified: false,
      total-generated: u0
    })
    (ok true)))

;; Create energy trade offer
(define-public (create-energy-trade 
    (amount uint) 
    (price-per-credit uint) 
    (energy-type (string-ascii 20)))
  (let ((trade-id (+ (var-get trade-id-counter) u1))
        (producer-info (map-get? energy-producers tx-sender)))
    (begin
      (asserts! (> amount u0) err-invalid-amount)
      (asserts! (> price-per-credit u0) err-invalid-amount)
      (asserts! (is-some producer-info) err-invalid-producer)
      (asserts! (>= (ft-get-balance energy-credit tx-sender) amount) err-insufficient-balance)
      
      ;; Create the trade listing
      (map-set energy-trades trade-id {
        seller: tx-sender,
        buyer: none,
        amount: amount,
        price-per-credit: price-per-credit,
        energy-type: energy-type,
        status: "active"
      })
      
      ;; Transfer energy credits to contract escrow
      (try! (ft-transfer? energy-credit amount tx-sender (as-contract tx-sender)))
      
      ;; Increment trade counter
      (var-set trade-id-counter trade-id)
      
      (ok trade-id))))

;; Read-only functions for getting information
(define-read-only (get-producer-info (producer principal))
  (ok (map-get? energy-producers producer)))

(define-read-only (get-trade-info (trade-id uint))
  (ok (map-get? energy-trades trade-id)))

(define-read-only (get-total-energy-credits)
  (ok (var-get total-energy-credits)))

(define-read-only (get-energy-balance (account principal))
  (ok (ft-get-balance energy-credit account)))
