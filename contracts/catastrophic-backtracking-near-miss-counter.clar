;; title: catastrophic-backtracking-near-miss-counter
;; version: 1.0.0
;; summary: Tracks O(2^n) regex patterns that almost made it to production
;; description: This contract records instances where developers accidentally
;;              wrote catastrophically inefficient string matching algorithms.
;;              It monitors near-misses where exponential time complexity regex
;;              patterns almost reached production systems, tracking severity,
;;              detection methods, and mitigation strategies.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-incident-not-found (err u201))
(define-constant err-invalid-severity (err u202))
(define-constant err-invalid-complexity (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-already-resolved (err u205))
(define-constant err-invalid-impact (err u206))

(define-constant severity-low u1)
(define-constant severity-medium u2)
(define-constant severity-high u3)
(define-constant severity-critical u4)

(define-constant max-risk-score u100)
(define-constant complexity-exponential u10)

;; Data Variables
(define-data-var total-incidents uint u0)
(define-data-var total-near-misses uint u0)
(define-data-var critical-incidents uint u0)
(define-data-var total-production-deployments-blocked uint u0)
(define-data-var global-risk-score uint u0)

;; Data Maps
;; Main incident tracking
(define-map incidents
  { incident-id: uint }
  {
    reporter: principal,
    severity-level: uint,
    complexity-class: (string-ascii 30),
    time-complexity: uint,
    detected-by: (string-ascii 30),
    timestamp: uint,
    is-resolved: bool,
    mitigation-applied: bool,
    performance-impact: uint
  }
)

;; Incident details and context
(define-map incident-details
  { incident-id: uint }
  {
    pattern-description: (string-ascii 100),
    input-size: uint,
    execution-time-ms: uint,
    environment: (string-ascii 20),
    prevented-production: bool
  }
)

;; Developer incident history
(define-map developer-history
  { developer: principal }
  {
    incidents-reported: uint,
    incidents-caused: uint,
    critical-catches: uint,
    total-risk-score: uint,
    patterns-fixed: uint
  }
)

;; Severity tracking by category
(define-map severity-stats
  { severity: uint }
  {
    count: uint,
    total-impact: uint,
    avg-detection-time: uint
  }
)

;; Public Functions

;; Report a new catastrophic backtracking incident
(define-public (report-incident 
    (severity-level uint) 
    (complexity-class (string-ascii 30))
    (time-complexity uint)
    (detected-by (string-ascii 30))
    (performance-impact uint))
  (let
    (
      (incident-id (+ (var-get total-incidents) u1))
      (reporter tx-sender)
    )
    ;; Validate inputs
    (asserts! (and (>= severity-level severity-low) 
                   (<= severity-level severity-critical)) 
              err-invalid-severity)
    (asserts! (<= performance-impact u100) err-invalid-impact)
    (asserts! (<= time-complexity complexity-exponential) err-invalid-complexity)
    
    ;; Create incident record
    (map-set incidents
      { incident-id: incident-id }
      {
        reporter: reporter,
        severity-level: severity-level,
        complexity-class: complexity-class,
        time-complexity: time-complexity,
        detected-by: detected-by,
        timestamp: stacks-block-height,
        is-resolved: false,
        mitigation-applied: false,
        performance-impact: performance-impact
      }
    )
    
    ;; Update global counters
    (var-set total-incidents incident-id)
    (if (is-eq severity-level severity-critical)
      (var-set critical-incidents (+ (var-get critical-incidents) u1))
      true
    )
    
    ;; Update developer history
    (match (map-get? developer-history { developer: reporter })
      dev-data
        (map-set developer-history
          { developer: reporter }
          (merge dev-data {
            incidents-reported: (+ (get incidents-reported dev-data) u1)
          })
        )
      ;; Initialize new developer
      (map-set developer-history
        { developer: reporter }
        {
          incidents-reported: u1,
          incidents-caused: u0,
          critical-catches: (if (is-eq severity-level severity-critical) u1 u0),
          total-risk-score: performance-impact,
          patterns-fixed: u0
        }
      )
    )
    
    ;; Update severity statistics
    (match (map-get? severity-stats { severity: severity-level })
      stats
        (map-set severity-stats
          { severity: severity-level }
          {
            count: (+ (get count stats) u1),
            total-impact: (+ (get total-impact stats) performance-impact),
            avg-detection-time: (get avg-detection-time stats)
          }
        )
      ;; Initialize severity category
      (map-set severity-stats
        { severity: severity-level }
        {
          count: u1,
          total-impact: performance-impact,
          avg-detection-time: u0
        }
      )
    )
    
    (ok incident-id)
  )
)

;; Record detailed information about an incident
(define-public (record-incident-details
    (incident-id uint)
    (pattern-description (string-ascii 100))
    (input-size uint)
    (execution-time-ms uint)
    (environment (string-ascii 20))
    (prevented-production bool))
  (let
    (
      (incident (unwrap! (map-get? incidents { incident-id: incident-id }) err-incident-not-found))
      (sender tx-sender)
    )
    ;; Verify reporter
    (asserts! (is-eq sender (get reporter incident)) err-unauthorized)
    
    ;; Store detailed information
    (map-set incident-details
      { incident-id: incident-id }
      {
        pattern-description: pattern-description,
        input-size: input-size,
        execution-time-ms: execution-time-ms,
        environment: environment,
        prevented-production: prevented-production
      }
    )
    
    ;; Update production block counter if applicable
    (if prevented-production
      (var-set total-production-deployments-blocked 
        (+ (var-get total-production-deployments-blocked) u1))
      true
    )
    
    (ok true)
  )
)

;; Apply mitigation to an incident
(define-public (apply-mitigation (incident-id uint) (fixed-by principal))
  (let
    (
      (incident (unwrap! (map-get? incidents { incident-id: incident-id }) err-incident-not-found))
      (sender tx-sender)
    )
    ;; Verify authorization (reporter or contract owner)
    (asserts! (or (is-eq sender (get reporter incident))
                  (is-eq sender contract-owner))
              err-unauthorized)
    (asserts! (not (get mitigation-applied incident)) err-already-resolved)
    
    ;; Update incident
    (map-set incidents
      { incident-id: incident-id }
      (merge incident { mitigation-applied: true })
    )
    
    ;; Update fixer's history
    (match (map-get? developer-history { developer: fixed-by })
      dev-data
        (map-set developer-history
          { developer: fixed-by }
          (merge dev-data {
            patterns-fixed: (+ (get patterns-fixed dev-data) u1)
          })
        )
      ;; Initialize if new
      (map-set developer-history
        { developer: fixed-by }
        {
          incidents-reported: u0,
          incidents-caused: u0,
          critical-catches: u0,
          total-risk-score: u0,
          patterns-fixed: u1
        }
      )
    )
    
    (ok true)
  )
)

;; Resolve an incident
(define-public (resolve-incident (incident-id uint))
  (let
    (
      (incident (unwrap! (map-get? incidents { incident-id: incident-id }) err-incident-not-found))
      (sender tx-sender)
    )
    (asserts! (or (is-eq sender (get reporter incident))
                  (is-eq sender contract-owner))
              err-unauthorized)
    (asserts! (not (get is-resolved incident)) err-already-resolved)
    (asserts! (get mitigation-applied incident) err-unauthorized)
    
    ;; Mark as resolved
    (map-set incidents
      { incident-id: incident-id }
      (merge incident { is-resolved: true })
    )
    
    (ok true)
  )
)

;; Record a near-miss (caught before impact)
(define-public (record-near-miss (incident-id uint))
  (let
    (
      (incident (unwrap! (map-get? incidents { incident-id: incident-id }) err-incident-not-found))
      (sender tx-sender)
    )
    (asserts! (is-eq sender (get reporter incident)) err-unauthorized)
    
    ;; Increment near-miss counter
    (var-set total-near-misses (+ (var-get total-near-misses) u1))
    
    ;; Update reporter's critical catch count if high severity
    (if (>= (get severity-level incident) severity-high)
      (match (map-get? developer-history { developer: sender })
        dev-data
          (begin
            (map-set developer-history
              { developer: sender }
              (merge dev-data {
                critical-catches: (+ (get critical-catches dev-data) u1)
              })
            )
            (ok true)
          )
        err-unauthorized
      )
      (ok true)
    )
  )
)

;; Read-only Functions

;; Get incident details
(define-read-only (get-incident (incident-id uint))
  (ok (map-get? incidents { incident-id: incident-id }))
)

;; Get full incident information
(define-read-only (get-incident-full-details (incident-id uint))
  (ok (map-get? incident-details { incident-id: incident-id }))
)

;; Get developer history
(define-read-only (get-developer-stats (developer principal))
  (ok (map-get? developer-history { developer: developer }))
)

;; Get severity statistics
(define-read-only (get-severity-stats (severity uint))
  (ok (map-get? severity-stats { severity: severity }))
)

;; Calculate risk score for an incident
(define-read-only (calculate-risk-score (incident-id uint))
  (match (map-get? incidents { incident-id: incident-id })
    incident
      (let
        (
          (severity (get severity-level incident))
          (complexity (get time-complexity incident))
          (impact (get performance-impact incident))
          ;; Risk = (severity * 20) + (complexity * 5) + (impact / 2)
          (risk-score (+ (+ (* severity u20) (* complexity u5)) (/ impact u2)))
        )
        (ok (if (> risk-score max-risk-score) max-risk-score risk-score))
      )
    err-incident-not-found
  )
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-incidents: (var-get total-incidents),
    near-misses: (var-get total-near-misses),
    critical-incidents: (var-get critical-incidents),
    production-blocks: (var-get total-production-deployments-blocked),
    avg-risk: (if (> (var-get total-incidents) u0)
                (/ (var-get global-risk-score) (var-get total-incidents))
                u0)
  })
)

;; Check if incident is resolved
(define-read-only (is-incident-resolved (incident-id uint))
  (match (map-get? incidents { incident-id: incident-id })
    incident (ok (get is-resolved incident))
    err-incident-not-found
  )
)

;; Get total incidents
(define-read-only (get-total-incidents)
  (ok (var-get total-incidents))
)

;; Get critical incident count
(define-read-only (get-critical-count)
  (ok (var-get critical-incidents))
)

;; Check if mitigation was applied
(define-read-only (has-mitigation (incident-id uint))
  (match (map-get? incidents { incident-id: incident-id })
    incident (ok (get mitigation-applied incident))
    err-incident-not-found
  )
)
