;; New Year Resolution Decay Rate Contract
;; Tracks gym membership activity and calculates decay metrics

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-timestamp (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-invalid-input (err u105))

;; Define decay thresholds in days
(define-constant decay-threshold-mild u7)      ;; 7 days - mild decay
(define-constant decay-threshold-moderate u14)  ;; 14 days - moderate decay
(define-constant decay-threshold-severe u30)    ;; 30 days - severe decay
(define-constant decay-threshold-critical u60)  ;; 60 days - critical decay (membership becomes door card)

;; Data Variables
(define-data-var total-memberships uint u0)
(define-data-var total-checkins uint u0)
(define-data-var dormant-memberships uint u0)

;; Data Maps
;; Store membership information
(define-map memberships
  { user: principal, membership-id: (string-ascii 100) }
  {
    start-timestamp: uint,
    last-checkin: uint,
    total-checkins: uint,
    is-active: bool,
    gym-name: (string-ascii 50)
  }
)

;; Store checkin history
(define-map checkin-history
  { user: principal, membership-id: (string-ascii 100), checkin-number: uint }
  {
    timestamp: uint,
    day-number: uint
  }
)

;; Store user's membership count
(define-map user-membership-count
  { user: principal }
  { count: uint }
)

;; Store decay statistics
(define-map decay-stats
  { user: principal, membership-id: (string-ascii 100) }
  {
    current-decay-level: uint,
    days-since-last-activity: uint,
    decay-rate-percentage: uint,
    last-calculated: uint
  }
)

;; Read-only functions

;; Get membership details
(define-read-only (get-membership (user principal) (membership-id (string-ascii 100)))
  (map-get? memberships { user: user, membership-id: membership-id })
)

;; Get decay statistics
(define-read-only (get-decay-stats (user principal) (membership-id (string-ascii 100)))
  (map-get? decay-stats { user: user, membership-id: membership-id })
)

;; Calculate days since last checkin
(define-read-only (calculate-days-since-checkin (user principal) (membership-id (string-ascii 100)) (current-timestamp uint))
  (let
    (
      (membership (unwrap! (get-membership user membership-id) err-not-found))
      (last-checkin (get last-checkin membership))
      (seconds-elapsed (- current-timestamp last-checkin))
      (days-elapsed (/ seconds-elapsed u86400))
    )
    (ok days-elapsed)
  )
)

;; Determine decay level based on days inactive
(define-read-only (get-decay-level (days-inactive uint))
  (if (<= days-inactive decay-threshold-mild)
    u0  ;; No decay
    (if (<= days-inactive decay-threshold-moderate)
      u1  ;; Mild decay
      (if (<= days-inactive decay-threshold-severe)
        u2  ;; Moderate decay
        (if (<= days-inactive decay-threshold-critical)
          u3  ;; Severe decay
          u4  ;; Critical decay - door card status
        )
      )
    )
  )
)

;; Calculate decay rate percentage (0-100)
(define-read-only (calculate-decay-percentage (days-inactive uint))
  (if (>= days-inactive decay-threshold-critical)
    u100  ;; 100% decay - full door card status
    (let
      ((percentage (/ (* days-inactive u100) decay-threshold-critical)))
      (if (> percentage u100) u100 percentage)
    )
  )
)

;; Check if membership is dormant
(define-read-only (is-membership-dormant (user principal) (membership-id (string-ascii 100)) (current-timestamp uint))
  (let
    ((days-result (calculate-days-since-checkin user membership-id current-timestamp)))
    (match days-result
      days-value (ok (>= days-value decay-threshold-critical))
      error-value (err error-value)
    )
  )
)

;; Get total memberships
(define-read-only (get-total-memberships)
  (ok (var-get total-memberships))
)

;; Get total checkins
(define-read-only (get-total-checkins)
  (ok (var-get total-checkins))
)

;; Get dormant memberships count
(define-read-only (get-dormant-memberships)
  (ok (var-get dormant-memberships))
)

;; Get checkin from history
(define-read-only (get-checkin-history (user principal) (membership-id (string-ascii 100)) (checkin-number uint))
  (map-get? checkin-history { user: user, membership-id: membership-id, checkin-number: checkin-number })
)

;; Get user membership count
(define-read-only (get-user-membership-count (user principal))
  (default-to { count: u0 } (map-get? user-membership-count { user: user }))
)

;; Public functions

;; Register a new gym membership
(define-public (register-membership (membership-id (string-ascii 100)) (start-timestamp uint) (gym-name (string-ascii 50)))
  (let
    (
      (user tx-sender)
      (existing (get-membership user membership-id))
    )
    ;; Check if membership already exists
    (asserts! (is-none existing) err-already-exists)
    ;; Validate timestamp
    (asserts! (> start-timestamp u0) err-invalid-timestamp)
    
    ;; Store membership
    (map-set memberships
      { user: user, membership-id: membership-id }
      {
        start-timestamp: start-timestamp,
        last-checkin: start-timestamp,
        total-checkins: u0,
        is-active: true,
        gym-name: gym-name
      }
    )
    
    ;; Initialize decay stats
    (map-set decay-stats
      { user: user, membership-id: membership-id }
      {
        current-decay-level: u0,
        days-since-last-activity: u0,
        decay-rate-percentage: u0,
        last-calculated: start-timestamp
      }
    )
    
    ;; Update counters
    (var-set total-memberships (+ (var-get total-memberships) u1))
    
    ;; Update user membership count
    (let
      ((current-count (get count (get-user-membership-count user))))
      (map-set user-membership-count
        { user: user }
        { count: (+ current-count u1) }
      )
    )
    
    (ok true)
  )
)

;; Record a gym checkin
(define-public (record-checkin (membership-id (string-ascii 100)) (checkin-timestamp uint))
  (let
    (
      (user tx-sender)
      (membership (unwrap! (get-membership user membership-id) err-not-found))
      (current-checkins (get total-checkins membership))
      (new-checkin-count (+ current-checkins u1))
    )
    ;; Validate membership is active
    (asserts! (get is-active membership) err-unauthorized)
    ;; Validate timestamp
    (asserts! (> checkin-timestamp (get last-checkin membership)) err-invalid-timestamp)
    
    ;; Update membership with new checkin
    (map-set memberships
      { user: user, membership-id: membership-id }
      (merge membership {
        last-checkin: checkin-timestamp,
        total-checkins: new-checkin-count
      })
    )
    
    ;; Store checkin in history
    (map-set checkin-history
      { user: user, membership-id: membership-id, checkin-number: new-checkin-count }
      {
        timestamp: checkin-timestamp,
        day-number: (/ (- checkin-timestamp (get start-timestamp membership)) u86400)
      }
    )
    
    ;; Update total checkins counter
    (var-set total-checkins (+ (var-get total-checkins) u1))
    
    ;; Reset decay stats since there's activity
    (map-set decay-stats
      { user: user, membership-id: membership-id }
      {
        current-decay-level: u0,
        days-since-last-activity: u0,
        decay-rate-percentage: u0,
        last-calculated: checkin-timestamp
      }
    )
    
    (ok new-checkin-count)
  )
)

;; Update decay statistics for a membership
(define-public (update-decay-stats (membership-id (string-ascii 100)) (current-timestamp uint))
  (let
    (
      (user tx-sender)
      (membership (unwrap! (get-membership user membership-id) err-not-found))
      (days-inactive-result (unwrap! (calculate-days-since-checkin user membership-id current-timestamp) err-invalid-timestamp))
      (decay-level (get-decay-level days-inactive-result))
      (decay-percentage (calculate-decay-percentage days-inactive-result))
    )
    ;; Update decay statistics
    (map-set decay-stats
      { user: user, membership-id: membership-id }
      {
        current-decay-level: decay-level,
        days-since-last-activity: days-inactive-result,
        decay-rate-percentage: decay-percentage,
        last-calculated: current-timestamp
      }
    )
    
    ;; Update dormant count if needed
    (if (>= days-inactive-result decay-threshold-critical)
      (begin
        (if (get is-active membership)
          (begin
            (var-set dormant-memberships (+ (var-get dormant-memberships) u1))
            (map-set memberships
              { user: user, membership-id: membership-id }
              (merge membership { is-active: false })
            )
          )
          true
        )
        (ok true)
      )
      (ok true)
    )
  )
)

;; Deactivate a membership
(define-public (deactivate-membership (membership-id (string-ascii 100)))
  (let
    (
      (user tx-sender)
      (membership (unwrap! (get-membership user membership-id) err-not-found))
    )
    ;; Check if already inactive
    (asserts! (get is-active membership) err-invalid-input)
    
    ;; Update membership status
    (map-set memberships
      { user: user, membership-id: membership-id }
      (merge membership { is-active: false })
    )
    
    (ok true)
  )
)

;; Reactivate a membership
(define-public (reactivate-membership (membership-id (string-ascii 100)) (reactivation-timestamp uint))
  (let
    (
      (user tx-sender)
      (membership (unwrap! (get-membership user membership-id) err-not-found))
    )
    ;; Check if already active
    (asserts! (not (get is-active membership)) err-invalid-input)
    
    ;; Update membership status and reset last checkin
    (map-set memberships
      { user: user, membership-id: membership-id }
      (merge membership {
        is-active: true,
        last-checkin: reactivation-timestamp
      })
    )
    
    ;; Reset decay stats
    (map-set decay-stats
      { user: user, membership-id: membership-id }
      {
        current-decay-level: u0,
        days-since-last-activity: u0,
        decay-rate-percentage: u0,
        last-calculated: reactivation-timestamp
      }
    )
    
    (ok true)
  )
)

;; title: new-year-resolution-decay-rate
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

