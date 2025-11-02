;; Music Royalty Distribution Calculator
;; Automated royalty payment system for music streaming ensuring fair compensation

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-not-authorized (err u100))
(define-constant err-track-not-found (err u101))
(define-constant err-invalid-split (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-track-exists (err u104))
(define-constant err-invalid-amount (err u105))
(define-constant err-no-rights-holders (err u106))
(define-constant err-split-total-invalid (err u107))
(define-constant percentage-base u10000) ;; 100.00% = 10000 basis points

;; Data Variables
(define-data-var total-tracks uint u0)
(define-data-var total-plays uint u0)
(define-data-var total-royalties-distributed uint u0)

;; Data Maps
(define-map tracks
  { track-id: uint }
  {
    owner: principal,
    title: (string-ascii 100),
    total-plays: uint,
    total-revenue: uint,
    active: bool,
    created-at: uint
  }
)

(define-map rights-holders
  { track-id: uint, holder: principal }
  {
    split-percentage: uint,
    total-earned: uint,
    withdrawn: uint,
    active: bool
  }
)

(define-map track-rights-list
  { track-id: uint }
  { holders: (list 20 principal) }
)

(define-map play-records
  { play-id: uint }
  {
    track-id: uint,
    platform: (string-ascii 50),
    plays: uint,
    revenue: uint,
    timestamp: uint,
    recorded-by: principal
  }
)

(define-map holder-balances
  { holder: principal }
  { available: uint, lifetime-earnings: uint }
)

;; Private Functions
(define-private (is-track-owner (track-id uint) (caller principal))
  (match (map-get? tracks { track-id: track-id })
    track-data (is-eq (get owner track-data) caller)
    false
  )
)

(define-private (calculate-share (amount uint) (percentage uint))
  (/ (* amount percentage) percentage-base)
)

;; Read-only Functions
(define-read-only (get-track (track-id uint))
  (map-get? tracks { track-id: track-id })
)

(define-read-only (get-rights-holder (track-id uint) (holder principal))
  (map-get? rights-holders { track-id: track-id, holder: holder })
)

(define-read-only (get-track-rights-list (track-id uint))
  (map-get? track-rights-list { track-id: track-id })
)

(define-read-only (get-play-record (play-id uint))
  (map-get? play-records { play-id: play-id })
)

(define-read-only (get-holder-balance (holder principal))
  (default-to
    { available: u0, lifetime-earnings: u0 }
    (map-get? holder-balances { holder: holder })
  )
)

(define-read-only (get-total-tracks)
  (var-get total-tracks)
)

(define-read-only (get-total-plays)
  (var-get total-plays)
)

(define-read-only (get-total-royalties-distributed)
  (var-get total-royalties-distributed)
)

(define-read-only (calculate-holder-earnings (track-id uint) (holder principal) (revenue uint))
  (match (map-get? rights-holders { track-id: track-id, holder: holder })
    holder-data
      (ok (calculate-share revenue (get split-percentage holder-data)))
    err-track-not-found
  )
)

;; Public Functions
(define-public (register-track (track-id uint) (title (string-ascii 100)))
  (begin
    (asserts! (is-none (map-get? tracks { track-id: track-id })) err-track-exists)
    (map-set tracks
      { track-id: track-id }
      {
        owner: tx-sender,
        title: title,
        total-plays: u0,
        total-revenue: u0,
        active: true,
        created-at: block-height
      }
    )
    (var-set total-tracks (+ (var-get total-tracks) u1))
    (ok track-id)
  )
)

(define-public (add-rights-holder (track-id uint) (holder principal) (split-percentage uint))
  (let
    (
      (track (unwrap! (map-get? tracks { track-id: track-id }) err-track-not-found))
    )
    (asserts! (is-track-owner track-id tx-sender) err-not-authorized)
    (asserts! (< split-percentage percentage-base) err-invalid-split)
    (asserts! (> split-percentage u0) err-invalid-split)
    (map-set rights-holders
      { track-id: track-id, holder: holder }
      {
        split-percentage: split-percentage,
        total-earned: u0,
        withdrawn: u0,
        active: true
      }
    )
    (ok true)
  )
)

(define-public (set-track-rights-list (track-id uint) (holders (list 20 principal)))
  (let
    (
      (track (unwrap! (map-get? tracks { track-id: track-id }) err-track-not-found))
    )
    (asserts! (is-track-owner track-id tx-sender) err-not-authorized)
    (asserts! (> (len holders) u0) err-no-rights-holders)
    (map-set track-rights-list
      { track-id: track-id }
      { holders: holders }
    )
    (ok true)
  )
)

(define-public (record-plays (track-id uint) (platform (string-ascii 50)) (plays uint) (revenue uint))
  (let
    (
      (track (unwrap! (map-get? tracks { track-id: track-id }) err-track-not-found))
      (play-id (var-get total-plays))
    )
    (asserts! (> plays u0) err-invalid-amount)
    (asserts! (> revenue u0) err-invalid-amount)
    (map-set play-records
      { play-id: play-id }
      {
        track-id: track-id,
        platform: platform,
        plays: plays,
        revenue: revenue,
        timestamp: block-height,
        recorded-by: tx-sender
      }
    )
    (map-set tracks
      { track-id: track-id }
      (merge track {
        total-plays: (+ (get total-plays track) plays),
        total-revenue: (+ (get total-revenue track) revenue)
      })
    )
    (var-set total-plays (+ play-id u1))
    (ok play-id)
  )
)

(define-public (distribute-royalties (track-id uint) (holders (list 20 principal)))
  (let
    (
      (track (unwrap! (map-get? tracks { track-id: track-id }) err-track-not-found))
      (revenue (get total-revenue track))
    )
    (asserts! (> revenue u0) err-invalid-amount)
    (asserts! (> (len holders) u0) err-no-rights-holders)
    (try! (fold distribute-to-holder holders (ok { track-id: track-id, revenue: revenue })))
    (ok true)
  )
)

(define-private (distribute-to-holder (holder principal) (context (response { track-id: uint, revenue: uint } uint)))
  (match context
    success-data
      (let
        (
          (track-id (get track-id success-data))
          (revenue (get revenue success-data))
          (holder-data (unwrap! (map-get? rights-holders { track-id: track-id, holder: holder }) err-track-not-found))
          (earnings (calculate-share revenue (get split-percentage holder-data)))
          (current-balance (get-holder-balance holder))
        )
        (map-set rights-holders
          { track-id: track-id, holder: holder }
          (merge holder-data {
            total-earned: (+ (get total-earned holder-data) earnings)
          })
        )
        (map-set holder-balances
          { holder: holder }
          {
            available: (+ (get available current-balance) earnings),
            lifetime-earnings: (+ (get lifetime-earnings current-balance) earnings)
          }
        )
        (ok success-data)
      )
    error-value (err error-value)
  )
)

(define-public (withdraw-earnings (amount uint))
  (let
    (
      (balance (get-holder-balance tx-sender))
      (available (get available balance))
    )
    (asserts! (>= available amount) err-insufficient-balance)
    (asserts! (> amount u0) err-invalid-amount)
    (map-set holder-balances
      { holder: tx-sender }
      (merge balance {
        available: (- available amount)
      })
    )
    (var-set total-royalties-distributed (+ (var-get total-royalties-distributed) amount))
    (ok amount)
  )
)

(define-public (update-rights-holder-split (track-id uint) (holder principal) (new-split uint))
  (let
    (
      (holder-data (unwrap! (map-get? rights-holders { track-id: track-id, holder: holder }) err-track-not-found))
    )
    (asserts! (is-track-owner track-id tx-sender) err-not-authorized)
    (asserts! (< new-split percentage-base) err-invalid-split)
    (asserts! (> new-split u0) err-invalid-split)
    (map-set rights-holders
      { track-id: track-id, holder: holder }
      (merge holder-data { split-percentage: new-split })
    )
    (ok true)
  )
)

(define-public (deactivate-track (track-id uint))
  (let
    (
      (track (unwrap! (map-get? tracks { track-id: track-id }) err-track-not-found))
    )
    (asserts! (is-track-owner track-id tx-sender) err-not-authorized)
    (map-set tracks
      { track-id: track-id }
      (merge track { active: false })
    )
    (ok true)
  )
)


;; title: royalty-calculator
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

