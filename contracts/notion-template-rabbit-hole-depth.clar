;; title: notion-template-rabbit-hole-depth
;; version: 1.0.0
;; summary: Tracks hours spent customizing dashboards that will be abandoned by Friday
;; description: A smart contract to measure time spent on Notion template customization
;;              versus actual productive work. Records user activity, templates created,
;;              and provides statistical insights into productivity theater.

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INVALID_TIME (err u101))
(define-constant ERR_INVALID_TEMPLATE_COUNT (err u102))
(define-constant ERR_USER_NOT_FOUND (err u103))
(define-constant ERR_OVERFLOW (err u104))
(define-constant ERR_INVALID_DASHBOARD_ID (err u105))
(define-constant MAX_TIME_PER_SESSION u43200) ;; 12 hours in minutes
(define-constant MAX_TEMPLATES_PER_USER u10000)
(define-constant ABANDONMENT_THRESHOLD u3) ;; Days until predicted abandonment

;; Data Variables
(define-data-var total-users uint u0)
(define-data-var total-customization-time uint u0)
(define-data-var total-templates-created uint u0)
(define-data-var total-dashboards-configured uint u0)
(define-data-var contract-paused bool false)

;; Data Maps
(define-map user-stats
  principal
  {
    total-time-spent: uint,
    templates-created: uint,
    dashboards-configured: uint,
    last-activity-block: uint,
    abandonment-count: uint,
    first-activity-block: uint
  }
)

(define-map customization-sessions
  { user: principal, session-id: uint }
  {
    time-spent: uint,
    stacks-block-height: uint,
    abandoned: bool,
    template-type: (string-ascii 50)
  }
)

(define-map user-session-counter
  principal
  uint
)

(define-map dashboard-configurations
  { user: principal, dashboard-id: uint }
  {
    config-time: uint,
    complexity-score: uint,
    still-in-use: bool,
    created-at-block: uint
  }
)

(define-map leaderboard-rankings
  principal
  uint
)

;; Private Functions

(define-private (calculate-abandonment-risk (user principal))
  (let (
    (stats (unwrap! (map-get? user-stats user) u0))
    (abandonment-rate (get abandonment-count stats))
    (total-dashboards (get dashboards-configured stats))
  )
    (if (> total-dashboards u0)
      (* (/ (* abandonment-rate u100) total-dashboards) u1)
      u0
    )
  )
)

(define-private (update-leaderboard (user principal) (new-time uint))
  (begin
    (map-set leaderboard-rankings user new-time)
    true
  )
)

(define-private (is-valid-time (time-minutes uint))
  (and (> time-minutes u0) (<= time-minutes MAX_TIME_PER_SESSION))
)

(define-private (increment-total-users)
  (begin
    (var-set total-users (+ (var-get total-users) u1))
    true
  )
)

(define-private (safe-add (a uint) (b uint))
  (let ((result (+ a b)))
    (if (>= result a)
      (ok result)
      ERR_OVERFLOW
    )
  )
)

;; Public Functions

(define-public (log-customization-time (time-minutes uint) (template-type (string-ascii 50)))
  (let (
    (user tx-sender)
    (current-stats (default-to 
      {
        total-time-spent: u0,
        templates-created: u0,
        dashboards-configured: u0,
        last-activity-block: u0,
        abandonment-count: u0,
        first-activity-block: stacks-block-height
      }
      (map-get? user-stats user)
    ))
    (session-id (default-to u0 (map-get? user-session-counter user)))
    (new-total-time (try! (safe-add (get total-time-spent current-stats) time-minutes)))
  )
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (is-valid-time time-minutes) ERR_INVALID_TIME)
    
    ;; Initialize user if first time
    (if (is-eq (get total-time-spent current-stats) u0)
      (increment-total-users)
      true
    )
    
    ;; Update user stats
    (map-set user-stats user
      (merge current-stats {
        total-time-spent: new-total-time,
        last-activity-block: stacks-block-height
      })
    )
    
    ;; Record customization session
    (map-set customization-sessions
      { user: user, session-id: (+ session-id u1) }
      {
        time-spent: time-minutes,
        stacks-block-height: stacks-block-height,
        abandoned: false,
        template-type: template-type
      }
    )
    
    ;; Update session counter
    (map-set user-session-counter user (+ session-id u1))
    
    ;; Update global stats
    (var-set total-customization-time (+ (var-get total-customization-time) time-minutes))
    
    ;; Update leaderboard
    (update-leaderboard user new-total-time)
    
    (ok new-total-time)
  )
)

(define-public (create-template)
  (let (
    (user tx-sender)
    (current-stats (unwrap! (map-get? user-stats user) ERR_USER_NOT_FOUND))
    (new-template-count (+ (get templates-created current-stats) u1))
  )
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (<= new-template-count MAX_TEMPLATES_PER_USER) ERR_INVALID_TEMPLATE_COUNT)
    
    (map-set user-stats user
      (merge current-stats {
        templates-created: new-template-count
      })
    )
    
    (var-set total-templates-created (+ (var-get total-templates-created) u1))
    
    (ok new-template-count)
  )
)

(define-public (configure-dashboard (time-minutes uint) (complexity uint))
  (let (
    (user tx-sender)
    (current-stats (unwrap! (map-get? user-stats user) ERR_USER_NOT_FOUND))
    (dashboard-id (get dashboards-configured current-stats))
    (new-dashboard-count (+ dashboard-id u1))
  )
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (is-valid-time time-minutes) ERR_INVALID_TIME)
    (asserts! (<= complexity u10) ERR_INVALID_DASHBOARD_ID)
    
    (map-set dashboard-configurations
      { user: user, dashboard-id: new-dashboard-count }
      {
        config-time: time-minutes,
        complexity-score: complexity,
        still-in-use: true,
        created-at-block: stacks-block-height
      }
    )
    
    (map-set user-stats user
      (merge current-stats {
        dashboards-configured: new-dashboard-count
      })
    )
    
    (var-set total-dashboards-configured (+ (var-get total-dashboards-configured) u1))
    
    (ok new-dashboard-count)
  )
)

(define-public (mark-dashboard-abandoned (dashboard-id uint))
  (let (
    (user tx-sender)
    (dashboard (unwrap! (map-get? dashboard-configurations { user: user, dashboard-id: dashboard-id }) ERR_INVALID_DASHBOARD_ID))
    (current-stats (unwrap! (map-get? user-stats user) ERR_USER_NOT_FOUND))
  )
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (get still-in-use dashboard) ERR_INVALID_DASHBOARD_ID)
    
    (map-set dashboard-configurations
      { user: user, dashboard-id: dashboard-id }
      (merge dashboard { still-in-use: false })
    )
    
    (map-set user-stats user
      (merge current-stats {
        abandonment-count: (+ (get abandonment-count current-stats) u1)
      })
    )
    
    (ok true)
  )
)

(define-public (toggle-contract-pause)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set contract-paused (not (var-get contract-paused)))
    (ok (var-get contract-paused))
  )
)

;; Read-Only Functions

(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-stats user))
)

(define-read-only (get-customization-session (user principal) (session-id uint))
  (ok (map-get? customization-sessions { user: user, session-id: session-id }))
)

(define-read-only (get-dashboard-config (user principal) (dashboard-id uint))
  (ok (map-get? dashboard-configurations { user: user, dashboard-id: dashboard-id }))
)

(define-read-only (get-global-stats)
  (ok {
    total-users: (var-get total-users),
    total-customization-time: (var-get total-customization-time),
    total-templates-created: (var-get total-templates-created),
    total-dashboards-configured: (var-get total-dashboards-configured)
  })
)

(define-read-only (get-abandonment-risk (user principal))
  (ok (calculate-abandonment-risk user))
)

(define-read-only (get-leaderboard-position (user principal))
  (ok (map-get? leaderboard-rankings user))
)

(define-read-only (get-user-session-count (user principal))
  (ok (map-get? user-session-counter user))
)

(define-read-only (is-contract-paused)
  (ok (var-get contract-paused))
)

(define-read-only (get-contract-owner)
  (ok CONTRACT_OWNER)
)

