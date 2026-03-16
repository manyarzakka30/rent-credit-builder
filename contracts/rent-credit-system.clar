;; Rent-Based Credit History Builder Contract
;; Allows tenants to build verifiable credit profiles through on-chain rent payment history

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-invalid-property (err u105))
(define-constant err-tenant-exists (err u106))
(define-constant err-no-tenant (err u107))
(define-constant err-invalid-payment-status (err u108))

;; Payment status constants
(define-constant status-on-time u1)
(define-constant status-late u2)
(define-constant status-partial u3)

;; Credit score parameters
(define-constant max-credit-score u1000)
(define-constant base-score u300)
(define-constant on-time-bonus u15)
(define-constant late-penalty u25)
(define-constant partial-penalty u10)
(define-constant consecutive-bonus u5)

;; Data Variables
(define-data-var property-nonce uint u0)
(define-data-var payment-nonce uint u0)

;; Data Maps

;; Property registration data
(define-map properties
  { property-id: uint }
  {
    manager: principal,
    monthly-rent: uint,
    lease-start: uint,
    lease-end: uint,
    address-hash: (buff 32),
    active: bool
  }
)

;; Tenant assignment to properties
(define-map property-tenants
  { property-id: uint }
  { tenant: principal }
)

;; Tenant credit profiles
(define-map tenant-profiles
  { tenant: principal }
  {
    total-payments: uint,
    on-time-payments: uint,
    late-payments: uint,
    partial-payments: uint,
    total-amount-paid: uint,
    consecutive-on-time: uint,
    current-property: uint,
    credit-score: uint,
    profile-created: uint,
    last-payment: uint
  }
)

;; Individual payment records
(define-map payment-records
  { payment-id: uint }
  {
    tenant: principal,
    property-id: uint,
    amount: uint,
    payment-date: uint,
    due-date: uint,
    status: uint,
    recorded-by: principal
  }
)

;; Tenant payment history index
(define-map tenant-payment-index
  { tenant: principal, index: uint }
  { payment-id: uint }
)

;; Tenant payment count tracker
(define-map tenant-payment-count
  { tenant: principal }
  { count: uint }
)

;; Property payment history
(define-map property-payment-history
  { property-id: uint, index: uint }
  { payment-id: uint }
)

;; Property payment count
(define-map property-payment-count
  { property-id: uint }
  { count: uint }
)

;; Private Functions

;; Calculate credit score based on payment history
(define-private (calculate-credit-score 
    (total-payments uint)
    (on-time uint)
    (late uint)
    (partial uint)
    (consecutive uint))
  (let
    (
      (on-time-score (* on-time on-time-bonus))
      (late-deduction (* late late-penalty))
      (partial-deduction (* partial partial-penalty))
      (consecutive-score (* consecutive consecutive-bonus))
      (raw-score (+ (+ base-score on-time-score) consecutive-score))
      (final-score (if (>= raw-score (+ late-deduction partial-deduction))
                      (- raw-score (+ late-deduction partial-deduction))
                      u0))
    )
    (if (> final-score max-credit-score)
        max-credit-score
        final-score)
  )
)

;; Update tenant credit profile after payment
(define-private (update-tenant-profile
    (tenant principal)
    (payment-status uint)
    (amount uint))
  (let
    (
      (profile (unwrap! (map-get? tenant-profiles { tenant: tenant }) (err u0)))
      (new-total (+ (get total-payments profile) u1))
      (new-on-time (if (is-eq payment-status status-on-time)
                      (+ (get on-time-payments profile) u1)
                      (get on-time-payments profile)))
      (new-late (if (is-eq payment-status status-late)
                   (+ (get late-payments profile) u1)
                   (get late-payments profile)))
      (new-partial (if (is-eq payment-status status-partial)
                      (+ (get partial-payments profile) u1)
                      (get partial-payments profile)))
      (new-consecutive (if (is-eq payment-status status-on-time)
                          (+ (get consecutive-on-time profile) u1)
                          u0))
      (new-amount-paid (+ (get total-amount-paid profile) amount))
      (new-score (calculate-credit-score new-total new-on-time new-late new-partial new-consecutive))
    )
    (ok (map-set tenant-profiles
      { tenant: tenant }
      {
        total-payments: new-total,
        on-time-payments: new-on-time,
        late-payments: new-late,
        partial-payments: new-partial,
        total-amount-paid: new-amount-paid,
        consecutive-on-time: new-consecutive,
        current-property: (get current-property profile),
        credit-score: new-score,
        profile-created: (get profile-created profile),
        last-payment: burn-block-height
      }
    ))
  )
)

;; Public Functions

;; Register a new rental property
(define-public (register-property
    (monthly-rent uint)
    (lease-start uint)
    (lease-end uint)
    (address-hash (buff 32)))
  (let
    (
      (property-id (+ (var-get property-nonce) u1))
    )
    (asserts! (> monthly-rent u0) err-invalid-amount)
    (asserts! (< lease-start lease-end) err-invalid-property)
    (map-set properties
      { property-id: property-id }
      {
        manager: tx-sender,
        monthly-rent: monthly-rent,
        lease-start: lease-start,
        lease-end: lease-end,
        address-hash: address-hash,
        active: true
      }
    )
    (var-set property-nonce property-id)
    (ok property-id)
  )
)

;; Assign tenant to a property
(define-public (assign-tenant (property-id uint) (tenant principal))
  (let
    (
      (property (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get manager property)) err-unauthorized)
    (asserts! (is-none (map-get? property-tenants { property-id: property-id })) err-tenant-exists)
    
    (map-set property-tenants
      { property-id: property-id }
      { tenant: tenant }
    )
    
    ;; Create or update tenant profile
    (match (map-get? tenant-profiles { tenant: tenant })
      existing-profile
        (map-set tenant-profiles
          { tenant: tenant }
          (merge existing-profile { current-property: property-id })
        )
      (map-set tenant-profiles
        { tenant: tenant }
        {
          total-payments: u0,
          on-time-payments: u0,
          late-payments: u0,
          partial-payments: u0,
          total-amount-paid: u0,
          consecutive-on-time: u0,
          current-property: property-id,
          credit-score: base-score,
          profile-created: burn-block-height,
          last-payment: u0
        }
      )
    )
    (ok true)
  )
)

;; Record a rent payment
(define-public (record-payment
    (property-id uint)
    (amount uint)
    (payment-date uint)
    (due-date uint)
    (payment-status uint))
  (let
    (
      (property (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
      (tenant-info (unwrap! (map-get? property-tenants { property-id: property-id }) err-no-tenant))
      (tenant (get tenant tenant-info))
      (payment-id (+ (var-get payment-nonce) u1))
      (tenant-count (default-to { count: u0 } (map-get? tenant-payment-count { tenant: tenant })))
      (property-count (default-to { count: u0 } (map-get? property-payment-count { property-id: property-id })))
    )
    (asserts! (is-eq tx-sender (get manager property)) err-unauthorized)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (or (is-eq payment-status status-on-time)
                  (or (is-eq payment-status status-late)
                      (is-eq payment-status status-partial)))
              err-invalid-payment-status)
    
    ;; Create payment record
    (map-set payment-records
      { payment-id: payment-id }
      {
        tenant: tenant,
        property-id: property-id,
        amount: amount,
        payment-date: payment-date,
        due-date: due-date,
        status: payment-status,
        recorded-by: tx-sender
      }
    )
    
    ;; Index payment for tenant
    (map-set tenant-payment-index
      { tenant: tenant, index: (get count tenant-count) }
      { payment-id: payment-id }
    )
    (map-set tenant-payment-count
      { tenant: tenant }
      { count: (+ (get count tenant-count) u1) }
    )
    
    ;; Index payment for property
    (map-set property-payment-history
      { property-id: property-id, index: (get count property-count) }
      { payment-id: payment-id }
    )
    (map-set property-payment-count
      { property-id: property-id }
      { count: (+ (get count property-count) u1) }
    )
    
    (var-set payment-nonce payment-id)
    (try! (update-tenant-profile tenant payment-status amount))
    (ok payment-id)
  )
)

;; Update property status
(define-public (update-property-status (property-id uint) (active bool))
  (let
    (
      (property (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get manager property)) err-unauthorized)
    (map-set properties
      { property-id: property-id }
      (merge property { active: active })
    )
    (ok true)
  )
)

;; Read-only Functions

;; Get property details
(define-read-only (get-property (property-id uint))
  (map-get? properties { property-id: property-id })
)

;; Get tenant for a property
(define-read-only (get-property-tenant (property-id uint))
  (map-get? property-tenants { property-id: property-id })
)

;; Get tenant credit profile
(define-read-only (get-tenant-profile (tenant principal))
  (map-get? tenant-profiles { tenant: tenant })
)

;; Get specific payment record
(define-read-only (get-payment-record (payment-id uint))
  (map-get? payment-records { payment-id: payment-id })
)

;; Get tenant payment by index
(define-read-only (get-tenant-payment-by-index (tenant principal) (index uint))
  (match (map-get? tenant-payment-index { tenant: tenant, index: index })
    payment-info (map-get? payment-records { payment-id: (get payment-id payment-info) })
    none
  )
)

;; Get property payment by index
(define-read-only (get-property-payment-by-index (property-id uint) (index uint))
  (match (map-get? property-payment-history { property-id: property-id, index: index })
    payment-info (map-get? payment-records { payment-id: (get payment-id payment-info) })
    none
  )
)

;; Get tenant total payment count
(define-read-only (get-tenant-payment-count (tenant principal))
  (default-to { count: u0 } (map-get? tenant-payment-count { tenant: tenant }))
)

;; Get property total payment count
(define-read-only (get-property-payment-count (property-id uint))
  (default-to { count: u0 } (map-get? property-payment-count { property-id: property-id }))
)

;; Get tenant credit score
(define-read-only (get-credit-score (tenant principal))
  (match (map-get? tenant-profiles { tenant: tenant })
    profile (ok (get credit-score profile))
    err-not-found
  )
)

;; Get current property nonce
(define-read-only (get-property-nonce)
  (ok (var-get property-nonce))
)

;; Get current payment nonce
(define-read-only (get-payment-nonce)
  (ok (var-get payment-nonce))
)

;; Check if tenant has active profile
(define-read-only (has-active-profile (tenant principal))
  (is-some (map-get? tenant-profiles { tenant: tenant }))
)

;; Get payment status name
(define-read-only (get-payment-status-name (status-code uint))
  (if (is-eq status-code status-on-time)
      (ok "on-time")
      (if (is-eq status-code status-late)
          (ok "late")
          (if (is-eq status-code status-partial)
              (ok "partial")
              err-invalid-payment-status)))
)

;; title: rent-credit-system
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

