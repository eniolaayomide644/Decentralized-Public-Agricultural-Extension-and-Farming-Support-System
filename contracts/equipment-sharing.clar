;; Agricultural Equipment Sharing Contract
;; Coordinates sharing of expensive farming equipment like tractors and harvesters among small farmers

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-INVALID-INPUT (err u201))
(define-constant ERR-EQUIPMENT-NOT-FOUND (err u202))
(define-constant ERR-EQUIPMENT-NOT-AVAILABLE (err u203))
(define-constant ERR-RENTAL-NOT-FOUND (err u204))
(define-constant ERR-INSUFFICIENT-DEPOSIT (err u205))
(define-constant ERR-RENTAL-ACTIVE (err u206))

;; Data Variables
(define-data-var next-equipment-id uint u1)
(define-data-var next-rental-id uint u1)

;; Data Maps
(define-map equipment-registry
  { equipment-id: uint }
  {
    owner: principal,
    equipment-type: (string-ascii 50),
    model: (string-ascii 100),
    year: uint,
    hourly-rate: uint,
    deposit-required: uint,
    location: (string-ascii 100),
    status: (string-ascii 20),
    total-hours: uint,
    maintenance-due: uint,
    registered-at: uint
  }
)

(define-map equipment-availability
  { equipment-id: uint, date: uint }
  {
    available: bool,
    start-hour: uint,
    end-hour: uint,
    reserved-by: (optional principal)
  }
)

(define-map rental-agreements
  { rental-id: uint }
  {
    equipment-id: uint,
    renter: principal,
    owner: principal,
    start-date: uint,
    end-date: uint,
    hourly-rate: uint,
    total-hours: uint,
    deposit-paid: uint,
    total-cost: uint,
    status: (string-ascii 20),
    created-at: uint
  }
)

(define-map user-deposits
  { user: principal, equipment-id: uint }
  { amount: uint, locked-at: uint }
)

(define-map equipment-maintenance
  { equipment-id: uint, maintenance-id: uint }
  {
    maintenance-type: (string-ascii 50),
    cost: uint,
    performed-by: principal,
    completed-at: uint,
    next-due: uint
  }
)

(define-map user-ratings
  { renter: principal, owner: principal, rental-id: uint }
  {
    equipment-condition: uint,
    owner-service: uint,
    renter-behavior: uint,
    comments: (string-ascii 200),
    rated-at: uint
  }
)

;; Public Functions

;; Register new equipment
(define-public (register-equipment
  (equipment-type (string-ascii 50))
  (model (string-ascii 100))
  (year uint)
  (hourly-rate uint)
  (deposit-required uint)
  (location (string-ascii 100)))
  (let
    (
      (equipment-id (var-get next-equipment-id))
    )
    (asserts! (> (len equipment-type) u0) ERR-INVALID-INPUT)
    (asserts! (> (len model) u0) ERR-INVALID-INPUT)
    (asserts! (> year u1990) ERR-INVALID-INPUT)
    (asserts! (> hourly-rate u0) ERR-INVALID-INPUT)
    (asserts! (> deposit-required u0) ERR-INVALID-INPUT)
    (asserts! (> (len location) u0) ERR-INVALID-INPUT)

    (map-set equipment-registry
      { equipment-id: equipment-id }
      {
        owner: tx-sender,
        equipment-type: equipment-type,
        model: model,
        year: year,
        hourly-rate: hourly-rate,
        deposit-required: deposit-required,
        location: location,
        status: "available",
        total-hours: u0,
        maintenance-due: (+ block-height u1000),
        registered-at: block-height
      }
    )

    (var-set next-equipment-id (+ equipment-id u1))
    (ok equipment-id)
  )
)

;; Set equipment availability
(define-public (set-availability
  (equipment-id uint)
  (date uint)
  (available bool)
  (start-hour uint)
  (end-hour uint))
  (let
    (
      (equipment (map-get? equipment-registry { equipment-id: equipment-id }))
    )
    (asserts! (is-some equipment) ERR-EQUIPMENT-NOT-FOUND)
    (asserts! (is-eq tx-sender (get owner (unwrap-panic equipment))) ERR-NOT-AUTHORIZED)
    (asserts! (< start-hour end-hour) ERR-INVALID-INPUT)
    (asserts! (<= end-hour u24) ERR-INVALID-INPUT)

    (map-set equipment-availability
      { equipment-id: equipment-id, date: date }
      {
        available: available,
        start-hour: start-hour,
        end-hour: end-hour,
        reserved-by: none
      }
    )
    (ok true)
  )
)

;; Request equipment rental
(define-public (request-rental
  (equipment-id uint)
  (start-date uint)
  (end-date uint)
  (estimated-hours uint))
  (let
    (
      (equipment (map-get? equipment-registry { equipment-id: equipment-id }))
      (rental-id (var-get next-rental-id))
    )
    (asserts! (is-some equipment) ERR-EQUIPMENT-NOT-FOUND)
    (asserts! (< start-date end-date) ERR-INVALID-INPUT)
    (asserts! (> estimated-hours u0) ERR-INVALID-INPUT)

    (let
      (
        (equipment-data (unwrap-panic equipment))
        (hourly-rate (get hourly-rate equipment-data))
        (deposit-required (get deposit-required equipment-data))
        (total-cost (* estimated-hours hourly-rate))
        (owner (get owner equipment-data))
      )
      (asserts! (not (is-eq tx-sender owner)) ERR-INVALID-INPUT)
      (asserts! (is-equipment-available equipment-id start-date end-date) ERR-EQUIPMENT-NOT-AVAILABLE)

      (map-set rental-agreements
        { rental-id: rental-id }
        {
          equipment-id: equipment-id,
          renter: tx-sender,
          owner: owner,
          start-date: start-date,
          end-date: end-date,
          hourly-rate: hourly-rate,
          total-hours: estimated-hours,
          deposit-paid: u0,
          total-cost: total-cost,
          status: "pending",
          created-at: block-height
        }
      )

      (var-set next-rental-id (+ rental-id u1))
      (ok rental-id)
    )
  )
)

;; Pay deposit for rental
(define-public (pay-deposit (rental-id uint) (deposit-amount uint))
  (let
    (
      (rental (map-get? rental-agreements { rental-id: rental-id }))
    )
    (asserts! (is-some rental) ERR-RENTAL-NOT-FOUND)

    (let
      (
        (rental-data (unwrap-panic rental))
        (equipment-id (get equipment-id rental-data))
        (equipment (unwrap-panic (map-get? equipment-registry { equipment-id: equipment-id })))
        (required-deposit (get deposit-required equipment))
      )
      (asserts! (is-eq tx-sender (get renter rental-data)) ERR-NOT-AUTHORIZED)
      (asserts! (>= deposit-amount required-deposit) ERR-INSUFFICIENT-DEPOSIT)

      ;; Update rental with deposit payment
      (map-set rental-agreements
        { rental-id: rental-id }
        (merge rental-data { deposit-paid: deposit-amount, status: "confirmed" })
      )

      ;; Record deposit
      (map-set user-deposits
        { user: tx-sender, equipment-id: equipment-id }
        { amount: deposit-amount, locked-at: block-height }
      )

      (ok true)
    )
  )
)

;; Complete rental and calculate final cost
(define-public (complete-rental (rental-id uint) (actual-hours uint))
  (let
    (
      (rental (map-get? rental-agreements { rental-id: rental-id }))
    )
    (asserts! (is-some rental) ERR-RENTAL-NOT-FOUND)

    (let
      (
        (rental-data (unwrap-panic rental))
        (equipment-id (get equipment-id rental-data))
      )
      (asserts! (is-eq tx-sender (get owner rental-data)) ERR-NOT-AUTHORIZED)
      (asserts! (is-eq (get status rental-data) "confirmed") ERR-INVALID-INPUT)
      (asserts! (> actual-hours u0) ERR-INVALID-INPUT)

      (let
        (
          (hourly-rate (get hourly-rate rental-data))
          (actual-cost (* actual-hours hourly-rate))
        )
        ;; Update rental with actual hours and cost
        (map-set rental-agreements
          { rental-id: rental-id }
          (merge rental-data {
            total-hours: actual-hours,
            total-cost: actual-cost,
            status: "completed"
          })
        )

        ;; Update equipment total hours
        (let
          (
            (equipment (unwrap-panic (map-get? equipment-registry { equipment-id: equipment-id })))
            (new-total-hours (+ (get total-hours equipment) actual-hours))
          )
          (map-set equipment-registry
            { equipment-id: equipment-id }
            (merge equipment { total-hours: new-total-hours })
          )
        )

        (ok actual-cost)
      )
    )
  )
)

;; Release deposit after rental completion
(define-public (release-deposit (rental-id uint))
  (let
    (
      (rental (map-get? rental-agreements { rental-id: rental-id }))
    )
    (asserts! (is-some rental) ERR-RENTAL-NOT-FOUND)

    (let
      (
        (rental-data (unwrap-panic rental))
        (equipment-id (get equipment-id rental-data))
        (renter (get renter rental-data))
      )
      (asserts! (is-eq tx-sender (get owner rental-data)) ERR-NOT-AUTHORIZED)
      (asserts! (is-eq (get status rental-data) "completed") ERR-INVALID-INPUT)

      ;; Clear deposit record
      (map-delete user-deposits { user: renter, equipment-id: equipment-id })
      (ok true)
    )
  )
)

;; Record equipment maintenance
(define-public (record-maintenance
  (equipment-id uint)
  (maintenance-id uint)
  (maintenance-type (string-ascii 50))
  (cost uint)
  (next-due uint))
  (let
    (
      (equipment (map-get? equipment-registry { equipment-id: equipment-id }))
    )
    (asserts! (is-some equipment) ERR-EQUIPMENT-NOT-FOUND)
    (asserts! (is-eq tx-sender (get owner (unwrap-panic equipment))) ERR-NOT-AUTHORIZED)
    (asserts! (> (len maintenance-type) u0) ERR-INVALID-INPUT)

    (map-set equipment-maintenance
      { equipment-id: equipment-id, maintenance-id: maintenance-id }
      {
        maintenance-type: maintenance-type,
        cost: cost,
        performed-by: tx-sender,
        completed-at: block-height,
        next-due: next-due
      }
    )

    ;; Update equipment maintenance due date
    (let
      (
        (equipment-data (unwrap-panic equipment))
      )
      (map-set equipment-registry
        { equipment-id: equipment-id }
        (merge equipment-data { maintenance-due: next-due })
      )
    )

    (ok true)
  )
)

;; Submit rating after rental
(define-public (submit-rating
  (rental-id uint)
  (equipment-condition uint)
  (owner-service uint)
  (renter-behavior uint)
  (comments (string-ascii 200)))
  (let
    (
      (rental (map-get? rental-agreements { rental-id: rental-id }))
    )
    (asserts! (is-some rental) ERR-RENTAL-NOT-FOUND)
    (asserts! (and (>= equipment-condition u1) (<= equipment-condition u5)) ERR-INVALID-INPUT)
    (asserts! (and (>= owner-service u1) (<= owner-service u5)) ERR-INVALID-INPUT)
    (asserts! (and (>= renter-behavior u1) (<= renter-behavior u5)) ERR-INVALID-INPUT)

    (let
      (
        (rental-data (unwrap-panic rental))
        (renter (get renter rental-data))
        (owner (get owner rental-data))
      )
      (asserts! (or (is-eq tx-sender renter) (is-eq tx-sender owner)) ERR-NOT-AUTHORIZED)
      (asserts! (is-eq (get status rental-data) "completed") ERR-INVALID-INPUT)

      (map-set user-ratings
        { renter: renter, owner: owner, rental-id: rental-id }
        {
          equipment-condition: equipment-condition,
          owner-service: owner-service,
          renter-behavior: renter-behavior,
          comments: comments,
          rated-at: block-height
        }
      )
      (ok true)
    )
  )
)

;; Read-only Functions

;; Get equipment details
(define-read-only (get-equipment (equipment-id uint))
  (map-get? equipment-registry { equipment-id: equipment-id })
)

;; Get equipment availability
(define-read-only (get-availability (equipment-id uint) (date uint))
  (map-get? equipment-availability { equipment-id: equipment-id, date: date })
)

;; Get rental agreement
(define-read-only (get-rental (rental-id uint))
  (map-get? rental-agreements { rental-id: rental-id })
)

;; Get user deposit
(define-read-only (get-deposit (user principal) (equipment-id uint))
  (map-get? user-deposits { user: user, equipment-id: equipment-id })
)

;; Get maintenance record
(define-read-only (get-maintenance (equipment-id uint) (maintenance-id uint))
  (map-get? equipment-maintenance { equipment-id: equipment-id, maintenance-id: maintenance-id })
)

;; Get rating
(define-read-only (get-rating (renter principal) (owner principal) (rental-id uint))
  (map-get? user-ratings { renter: renter, owner: owner, rental-id: rental-id })
)

;; Private Functions

;; Check if equipment is available for given date range
(define-private (is-equipment-available (equipment-id uint) (start-date uint) (end-date uint))
  ;; Simplified availability check
  ;; In a real implementation, this would check all dates in the range
  (let
    (
      (availability (map-get? equipment-availability { equipment-id: equipment-id, date: start-date }))
    )
    (match availability
      some-availability (get available some-availability)
      false ;; If no availability record, assume not available
    )
  )
)
