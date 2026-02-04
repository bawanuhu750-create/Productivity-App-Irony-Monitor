;; title: todo-app-migration-frequency
;; version: 1.0.0
;; summary: Counts switches between Todoist, TickTick, and plain paper
;; description: A smart contract that tracks the eternal cycle of switching between
;;              different task management applications. Records migration events,
;;              time invested in each tool, and analyzes tool-switching patterns.

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u200))
(define-constant ERR_INVALID_MIGRATION (err u201))
(define-constant ERR_USER_NOT_FOUND (err u202))
(define-constant ERR_INVALID_TIME (err u203))
(define-constant ERR_APP_NOT_FOUND (err u204))
(define-constant ERR_OVERFLOW (err u205))
(define-constant ERR_SAME_APP_MIGRATION (err u206))
(define-constant MAX_APP_NAME_LENGTH u50)
(define-constant MAX_TIME_INVESTMENT u86400) ;; 60 days in minutes
(define-constant MAX_MIGRATIONS_PER_USER u1000)
(define-constant SERIAL_MIGRATOR_THRESHOLD u10) ;; 10+ migrations = serial migrator

;; Data Variables
(define-data-var total-users uint u0)
(define-data-var total-migrations uint u0)
(define-data-var total-apps-tracked uint u0)
(define-data-var most-popular-app (string-ascii 50) "Todoist")
(define-data-var contract-paused bool false)

;; Data Maps
(define-map user-migration-stats
  principal
  {
    total-migrations: uint,
    current-app: (string-ascii 50),
    total-time-invested: uint,
    last-migration-block: uint,
    first-migration-block: uint,
    serial-migrator: bool
  }
)

(define-map migration-events
  { user: principal, migration-id: uint }
  {
    from-app: (string-ascii 50),
    to-app: (string-ascii 50),
    migration-time: uint,
    reason: (string-ascii 100),
    stacks-block-height: uint,
    success: bool
  }
)

(define-map app-usage-stats
  { user: principal, app-name: (string-ascii 50) }
  {
    time-spent: uint,
    times-used: uint,
    still-using: bool,
    first-used-block: uint,
    last-used-block: uint
  }
)

(define-map global-app-popularity
  (string-ascii 50)
  uint
)

(define-map user-migration-counter
  principal
  uint
)

(define-map migration-patterns
  { from-app: (string-ascii 50), to-app: (string-ascii 50) }
  uint
)

;; Private Functions

(define-private (is-valid-app-name (app-name (string-ascii 50)))
  (> (len app-name) u0)
)

(define-private (is-valid-time (time-minutes uint))
  (and (> time-minutes u0) (<= time-minutes MAX_TIME_INVESTMENT))
)

(define-private (update-app-popularity (app-name (string-ascii 50)))
  (let (
    (current-count (default-to u0 (map-get? global-app-popularity app-name)))
  )
    (map-set global-app-popularity app-name (+ current-count u1))
    true
  )
)

(define-private (increment-migration-pattern (from-app (string-ascii 50)) (to-app (string-ascii 50)))
  (let (
    (current-count (default-to u0 (map-get? migration-patterns { from-app: from-app, to-app: to-app })))
  )
    (map-set migration-patterns { from-app: from-app, to-app: to-app } (+ current-count u1))
    true
  )
)

(define-private (check-serial-migrator (migration-count uint))
  (>= migration-count SERIAL_MIGRATOR_THRESHOLD)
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

(define-public (record-migration (from-app (string-ascii 50)) (to-app (string-ascii 50)) (time-invested uint) (reason (string-ascii 100)))
  (let (
    (user tx-sender)
    (current-stats (default-to
      {
        total-migrations: u0,
        current-app: from-app,
        total-time-invested: u0,
        last-migration-block: u0,
        first-migration-block: stacks-block-height,
        serial-migrator: false
      }
      (map-get? user-migration-stats user)
    ))
    (migration-id (default-to u0 (map-get? user-migration-counter user)))
    (new-migration-count (+ (get total-migrations current-stats) u1))
    (new-total-time (try! (safe-add (get total-time-invested current-stats) time-invested)))
  )
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (is-valid-app-name from-app) ERR_INVALID_MIGRATION)
    (asserts! (is-valid-app-name to-app) ERR_INVALID_MIGRATION)
    (asserts! (not (is-eq from-app to-app)) ERR_SAME_APP_MIGRATION)
    (asserts! (is-valid-time time-invested) ERR_INVALID_TIME)
    (asserts! (<= new-migration-count MAX_MIGRATIONS_PER_USER) ERR_INVALID_MIGRATION)
    
    ;; Initialize user if first time
    (if (is-eq (get total-migrations current-stats) u0)
      (increment-total-users)
      true
    )
    
    ;; Update from-app usage stats
    (let (
      (from-app-stats (default-to
        {
          time-spent: u0,
          times-used: u0,
          still-using: true,
          first-used-block: stacks-block-height,
          last-used-block: stacks-block-height
        }
        (map-get? app-usage-stats { user: user, app-name: from-app })
      ))
    )
      (map-set app-usage-stats
        { user: user, app-name: from-app }
        (merge from-app-stats {
          still-using: false,
          last-used-block: stacks-block-height
        })
      )
    )
    
    ;; Update to-app usage stats
    (let (
      (to-app-stats (default-to
        {
          time-spent: u0,
          times-used: u0,
          still-using: false,
          first-used-block: stacks-block-height,
          last-used-block: stacks-block-height
        }
        (map-get? app-usage-stats { user: user, app-name: to-app })
      ))
    )
      (map-set app-usage-stats
        { user: user, app-name: to-app }
        (merge to-app-stats {
          time-spent: (+ (get time-spent to-app-stats) time-invested),
          times-used: (+ (get times-used to-app-stats) u1),
          still-using: true,
          last-used-block: stacks-block-height
        })
      )
    )
    
    ;; Record migration event
    (map-set migration-events
      { user: user, migration-id: (+ migration-id u1) }
      {
        from-app: from-app,
        to-app: to-app,
        migration-time: time-invested,
        reason: reason,
        stacks-block-height: stacks-block-height,
        success: true
      }
    )
    
    ;; Update user stats
    (map-set user-migration-stats user
      {
        total-migrations: new-migration-count,
        current-app: to-app,
        total-time-invested: new-total-time,
        last-migration-block: stacks-block-height,
        first-migration-block: (get first-migration-block current-stats),
        serial-migrator: (check-serial-migrator new-migration-count)
      }
    )
    
    ;; Update migration counter
    (map-set user-migration-counter user (+ migration-id u1))
    
    ;; Update global stats
    (var-set total-migrations (+ (var-get total-migrations) u1))
    (update-app-popularity to-app)
    (increment-migration-pattern from-app to-app)
    
    (ok new-migration-count)
  )
)

(define-public (update-app-time (app-name (string-ascii 50)) (additional-time uint))
  (let (
    (user tx-sender)
    (app-stats (unwrap! (map-get? app-usage-stats { user: user, app-name: app-name }) ERR_APP_NOT_FOUND))
    (new-time (try! (safe-add (get time-spent app-stats) additional-time)))
  )
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (is-valid-time additional-time) ERR_INVALID_TIME)
    
    (map-set app-usage-stats
      { user: user, app-name: app-name }
      (merge app-stats {
        time-spent: new-time,
        last-used-block: stacks-block-height
      })
    )
    
    (ok new-time)
  )
)

(define-public (mark-migration-failed (migration-id uint))
  (let (
    (user tx-sender)
    (migration (unwrap! (map-get? migration-events { user: user, migration-id: migration-id }) ERR_INVALID_MIGRATION))
  )
    (asserts! (not (var-get contract-paused)) ERR_UNAUTHORIZED)
    (asserts! (get success migration) ERR_INVALID_MIGRATION)
    
    (map-set migration-events
      { user: user, migration-id: migration-id }
      (merge migration { success: false })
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

(define-read-only (get-user-migration-stats (user principal))
  (ok (map-get? user-migration-stats user))
)

(define-read-only (get-migration-event (user principal) (migration-id uint))
  (ok (map-get? migration-events { user: user, migration-id: migration-id }))
)

(define-read-only (get-app-usage-stats (user principal) (app-name (string-ascii 50)))
  (ok (map-get? app-usage-stats { user: user, app-name: app-name }))
)

(define-read-only (get-app-popularity (app-name (string-ascii 50)))
  (ok (map-get? global-app-popularity app-name))
)

(define-read-only (get-migration-pattern (from-app (string-ascii 50)) (to-app (string-ascii 50)))
  (ok (map-get? migration-patterns { from-app: from-app, to-app: to-app }))
)

(define-read-only (get-user-migration-count (user principal))
  (ok (map-get? user-migration-counter user))
)

(define-read-only (is-serial-migrator (user principal))
  (ok 
    (match (map-get? user-migration-stats user)
      stats (get serial-migrator stats)
      false
    )
  )
)

(define-read-only (get-global-stats)
  (ok {
    total-users: (var-get total-users),
    total-migrations: (var-get total-migrations),
    total-apps-tracked: (var-get total-apps-tracked),
    most-popular-app: (var-get most-popular-app)
  })
)

(define-read-only (is-contract-paused)
  (ok (var-get contract-paused))
)

(define-read-only (get-contract-owner)
  (ok CONTRACT_OWNER)
)

