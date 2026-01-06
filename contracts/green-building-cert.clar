;; Green Building Certification System
;; A blockchain-based platform for certifying eco-friendly buildings with immutable records

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-certification (err u104))
(define-constant err-certification-expired (err u105))
(define-constant err-invalid-level (err u106))
(define-constant err-not-certifier (err u107))
(define-constant err-already-certified (err u108))
(define-constant err-certification-suspended (err u109))
(define-constant err-invalid-metrics (err u110))

;; Certification Levels
(define-constant level-bronze u1)
(define-constant level-silver u2)
(define-constant level-gold u3)
(define-constant level-platinum u4)
(define-constant level-diamond u5)

;; Certification Status
(define-constant status-active u1)
(define-constant status-suspended u2)
(define-constant status-revoked u3)
(define-constant status-expired u4)

;; Data Variables
(define-data-var building-id-nonce uint u0)
(define-data-var certification-id-nonce uint u0)
(define-data-var audit-id-nonce uint u0)
(define-data-var total-certified-buildings uint u0)
(define-data-var total-active-certifications uint u0)

;; Data Maps
(define-map buildings
  { building-id: uint }
  {
    owner: principal,
    building-name: (string-ascii 100),
    location: (string-ascii 200),
    building-type: (string-ascii 50),
    construction-year: uint,
    total-area: uint,
    registered-at: uint,
    is-active: bool
  }
)

(define-map certifications
  { certification-id: uint }
  {
    building-id: uint,
    certification-level: uint,
    issued-by: principal,
    issued-at: uint,
    expires-at: uint,
    status: uint,
    certification-standard: (string-ascii 50)
  }
)

(define-map building-certifications
  { building-id: uint }
  { certification-id: uint }
)

(define-map environmental-metrics
  { building-id: uint }
  {
    energy-efficiency-rating: uint,
    water-conservation-score: uint,
    carbon-footprint: uint,
    renewable-energy-percentage: uint,
    waste-recycling-rate: uint,
    indoor-air-quality-score: uint,
    last-updated: uint
  }
)

(define-map audit-log
  { audit-id: uint }
  {
    building-id: uint,
    certification-id: uint,
    auditor: principal,
    action: (string-ascii 50),
    timestamp: uint,
    notes: (string-ascii 500)
  }
)

(define-map certifiers
  { certifier: principal }
  {
    organization-name: (string-ascii 100),
    license-number: (string-ascii 50),
    authorized-at: uint,
    is-active: bool
  }
)

(define-map certification-counts-by-level
  { level: uint }
  { count: uint }
)

;; Authorization Functions
(define-read-only (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-read-only (is-certifier (certifier principal))
  (match (map-get? certifiers { certifier: certifier })
    certifier-data (get is-active certifier-data)
    false
  )
)

(define-read-only (is-building-owner (building-id uint))
  (match (map-get? buildings { building-id: building-id })
    building (is-eq tx-sender (get owner building))
    false
  )
)

;; Administrative Functions
(define-public (add-certifier (certifier principal) (org-name (string-ascii 100)) (license (string-ascii 50)))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (is-none (map-get? certifiers { certifier: certifier })) err-already-exists)
    (ok (map-set certifiers
      { certifier: certifier }
      {
        organization-name: org-name,
        license-number: license,
        authorized-at: burn-block-height,
        is-active: true
      }
    ))
  )
)

(define-public (remove-certifier (certifier principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (match (map-get? certifiers { certifier: certifier })
      certifier-data
        (ok (map-set certifiers
          { certifier: certifier }
          (merge certifier-data { is-active: false })
        ))
      err-not-found
    )
  )
)

;; Building Registration
(define-public (register-building 
  (building-name (string-ascii 100))
  (location (string-ascii 200))
  (building-type (string-ascii 50))
  (construction-year uint)
  (total-area uint)
)
  (let
    (
      (new-building-id (+ (var-get building-id-nonce) u1))
    )
    (asserts! (> total-area u0) err-invalid-metrics)
    (asserts! (>= construction-year u1900) err-invalid-metrics)
    (map-set buildings
      { building-id: new-building-id }
      {
        owner: tx-sender,
        building-name: building-name,
        location: location,
        building-type: building-type,
        construction-year: construction-year,
        total-area: total-area,
        registered-at: burn-block-height,
        is-active: true
      }
    )
    (var-set building-id-nonce new-building-id)
    (ok new-building-id)
  )
)

;; Update Building Information
(define-public (update-building-info
  (building-id uint)
  (building-name (string-ascii 100))
  (location (string-ascii 200))
)
  (begin
    (asserts! (is-building-owner building-id) err-unauthorized)
    (match (map-get? buildings { building-id: building-id })
      building
        (ok (map-set buildings
          { building-id: building-id }
          (merge building {
            building-name: building-name,
            location: location
          })
        ))
      err-not-found
    )
  )
)

;; Set Environmental Metrics
(define-public (set-environmental-metrics
  (building-id uint)
  (energy-efficiency uint)
  (water-conservation uint)
  (carbon-footprint uint)
  (renewable-energy uint)
  (waste-recycling uint)
  (air-quality uint)
)
  (begin
    (asserts! (or (is-building-owner building-id) (is-certifier tx-sender)) err-unauthorized)
    (asserts! (is-some (map-get? buildings { building-id: building-id })) err-not-found)
    (asserts! (<= energy-efficiency u100) err-invalid-metrics)
    (asserts! (<= water-conservation u100) err-invalid-metrics)
    (asserts! (<= renewable-energy u100) err-invalid-metrics)
    (asserts! (<= waste-recycling u100) err-invalid-metrics)
    (asserts! (<= air-quality u100) err-invalid-metrics)
    (ok (map-set environmental-metrics
      { building-id: building-id }
      {
        energy-efficiency-rating: energy-efficiency,
        water-conservation-score: water-conservation,
        carbon-footprint: carbon-footprint,
        renewable-energy-percentage: renewable-energy,
        waste-recycling-rate: waste-recycling,
        indoor-air-quality-score: air-quality,
        last-updated: burn-block-height
      }
    ))
  )
)

;; Issue Certification
(define-public (issue-certification
  (building-id uint)
  (cert-level uint)
  (validity-period uint)
  (cert-standard (string-ascii 50))
)
  (let
    (
      (new-cert-id (+ (var-get certification-id-nonce) u1))
      (expiry-block (+ burn-block-height validity-period))
    )
    (asserts! (is-certifier tx-sender) err-not-certifier)
    (asserts! (is-some (map-get? buildings { building-id: building-id })) err-not-found)
    (asserts! (is-none (map-get? building-certifications { building-id: building-id })) err-already-certified)
    (asserts! (and (>= cert-level level-bronze) (<= cert-level level-diamond)) err-invalid-level)
    (asserts! (> validity-period u0) err-invalid-certification)
    
    (map-set certifications
      { certification-id: new-cert-id }
      {
        building-id: building-id,
        certification-level: cert-level,
        issued-by: tx-sender,
        issued-at: burn-block-height,
        expires-at: expiry-block,
        status: status-active,
        certification-standard: cert-standard
      }
    )
    
    (map-set building-certifications
      { building-id: building-id }
      { certification-id: new-cert-id }
    )
    
    (increment-certification-level-count cert-level)
    (var-set certification-id-nonce new-cert-id)
    (var-set total-certified-buildings (+ (var-get total-certified-buildings) u1))
    (var-set total-active-certifications (+ (var-get total-active-certifications) u1))
    
    (log-audit-action building-id new-cert-id "CERTIFICATION_ISSUED" "Building received green certification")
    (ok new-cert-id)
  )
)

;; Renew Certification
(define-public (renew-certification
  (building-id uint)
  (validity-period uint)
)
  (let
    (
      (cert-mapping (unwrap! (map-get? building-certifications { building-id: building-id }) err-not-found))
      (cert-id (get certification-id cert-mapping))
      (certification (unwrap! (map-get? certifications { certification-id: cert-id }) err-not-found))
      (new-expiry (+ burn-block-height validity-period))
    )
    (asserts! (is-certifier tx-sender) err-not-certifier)
    (asserts! (is-eq (get status certification) status-active) err-invalid-certification)
    (asserts! (> validity-period u0) err-invalid-certification)
    
    (map-set certifications
      { certification-id: cert-id }
      (merge certification {
        expires-at: new-expiry,
        status: status-active
      })
    )
    
    (log-audit-action building-id cert-id "CERTIFICATION_RENEWED" "Certification period extended")
    (ok true)
  )
)

;; Upgrade Certification Level
(define-public (upgrade-certification-level
  (building-id uint)
  (new-level uint)
)
  (let
    (
      (cert-mapping (unwrap! (map-get? building-certifications { building-id: building-id }) err-not-found))
      (cert-id (get certification-id cert-mapping))
      (certification (unwrap! (map-get? certifications { certification-id: cert-id }) err-not-found))
      (current-level (get certification-level certification))
    )
    (asserts! (is-certifier tx-sender) err-not-certifier)
    (asserts! (is-eq (get status certification) status-active) err-invalid-certification)
    (asserts! (> new-level current-level) err-invalid-level)
    (asserts! (<= new-level level-diamond) err-invalid-level)
    
    (decrement-certification-level-count current-level)
    (increment-certification-level-count new-level)
    
    (map-set certifications
      { certification-id: cert-id }
      (merge certification { certification-level: new-level })
    )
    
    (log-audit-action building-id cert-id "LEVEL_UPGRADED" "Certification level improved")
    (ok true)
  )
)

;; Suspend Certification
(define-public (suspend-certification (building-id uint))
  (let
    (
      (cert-mapping (unwrap! (map-get? building-certifications { building-id: building-id }) err-not-found))
      (cert-id (get certification-id cert-mapping))
      (certification (unwrap! (map-get? certifications { certification-id: cert-id }) err-not-found))
    )
    (asserts! (is-certifier tx-sender) err-not-certifier)
    (asserts! (is-eq (get status certification) status-active) err-invalid-certification)
    
    (map-set certifications
      { certification-id: cert-id }
      (merge certification { status: status-suspended })
    )
    
    (var-set total-active-certifications (- (var-get total-active-certifications) u1))
    (log-audit-action building-id cert-id "CERTIFICATION_SUSPENDED" "Temporarily suspended due to compliance review")
    (ok true)
  )
)

;; Revoke Certification
(define-public (revoke-certification (building-id uint) (reason (string-ascii 500)))
  (let
    (
      (cert-mapping (unwrap! (map-get? building-certifications { building-id: building-id }) err-not-found))
      (cert-id (get certification-id cert-mapping))
      (certification (unwrap! (map-get? certifications { certification-id: cert-id }) err-not-found))
      (current-status (get status certification))
    )
    (asserts! (is-certifier tx-sender) err-not-certifier)
    (asserts! (not (is-eq current-status status-revoked)) err-invalid-certification)
    
    (if (is-eq current-status status-active)
      (var-set total-active-certifications (- (var-get total-active-certifications) u1))
      true
    )
    
    (decrement-certification-level-count (get certification-level certification))
    
    (map-set certifications
      { certification-id: cert-id }
      (merge certification { status: status-revoked })
    )
    
    (log-audit-action building-id cert-id "CERTIFICATION_REVOKED" reason)
    (ok true)
  )
)

;; Reactivate Suspended Certification
(define-public (reactivate-certification (building-id uint))
  (let
    (
      (cert-mapping (unwrap! (map-get? building-certifications { building-id: building-id }) err-not-found))
      (cert-id (get certification-id cert-mapping))
      (certification (unwrap! (map-get? certifications { certification-id: cert-id }) err-not-found))
    )
    (asserts! (is-certifier tx-sender) err-not-certifier)
    (asserts! (is-eq (get status certification) status-suspended) err-certification-suspended)
    (asserts! (< burn-block-height (get expires-at certification)) err-certification-expired)
    
    (map-set certifications
      { certification-id: cert-id }
      (merge certification { status: status-active })
    )
    
    (var-set total-active-certifications (+ (var-get total-active-certifications) u1))
    (log-audit-action building-id cert-id "CERTIFICATION_REACTIVATED" "Compliance requirements met")
    (ok true)
  )
)

;; Helper Functions
(define-private (log-audit-action
  (building-id uint)
  (cert-id uint)
  (action (string-ascii 50))
  (notes (string-ascii 500))
)
  (let
    (
      (new-audit-id (+ (var-get audit-id-nonce) u1))
    )
    (map-set audit-log
      { audit-id: new-audit-id }
      {
        building-id: building-id,
        certification-id: cert-id,
        auditor: tx-sender,
        action: action,
        timestamp: burn-block-height,
        notes: notes
      }
    )
    (var-set audit-id-nonce new-audit-id)
    true
  )
)

(define-private (increment-certification-level-count (level uint))
  (let
    (
      (current-count (default-to u0 (get count (map-get? certification-counts-by-level { level: level }))))
    )
    (map-set certification-counts-by-level
      { level: level }
      { count: (+ current-count u1) }
    )
  )
)

(define-private (decrement-certification-level-count (level uint))
  (let
    (
      (current-count (default-to u0 (get count (map-get? certification-counts-by-level { level: level }))))
    )
    (map-set certification-counts-by-level
      { level: level }
      { count: (if (> current-count u0) (- current-count u1) u0) }
    )
  )
)

;; Read-Only Functions
(define-read-only (get-building-details (building-id uint))
  (ok (map-get? buildings { building-id: building-id }))
)

(define-read-only (get-certification-details (certification-id uint))
  (ok (map-get? certifications { certification-id: certification-id }))
)

(define-read-only (get-building-certification (building-id uint))
  (match (map-get? building-certifications { building-id: building-id })
    cert-mapping
      (ok (map-get? certifications { certification-id: (get certification-id cert-mapping) }))
    (ok none)
  )
)

(define-read-only (get-environmental-metrics (building-id uint))
  (ok (map-get? environmental-metrics { building-id: building-id }))
)

(define-read-only (get-audit-entry (audit-id uint))
  (ok (map-get? audit-log { audit-id: audit-id }))
)

(define-read-only (get-certifier-info (certifier principal))
  (ok (map-get? certifiers { certifier: certifier }))
)

(define-read-only (verify-certification (building-id uint))
  (match (map-get? building-certifications { building-id: building-id })
    cert-mapping
      (match (map-get? certifications { certification-id: (get certification-id cert-mapping) })
        certification
          (ok {
            is-valid: (and 
              (is-eq (get status certification) status-active)
              (< burn-block-height (get expires-at certification))
            ),
            level: (get certification-level certification),
            expires-at: (get expires-at certification),
            status: (get status certification)
          })
        (ok { is-valid: false, level: u0, expires-at: u0, status: u0 })
      )
    (ok { is-valid: false, level: u0, expires-at: u0, status: u0 })
  )
)

(define-read-only (get-certification-count-by-level (level uint))
  (ok (default-to u0 (get count (map-get? certification-counts-by-level { level: level }))))
)

(define-read-only (get-total-certified-buildings)
  (ok (var-get total-certified-buildings))
)

(define-read-only (get-total-active-certifications)
  (ok (var-get total-active-certifications))
)

(define-read-only (get-contract-stats)
  (ok {
    total-buildings: (var-get building-id-nonce),
    total-certifications: (var-get certification-id-nonce),
    total-certified: (var-get total-certified-buildings),
    active-certifications: (var-get total-active-certifications),
    total-audits: (var-get audit-id-nonce)
  })
)

;; title: green-building-cert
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

