;; title: regex-debugger-visits-per-pattern
;; version: 1.0.0
;; summary: Tracks developer visits to regex debuggers before accepting defeat
;; description: This contract monitors the number of times developers consult
;;              regex testing tools like regex101.com before finally admitting
;;              they need a proper parser library. It maintains historical data
;;              on pattern complexity, confidence levels, and ultimate outcomes.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-pattern-not-found (err u101))
(define-constant err-invalid-confidence (err u102))
(define-constant err-invalid-visits (err u103))
(define-constant err-pattern-already-exists (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-invalid-complexity (err u106))

(define-constant max-confidence-score u100)
(define-constant min-confidence-score u0)
(define-constant max-complexity-level u10)

;; Data Variables
(define-data-var total-patterns-submitted uint u0)
(define-data-var total-debugger-visits uint u0)
(define-data-var global-confidence-gap uint u0)
(define-data-var total-patterns-abandoned uint u0)

;; Data Maps
;; Main pattern tracking map
(define-map patterns
  { pattern-id: uint }
  {
    creator: principal,
    initial-confidence: uint,
    debugger-visits: uint,
    complexity-level: uint,
    final-outcome: (string-ascii 20),
    timestamp: uint,
    is-resolved: bool,
    total-edits: uint
  }
)

;; User statistics map
(define-map user-stats
  { user: principal }
  {
    patterns-submitted: uint,
    total-visits: uint,
    average-confidence: uint,
    patterns-resolved: uint,
    patterns-abandoned: uint
  }
)

;; Pattern metadata for additional context
(define-map pattern-metadata
  { pattern-id: uint }
  {
    use-case: (string-ascii 50),
    environment: (string-ascii 20),
    time-spent-minutes: uint,
    success-rate: uint
  }
)

;; Public Functions

;; Submit a new regex pattern attempt
(define-public (submit-pattern (initial-confidence uint) (complexity-level uint) (use-case (string-ascii 50)))
  (let
    (
      (pattern-id (+ (var-get total-patterns-submitted) u1))
      (sender tx-sender)
    )
    ;; Validate inputs
    (asserts! (and (>= initial-confidence min-confidence-score) 
                   (<= initial-confidence max-confidence-score)) 
              err-invalid-confidence)
    (asserts! (<= complexity-level max-complexity-level) err-invalid-complexity)
    
    ;; Create pattern entry
    (map-set patterns
      { pattern-id: pattern-id }
      {
        creator: sender,
        initial-confidence: initial-confidence,
        debugger-visits: u0,
        complexity-level: complexity-level,
        final-outcome: "in-progress",
        timestamp: stacks-block-height,
        is-resolved: false,
        total-edits: u0
      }
    )
    
    ;; Set metadata
    (map-set pattern-metadata
      { pattern-id: pattern-id }
      {
        use-case: use-case,
        environment: "production",
        time-spent-minutes: u0,
        success-rate: u0
      }
    )
    
    ;; Update user stats
    (match (map-get? user-stats { user: sender })
      user-data
        (map-set user-stats
          { user: sender }
          (merge user-data { patterns-submitted: (+ (get patterns-submitted user-data) u1) })
        )
      ;; First time user
      (map-set user-stats
        { user: sender }
        {
          patterns-submitted: u1,
          total-visits: u0,
          average-confidence: initial-confidence,
          patterns-resolved: u0,
          patterns-abandoned: u0
        }
      )
    )
    
    ;; Increment global counter
    (var-set total-patterns-submitted pattern-id)
    (ok pattern-id)
  )
)

;; Increment debugger visits for a pattern
(define-public (increment-visits (pattern-id uint))
  (let
    (
      (pattern (unwrap! (map-get? patterns { pattern-id: pattern-id }) err-pattern-not-found))
      (sender tx-sender)
    )
    ;; Verify the caller is the pattern creator
    (asserts! (is-eq sender (get creator pattern)) err-unauthorized)
    (asserts! (not (get is-resolved pattern)) err-pattern-not-found)
    
    ;; Update pattern visits
    (map-set patterns
      { pattern-id: pattern-id }
      (merge pattern { 
        debugger-visits: (+ (get debugger-visits pattern) u1),
        total-edits: (+ (get total-edits pattern) u1)
      })
    )
    
    ;; Update global visits
    (var-set total-debugger-visits (+ (var-get total-debugger-visits) u1))
    
    ;; Update user stats
    (match (map-get? user-stats { user: sender })
      user-data
        (begin
          (map-set user-stats
            { user: sender }
            (merge user-data { total-visits: (+ (get total-visits user-data) u1) })
          )
          (ok true)
        )
      err-unauthorized
    )
  )
)

;; Resolve a pattern with final outcome
(define-public (resolve-pattern (pattern-id uint) (outcome (string-ascii 20)) (success-rate uint))
  (let
    (
      (pattern (unwrap! (map-get? patterns { pattern-id: pattern-id }) err-pattern-not-found))
      (sender tx-sender)
    )
    ;; Verify authorization
    (asserts! (is-eq sender (get creator pattern)) err-unauthorized)
    (asserts! (not (get is-resolved pattern)) err-pattern-not-found)
    (asserts! (<= success-rate u100) err-invalid-confidence)
    
    ;; Update pattern status
    (map-set patterns
      { pattern-id: pattern-id }
      (merge pattern {
        final-outcome: outcome,
        is-resolved: true
      })
    )
    
    ;; Update metadata
    (unwrap! (match (map-get? pattern-metadata { pattern-id: pattern-id })
      metadata
        (begin
          (map-set pattern-metadata
            { pattern-id: pattern-id }
            (merge metadata { success-rate: success-rate })
          )
          (ok true)
        )
      err-pattern-not-found
    ) err-pattern-not-found)
    
    ;; Update user resolved count
    (unwrap! (match (map-get? user-stats { user: sender })
      user-data
        (begin
          (map-set user-stats
            { user: sender }
            (merge user-data { patterns-resolved: (+ (get patterns-resolved user-data) u1) })
          )
          (ok true)
        )
      err-unauthorized
    ) err-unauthorized)
    
    (ok true)
  )
)

;; Abandon a pattern (admit defeat)
(define-public (abandon-pattern (pattern-id uint))
  (let
    (
      (pattern (unwrap! (map-get? patterns { pattern-id: pattern-id }) err-pattern-not-found))
      (sender tx-sender)
    )
    (asserts! (is-eq sender (get creator pattern)) err-unauthorized)
    (asserts! (not (get is-resolved pattern)) err-pattern-not-found)
    
    ;; Mark as abandoned
    (map-set patterns
      { pattern-id: pattern-id }
      (merge pattern {
        final-outcome: "abandoned",
        is-resolved: true
      })
    )
    
    ;; Update counters
    (var-set total-patterns-abandoned (+ (var-get total-patterns-abandoned) u1))
    
    ;; Update user stats
    (unwrap! (match (map-get? user-stats { user: sender })
      user-data
        (begin
          (map-set user-stats
            { user: sender }
            (merge user-data { patterns-abandoned: (+ (get patterns-abandoned user-data) u1) })
          )
          (ok true)
        )
      err-unauthorized
    ) err-unauthorized)
    
    (ok true)
  )
)

;; Read-only Functions

;; Get pattern details
(define-read-only (get-pattern (pattern-id uint))
  (ok (map-get? patterns { pattern-id: pattern-id }))
)

;; Get pattern metadata
(define-read-only (get-pattern-metadata (pattern-id uint))
  (ok (map-get? pattern-metadata { pattern-id: pattern-id }))
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-stats { user: user }))
)

;; Calculate confidence gap for a pattern
(define-read-only (calculate-confidence-gap (pattern-id uint))
  (match (map-get? patterns { pattern-id: pattern-id })
    pattern
      (let
        (
          (initial-conf (get initial-confidence pattern))
          (visits (get debugger-visits pattern))
          ;; More visits = lower actual competence
          (competence-score (if (> visits u0)
                              (/ (* u100 u10) (+ visits u10))
                              u100))
          (gap (if (> initial-conf competence-score)
                  (- initial-conf competence-score)
                  u0))
        )
        (ok gap)
      )
    err-pattern-not-found
  )
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-patterns: (var-get total-patterns-submitted),
    total-visits: (var-get total-debugger-visits),
    total-abandoned: (var-get total-patterns-abandoned),
    average-visits-per-pattern: (if (> (var-get total-patterns-submitted) u0)
                                   (/ (var-get total-debugger-visits) (var-get total-patterns-submitted))
                                   u0)
  })
)

;; Check if pattern is resolved
(define-read-only (is-pattern-resolved (pattern-id uint))
  (match (map-get? patterns { pattern-id: pattern-id })
    pattern (ok (get is-resolved pattern))
    err-pattern-not-found
  )
)

;; Get total patterns submitted
(define-read-only (get-total-patterns)
  (ok (var-get total-patterns-submitted))
)
