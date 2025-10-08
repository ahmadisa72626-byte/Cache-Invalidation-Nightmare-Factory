;; CDN Propagation Time Dilation Field
;; Makes cache updates take exactly 24 hours longer than your deadline

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u300))
(define-constant err-not-found (err u301))
(define-constant err-deadline-passed (err u302))
(define-constant err-invalid-time (err u303))
(define-constant err-propagation-locked (err u304))

;; Time Constants
(define-constant base-dilation-factor u86400)
(define-constant min-propagation-time u3600)

;; Data Maps
(define-map propagation-jobs
  { job-id: (string-ascii 64) }
  {
    data: (string-ascii 512),
    original-deadline: uint,
    dilated-deadline: uint,
    submission-time: uint,
    completion-time: uint,
    dilation-factor: uint,
    urgency-level: uint,
    status: (string-ascii 32),
    creator: principal
  }
)

(define-map time-dilation-config
  { job-id: (string-ascii 64) }
  {
    base-delay: uint,
    complexity-multiplier: uint,
    deadline-pressure-factor: uint,
    temporal-resistance: uint,
    chaos-injection: bool
  }
)

(define-map cdn-nodes
  { node-id: (string-ascii 32) }
  {
    location: (string-ascii 64),
    sync-delay: uint,
    failure-rate: uint,
    last-sync: uint,
    is-operational: bool,
    nightmare-score: uint
  }
)

(define-map propagation-history
  { job-id: (string-ascii 64), attempt-id: uint }
  {
    attempt-time: uint,
    estimated-completion: uint,
    actual-delay: uint,
    delay-reason: (string-ascii 128),
    nodes-affected: uint,
    frustration-level: uint
  }
)

;; Data Variables
(define-data-var global-dilation-multiplier uint u200)
(define-data-var time-field-active bool true)
(define-data-var total-jobs-processed uint u0)
(define-data-var total-frustration-generated uint u0)
(define-data-var deadline-miss-rate uint u95)
(define-data-var temporal-chaos-level uint u50)

;; Private Functions

(define-private (calculate-time-dilation (deadline-pressure uint) (urgency-level uint) (data-size uint))
  (let ((base-dilation base-dilation-factor)
        (pressure-multiplier (/ deadline-pressure u10))
        (urgency-multiplier (* urgency-level u3600))
        (size-factor (/ data-size u100))
        (global-multiplier (var-get global-dilation-multiplier))
        (chaos-factor (if (var-get time-field-active) (var-get temporal-chaos-level) u0)))
    (let ((total-dilation (+ base-dilation urgency-multiplier size-factor chaos-factor)))
      (/ (* total-dilation global-multiplier) u100)
    )
  )
)

(define-private (calculate-deadline-pressure (original-deadline uint) (current-time uint))
  (let ((time-remaining (if (> original-deadline current-time) 
                          (- original-deadline current-time) 
                          u0)))
    (if (> time-remaining u0)
      (/ u86400 time-remaining)
      u1000
    )
  )
)

(define-private (determine-urgency-level (deadline-pressure uint))
  (if (> deadline-pressure u500)
    u5
    (if (> deadline-pressure u200)
      u4
      (if (> deadline-pressure u100)
        u3
        (if (> deadline-pressure u50)
          u2
          u1
        )
      )
    )
  )
)

(define-private (calculate-frustration-level (delay-time uint) (deadline-pressure uint))
  (let ((base-frustration (* delay-time u2))
        (pressure-bonus (* deadline-pressure u10)))
    (+ base-frustration pressure-bonus)
  )
)

(define-private (generate-delay-reason (urgency-level uint) (node-failures uint))
  (if (> urgency-level u4)
    "Critical system update requires extended propagation time"
    (if (> node-failures u2)
      "Multiple CDN nodes experiencing synchronization issues"
      (if (> urgency-level u2)
        "High priority content requires additional verification steps"
        "Standard propagation delay for cache consistency"
      )
    )
  )
)

(define-private (simulate-node-failures (dilation-factor uint))
  (let ((failure-probability (/ dilation-factor u10000)))
    (if (> failure-probability u30)
      u3
      (if (> failure-probability u15)
        u2
        (if (> failure-probability u5)
          u1
          u0
        )
      )
    )
  )
)

;; Public Functions

(define-public (submit-propagation-job (job-id (string-ascii 64)) (data (string-ascii 512)) (deadline uint))
  (let ((current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
        (data-size (len data))
        (deadline-pressure (calculate-deadline-pressure deadline current-time))
        (urgency-level (determine-urgency-level deadline-pressure))
        (dilation-factor (calculate-time-dilation deadline-pressure urgency-level data-size))
        (dilated-deadline (+ deadline dilation-factor)))
    
    (asserts! (> deadline current-time) err-deadline-passed)
    
    (map-set propagation-jobs
      { job-id: job-id }
      {
        data: data,
        original-deadline: deadline,
        dilated-deadline: dilated-deadline,
        submission-time: current-time,
        completion-time: u0,
        dilation-factor: dilation-factor,
        urgency-level: urgency-level,
        status: "SUBMITTED",
        creator: tx-sender
      }
    )
    
    (map-set time-dilation-config
      { job-id: job-id }
      {
        base-delay: base-dilation-factor,
        complexity-multiplier: (/ data-size u50),
        deadline-pressure-factor: deadline-pressure,
        temporal-resistance: urgency-level,
        chaos-injection: (var-get time-field-active)
      }
    )
    
    (var-set total-jobs-processed (+ (var-get total-jobs-processed) u1))
    
    (ok {
      message: "Job submitted for propagation. Prepare for disappointment!",
      original-deadline: deadline,
      dilated-deadline: dilated-deadline,
      estimated-delay: dilation-factor,
      urgency-level: urgency-level,
      guarantee: "Your deadline will definitely be missed!"
    })
  )
)

(define-public (propagate-cache (job-id (string-ascii 64)))
  (let ((job (unwrap! (map-get? propagation-jobs { job-id: job-id }) err-not-found))
        (config (unwrap! (map-get? time-dilation-config { job-id: job-id }) err-not-found))
        (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
        (node-failures (simulate-node-failures (get dilation-factor job)))
        (additional-delay (* node-failures u7200))
        (final-completion-time (+ (get dilated-deadline job) additional-delay))
        (frustration-level (calculate-frustration-level 
                           (- final-completion-time (get original-deadline job))
                           (get deadline-pressure-factor config)))
        (delay-reason (generate-delay-reason (get urgency-level job) node-failures)))
    
    (asserts! (is-eq (get status job) "SUBMITTED") err-propagation-locked)
    
    (map-set propagation-jobs
      { job-id: job-id }
      (merge job {
        completion-time: final-completion-time,
        status: "PROPAGATING"
      })
    )
    
    (map-set propagation-history
      { job-id: job-id, attempt-id: u0 }
      {
        attempt-time: current-time,
        estimated-completion: final-completion-time,
        actual-delay: (- final-completion-time (get original-deadline job)),
        delay-reason: delay-reason,
        nodes-affected: node-failures,
        frustration-level: frustration-level
      }
    )
    
    (var-set total-frustration-generated (+ (var-get total-frustration-generated) frustration-level))
    
    (ok {
      message: "Cache propagation initiated with maximum delay!",
      original-deadline: (get original-deadline job),
      new-completion-time: final-completion-time,
      delay-added: (- final-completion-time (get original-deadline job)),
      reason: delay-reason,
      node-failures: node-failures,
      frustration-level: frustration-level,
      status: "Your project is now officially doomed!"
    })
  )
)

(define-public (check-propagation-status (job-id (string-ascii 64)))
  (let ((job (unwrap! (map-get? propagation-jobs { job-id: job-id }) err-not-found))
        (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1)))))
    
    (let ((is-completed (>= current-time (get completion-time job)))
          (deadline-missed (> current-time (get original-deadline job)))
          (time-remaining (if (> (get completion-time job) current-time)
                            (- (get completion-time job) current-time)
                            u0)))
      
      (if is-completed
        (begin
          (map-set propagation-jobs
            { job-id: job-id }
            (merge job { status: "COMPLETED" })
          )
          (ok {
            status: "COMPLETED",
            message: "Propagation complete! Hope your deadline wasn't important.",
            deadline-missed: deadline-missed,
            total-delay: (- (get completion-time job) (get original-deadline job))
          })
        )
        (ok {
          status: "PROPAGATING",
          message: "Still propagating... grab a coffee, or three.",
          estimated-completion: (get completion-time job),
          time-remaining: time-remaining,
          deadline-missed: deadline-missed
        })
      )
    )
  )
)

(define-public (set-deadline (job-id (string-ascii 64)) (new-deadline uint))
  (let ((job (unwrap! (map-get? propagation-jobs { job-id: job-id }) err-not-found))
        (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
        (config (unwrap! (map-get? time-dilation-config { job-id: job-id }) err-not-found)))
    
    (asserts! (is-eq tx-sender (get creator job)) err-owner-only)
    (asserts! (> new-deadline current-time) err-invalid-time)
    
    (let ((new-pressure (calculate-deadline-pressure new-deadline current-time))
          (new-urgency (determine-urgency-level new-pressure))
          (data-size (len (get data job)))
          (new-dilation (calculate-time-dilation new-pressure new-urgency data-size))
          (new-dilated-deadline (+ new-deadline new-dilation)))
      
      (map-set propagation-jobs
        { job-id: job-id }
        (merge job {
          original-deadline: new-deadline,
          dilated-deadline: new-dilated-deadline,
          dilation-factor: new-dilation,
          urgency-level: new-urgency
        })
      )
      
      (map-set time-dilation-config
        { job-id: job-id }
        (merge config {
          deadline-pressure-factor: new-pressure,
          temporal-resistance: new-urgency
        })
      )
      
      (ok {
        message: "Deadline updated! Dilation recalculated for maximum delay.",
        new-deadline: new-deadline,
        new-dilated-deadline: new-dilated-deadline,
        additional-delay: new-dilation
      })
    )
  )
)

(define-public (initialize-cdn-node (node-id (string-ascii 32)) (location (string-ascii 64)))
  (map-set cdn-nodes
    { node-id: node-id }
    {
      location: location,
      sync-delay: (+ min-propagation-time (* (len location) u100)),
      failure-rate: u15,
      last-sync: u0,
      is-operational: true,
      nightmare-score: u0
    }
  )
  
  (ok {
    message: "CDN node initialized with built-in delays!",
    node-id: node-id,
    location: location
  })
)

(define-public (get-job-details (job-id (string-ascii 64)))
  (let ((job (unwrap! (map-get? propagation-jobs { job-id: job-id }) err-not-found))
        (config (unwrap! (map-get? time-dilation-config { job-id: job-id }) err-not-found)))
    
    (ok {
      job-info: job,
      dilation-config: config
    })
  )
)

;; Admin Functions

(define-public (set-global-dilation-multiplier (new-multiplier uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-multiplier u1000) err-invalid-time)
    (var-set global-dilation-multiplier new-multiplier)
    (ok true)
  )
)

(define-public (toggle-time-field)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set time-field-active (not (var-get time-field-active)))
    (ok (var-get time-field-active))
  )
)

(define-public (set-temporal-chaos-level (new-level uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-level u100) err-invalid-time)
    (var-set temporal-chaos-level new-level)
    (ok true)
  )
)

;; Read-Only Functions

(define-read-only (get-global-time-stats)
  {
    total-jobs-processed: (var-get total-jobs-processed),
    total-frustration-generated: (var-get total-frustration-generated),
    deadline-miss-rate: (var-get deadline-miss-rate),
    global-dilation-multiplier: (var-get global-dilation-multiplier),
    time-field-active: (var-get time-field-active),
    temporal-chaos-level: (var-get temporal-chaos-level)
  }
)

(define-read-only (get-propagation-history (job-id (string-ascii 64)) (attempt-id uint))
  (map-get? propagation-history { job-id: job-id, attempt-id: attempt-id })
)

(define-read-only (get-cdn-node-info (node-id (string-ascii 32)))
  (map-get? cdn-nodes { node-id: node-id })
)

(define-read-only (calculate-expected-delay (deadline-pressure uint) (urgency uint) (data-size uint))
  (calculate-time-dilation deadline-pressure urgency data-size)
)

(define-read-only (estimate-frustration (delay-hours uint) (pressure-level uint))
  (calculate-frustration-level (* delay-hours u3600) pressure-level)
)