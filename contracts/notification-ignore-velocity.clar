;; Notification Ignore Velocity Contract
;; Measures how quickly users dismiss fitness app notifications

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-input (err u202))
(define-constant err-invalid-timestamp (err u203))
(define-constant err-unauthorized (err u204))

;; Velocity thresholds in seconds
(define-constant instant-dismiss u3)        ;; 0-3 seconds - instant dismiss
(define-constant quick-dismiss u10)         ;; 3-10 seconds - quick dismiss
(define-constant normal-dismiss u30)        ;; 10-30 seconds - normal dismiss
(define-constant slow-dismiss u60)          ;; 30-60 seconds - slow response
;; > 60 seconds - engaged or very slow

;; Response type constants
(define-constant response-dismissed u1)
(define-constant response-engaged u2)
(define-constant response-ignored u3)

;; Data Variables
(define-data-var total-notifications uint u0)
(define-data-var total-dismissals uint u0)
(define-data-var total-engagements uint u0)
(define-data-var instant-dismiss-count uint u0)

;; Data Maps

;; Store notification logs
(define-map notification-logs
  { user: principal, notification-id: uint }
  {
    sent-timestamp: uint,
    response-timestamp: uint,
    response-time-seconds: uint,
    response-type: uint,
    notification-type: (string-ascii 50)
  }
)

;; Store user notification statistics
(define-map user-stats
  { user: principal }
  {
    total-notifications: uint,
    total-dismissed: uint,
    total-engaged: uint,
    average-response-time: uint,
    fastest-dismiss: uint,
    slowest-dismiss: uint,
    dismiss-streak: uint
  }
)

;; Store velocity analysis
(define-map velocity-analysis
  { user: principal }
  {
    instant-dismissals: uint,
    quick-dismissals: uint,
    normal-dismissals: uint,
    slow-responses: uint,
    engagement-rate: uint,
    fatigue-score: uint
  }
)

;; Store daily notification patterns
(define-map daily-patterns
  { user: principal, day: uint }
  {
    notifications-sent: uint,
    notifications-dismissed: uint,
    average-velocity: uint
  }
)

;; Track user's notification counter
(define-map user-notification-counter
  { user: principal }
  { counter: uint }
)

;; Read-only functions

;; Get notification log
(define-read-only (get-notification-log (user principal) (notification-id uint))
  (map-get? notification-logs { user: user, notification-id: notification-id })
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (map-get? user-stats { user: user })
)

;; Get velocity analysis
(define-read-only (get-velocity-analysis (user principal))
  (map-get? velocity-analysis { user: user })
)

;; Get daily pattern
(define-read-only (get-daily-pattern (user principal) (day uint))
  (map-get? daily-patterns { user: user, day: day })
)

;; Calculate response time in seconds
(define-read-only (calculate-response-time (sent-timestamp uint) (response-timestamp uint))
  (if (>= response-timestamp sent-timestamp)
    (ok (- response-timestamp sent-timestamp))
    (err err-invalid-timestamp)
  )
)

;; Determine velocity category
(define-read-only (get-velocity-category (response-time uint))
  (if (<= response-time instant-dismiss)
    u1  ;; Instant dismiss
    (if (<= response-time quick-dismiss)
      u2  ;; Quick dismiss
      (if (<= response-time normal-dismiss)
        u3  ;; Normal dismiss
        (if (<= response-time slow-dismiss)
          u4  ;; Slow response
          u5  ;; Very slow or engaged
        )
      )
    )
  )
)

;; Calculate fatigue score (0-100, higher = more fatigued)
(define-read-only (calculate-fatigue-score (user principal))
  (let
    (
      (stats (default-to 
        { total-notifications: u0, total-dismissed: u0, total-engaged: u0, average-response-time: u0, fastest-dismiss: u0, slowest-dismiss: u0, dismiss-streak: u0 }
        (get-user-stats user)
      ))
      (velocity (default-to
        { instant-dismissals: u0, quick-dismissals: u0, normal-dismissals: u0, slow-responses: u0, engagement-rate: u0, fatigue-score: u0 }
        (get-velocity-analysis user)
      ))
      (total (get total-notifications stats))
    )
    (if (is-eq total u0)
      u0
      (let
        (
          (dismiss-rate (/ (* (get total-dismissed stats) u100) total))
          (instant-rate (/ (* (get instant-dismissals velocity) u100) total))
          (streak-factor (if (> (get dismiss-streak stats) u10) u20 u0))
          (fatigue (+ (+ dismiss-rate instant-rate) streak-factor))
        )
        (if (> fatigue u100) u100 fatigue)
      )
    )
  )
)

;; Get total notifications
(define-read-only (get-total-notifications)
  (ok (var-get total-notifications))
)

;; Get total dismissals
(define-read-only (get-total-dismissals)
  (ok (var-get total-dismissals))
)

;; Get total engagements
(define-read-only (get-total-engagements)
  (ok (var-get total-engagements))
)

;; Get instant dismiss count
(define-read-only (get-instant-dismiss-count)
  (ok (var-get instant-dismiss-count))
)

;; Get user notification counter
(define-read-only (get-user-notification-counter (user principal))
  (default-to { counter: u0 } (map-get? user-notification-counter { user: user }))
)

;; Public functions

;; Log a notification and its response
(define-public (log-notification 
    (sent-timestamp uint) 
    (response-timestamp uint) 
    (response-type uint)
    (notification-type (string-ascii 50))
  )
  (let
    (
      (user tx-sender)
      (counter-data (get-user-notification-counter user))
      (notification-id (+ (get counter counter-data) u1))
      (response-time-result (unwrap! (calculate-response-time sent-timestamp response-timestamp) err-invalid-timestamp))
    )
    ;; Validate response type
    (asserts! (or (is-eq response-type response-dismissed) 
                   (or (is-eq response-type response-engaged) 
                       (is-eq response-type response-ignored)))
              err-invalid-input)
    
    ;; Store notification log
    (map-set notification-logs
      { user: user, notification-id: notification-id }
      {
        sent-timestamp: sent-timestamp,
        response-timestamp: response-timestamp,
        response-time-seconds: response-time-result,
        response-type: response-type,
        notification-type: notification-type
      }
    )
    
    ;; Update user notification counter
    (map-set user-notification-counter
      { user: user }
      { counter: notification-id }
    )
    
    ;; Update global counters
    (var-set total-notifications (+ (var-get total-notifications) u1))
    (if (is-eq response-type response-dismissed)
      (var-set total-dismissals (+ (var-get total-dismissals) u1))
      (if (is-eq response-type response-engaged)
        (var-set total-engagements (+ (var-get total-engagements) u1))
        true
      )
    )
    
    ;; Update instant dismiss counter if applicable
    (if (and (is-eq response-type response-dismissed) (<= response-time-result instant-dismiss))
      (var-set instant-dismiss-count (+ (var-get instant-dismiss-count) u1))
      true
    )
    
    ;; Update user stats
    (unwrap-panic (update-user-statistics user notification-id response-time-result response-type))
    
    ;; Update velocity analysis
    (unwrap-panic (update-velocity-metrics user response-time-result response-type))
    
    (ok notification-id)
  )
)

;; Update user statistics
(define-private (update-user-statistics (user principal) (notification-id uint) (response-time uint) (response-type uint))
  (let
    (
      (current-stats (default-to
        { total-notifications: u0, total-dismissed: u0, total-engaged: u0, average-response-time: u0, fastest-dismiss: u0, slowest-dismiss: u0, dismiss-streak: u0 }
        (get-user-stats user)
      ))
      (new-total (+ (get total-notifications current-stats) u1))
      (new-dismissed (if (is-eq response-type response-dismissed) (+ (get total-dismissed current-stats) u1) (get total-dismissed current-stats)))
      (new-engaged (if (is-eq response-type response-engaged) (+ (get total-engaged current-stats) u1) (get total-engaged current-stats)))
      (new-avg (/ (+ (* (get average-response-time current-stats) (get total-notifications current-stats)) response-time) new-total))
      (new-fastest (if (or (is-eq (get fastest-dismiss current-stats) u0) (< response-time (get fastest-dismiss current-stats)))
                      response-time
                      (get fastest-dismiss current-stats)))
      (new-slowest (if (> response-time (get slowest-dismiss current-stats)) response-time (get slowest-dismiss current-stats)))
      (new-streak (if (is-eq response-type response-dismissed) (+ (get dismiss-streak current-stats) u1) u0))
    )
    (map-set user-stats
      { user: user }
      {
        total-notifications: new-total,
        total-dismissed: new-dismissed,
        total-engaged: new-engaged,
        average-response-time: new-avg,
        fastest-dismiss: new-fastest,
        slowest-dismiss: new-slowest,
        dismiss-streak: new-streak
      }
    )
    (ok true)
  )
)

;; Update velocity metrics
(define-private (update-velocity-metrics (user principal) (response-time uint) (response-type uint))
  (let
    (
      (current-velocity (default-to
        { instant-dismissals: u0, quick-dismissals: u0, normal-dismissals: u0, slow-responses: u0, engagement-rate: u0, fatigue-score: u0 }
        (get-velocity-analysis user)
      ))
      (velocity-cat (get-velocity-category response-time))
      (new-instant (if (is-eq velocity-cat u1) (+ (get instant-dismissals current-velocity) u1) (get instant-dismissals current-velocity)))
      (new-quick (if (is-eq velocity-cat u2) (+ (get quick-dismissals current-velocity) u1) (get quick-dismissals current-velocity)))
      (new-normal (if (is-eq velocity-cat u3) (+ (get normal-dismissals current-velocity) u1) (get normal-dismissals current-velocity)))
      (new-slow (if (>= velocity-cat u4) (+ (get slow-responses current-velocity) u1) (get slow-responses current-velocity)))
      (stats (unwrap-panic (get-user-stats user)))
      (new-engagement-rate (if (> (get total-notifications stats) u0)
                             (/ (* (get total-engaged stats) u100) (get total-notifications stats))
                             u0))
      (new-fatigue (calculate-fatigue-score user))
    )
    (map-set velocity-analysis
      { user: user }
      {
        instant-dismissals: new-instant,
        quick-dismissals: new-quick,
        normal-dismissals: new-normal,
        slow-responses: new-slow,
        engagement-rate: new-engagement-rate,
        fatigue-score: new-fatigue
      }
    )
    (ok true)
  )
)

;; Update daily pattern
(define-public (update-daily-pattern (day uint) (notifications-sent uint))
  (let
    (
      (user tx-sender)
      (current-pattern (default-to
        { notifications-sent: u0, notifications-dismissed: u0, average-velocity: u0 }
        (get-daily-pattern user day)
      ))
    )
    (map-set daily-patterns
      { user: user, day: day }
      (merge current-pattern { notifications-sent: notifications-sent })
    )
    (ok true)
  )
)

;; Batch log multiple notifications (for efficiency)
(define-public (batch-log-notifications 
    (sent-timestamp uint)
    (response-timestamps (list 10 uint))
    (response-types (list 10 uint))
    (notification-type (string-ascii 50))
  )
  (let
    ((user tx-sender))
    (ok (fold batch-process-notification
      response-timestamps
      { user: user, sent: sent-timestamp, types: response-types, notif-type: notification-type, index: u0, success: true }
    ))
  )
)

;; Helper function for batch processing
(define-private (batch-process-notification 
    (response-timestamp uint)
    (context { user: principal, sent: uint, types: (list 10 uint), notif-type: (string-ascii 50), index: uint, success: bool })
  )
  (let
    (
      (response-type (default-to response-ignored (element-at (get types context) (get index context))))
    )
    (begin
      (unwrap-panic (log-notification (get sent context) response-timestamp response-type (get notif-type context)))
      (merge context { index: (+ (get index context) u1) })
    )
  )
)

;; Reset user statistics (for testing or user request)
(define-public (reset-user-stats)
  (let
    ((user tx-sender))
    (map-set user-stats
      { user: user }
      {
        total-notifications: u0,
        total-dismissed: u0,
        total-engaged: u0,
        average-response-time: u0,
        fastest-dismiss: u0,
        slowest-dismiss: u0,
        dismiss-streak: u0
      }
    )
    (map-set velocity-analysis
      { user: user }
      {
        instant-dismissals: u0,
        quick-dismissals: u0,
        normal-dismissals: u0,
        slow-responses: u0,
        engagement-rate: u0,
        fatigue-score: u0
      }
    )
    (ok true)
  )
)

