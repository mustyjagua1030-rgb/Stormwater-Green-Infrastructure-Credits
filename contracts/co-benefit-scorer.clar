;; title: co-benefit-scorer
;; version: 1.0.0
;; summary: Heat island, biodiversity, and equity multipliers
;; description: Evaluates and quantifies additional environmental and social benefits 
;;              beyond basic stormwater management through multiplier calculations

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-invalid-project (err u201))
(define-constant err-project-exists (err u202))
(define-constant err-not-found (err u203))
(define-constant err-invalid-score (err u204))
(define-constant err-already-scored (err u205))

;; Multiplier ranges (scaled by 10000)
(define-constant min-multiplier u10000)  ;; 1.0x
(define-constant max-heat-multiplier u20000)  ;; 2.0x
(define-constant max-biodiversity-multiplier u15000)  ;; 1.5x
(define-constant max-equity-multiplier u18000)  ;; 1.8x

;; Score thresholds
(define-constant min-score u0)
(define-constant max-score u100)

;; data vars
;;
(define-data-var project-id-nonce uint u0)
(define-data-var total-projects uint u0)
(define-data-var total-assessments uint u0)

;; data maps
;;
;; Project registry
(define-map projects
  { project-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    location: (string-ascii 100),
    project-type: (string-ascii 50),
    registration-date: uint,
    active: bool
  }
)

;; Heat island assessment
(define-map heat-island-data
  { project-id: uint }
  {
    surface-albedo: uint,        ;; 0-100 scale
    vegetation-coverage: uint,   ;; percentage
    canopy-coverage: uint,       ;; percentage
    pervious-area: uint,         ;; square meters
    heat-score: uint,            ;; 0-100 scale
    heat-multiplier: uint        ;; scaled by 10000
  }
)

;; Biodiversity assessment
(define-map biodiversity-data
  { project-id: uint }
  {
    native-species-count: uint,
    habitat-quality: uint,       ;; 0-100 scale
    connectivity-score: uint,    ;; 0-100 scale
    pollinator-support: uint,    ;; 0-100 scale
    biodiversity-score: uint,    ;; 0-100 scale
    biodiversity-multiplier: uint ;; scaled by 10000
  }
)

;; Equity assessment
(define-map equity-data
  { project-id: uint }
  {
    community-income-level: uint,  ;; 1-5 scale (1=lowest)
    environmental-justice-area: bool,
    public-access: bool,
    job-creation: uint,
    equity-score: uint,           ;; 0-100 scale
    equity-multiplier: uint       ;; scaled by 10000
  }
)

;; Combined co-benefit scores
(define-map combined-scores
  { project-id: uint }
  {
    heat-multiplier: uint,
    biodiversity-multiplier: uint,
    equity-multiplier: uint,
    total-multiplier: uint,       ;; combined multiplier
    assessment-date: uint,
    assessed-by: principal
  }
)

;; public functions
;;

;; Register a new project
(define-public (register-project (name (string-ascii 100)) (location (string-ascii 100)) (project-type (string-ascii 50)))
  (let
    (
      (new-project-id (+ (var-get project-id-nonce) u1))
    )
    (asserts! (is-none (map-get? projects { project-id: new-project-id })) err-project-exists)
    
    (map-set projects
      { project-id: new-project-id }
      {
        owner: tx-sender,
        name: name,
        location: location,
        project-type: project-type,
        registration-date: stacks-block-height,
        active: true
      }
    )
    
    (var-set project-id-nonce new-project-id)
    (var-set total-projects (+ (var-get total-projects) u1))
    (ok new-project-id)
  )
)

;; Submit heat island assessment
(define-public (assess-heat-island (project-id uint) (albedo uint) (veg-coverage uint) (canopy uint) (pervious uint))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
      (heat-score (calculate-heat-score albedo veg-coverage canopy))
      (multiplier (calculate-heat-multiplier heat-score))
    )
    (asserts! (get active project) err-invalid-project)
    (asserts! (and (<= albedo max-score) (<= veg-coverage max-score) (<= canopy max-score)) err-invalid-score)
    
    (map-set heat-island-data
      { project-id: project-id }
      {
        surface-albedo: albedo,
        vegetation-coverage: veg-coverage,
        canopy-coverage: canopy,
        pervious-area: pervious,
        heat-score: heat-score,
        heat-multiplier: multiplier
      }
    )
    (ok multiplier)
  )
)

;; Submit biodiversity assessment
(define-public (assess-biodiversity (project-id uint) (native-species uint) (habitat uint) (connectivity uint) (pollinator uint))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
      (bio-score (calculate-biodiversity-score habitat connectivity pollinator))
      (multiplier (calculate-biodiversity-multiplier bio-score))
    )
    (asserts! (get active project) err-invalid-project)
    (asserts! (and (<= habitat max-score) (<= connectivity max-score) (<= pollinator max-score)) err-invalid-score)
    
    (map-set biodiversity-data
      { project-id: project-id }
      {
        native-species-count: native-species,
        habitat-quality: habitat,
        connectivity-score: connectivity,
        pollinator-support: pollinator,
        biodiversity-score: bio-score,
        biodiversity-multiplier: multiplier
      }
    )
    (ok multiplier)
  )
)

;; Submit equity assessment
(define-public (assess-equity (project-id uint) (income-level uint) (ej-area bool) (public-access bool) (jobs uint))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
      (equity-score (calculate-equity-score income-level ej-area public-access jobs))
      (multiplier (calculate-equity-multiplier equity-score))
    )
    (asserts! (get active project) err-invalid-project)
    (asserts! (and (>= income-level u1) (<= income-level u5)) err-invalid-score)
    
    (map-set equity-data
      { project-id: project-id }
      {
        community-income-level: income-level,
        environmental-justice-area: ej-area,
        public-access: public-access,
        job-creation: jobs,
        equity-score: equity-score,
        equity-multiplier: multiplier
      }
    )
    (ok multiplier)
  )
)

;; Calculate and store combined multipliers
(define-public (finalize-assessment (project-id uint))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
      (heat-data (unwrap! (map-get? heat-island-data { project-id: project-id }) err-not-found))
      (bio-data (unwrap! (map-get? biodiversity-data { project-id: project-id }) err-not-found))
      (eq-data (unwrap! (map-get? equity-data { project-id: project-id }) err-not-found))
      (combined-mult (calculate-combined-multiplier 
        (get heat-multiplier heat-data)
        (get biodiversity-multiplier bio-data)
        (get equity-multiplier eq-data)
      ))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set combined-scores
      { project-id: project-id }
      {
        heat-multiplier: (get heat-multiplier heat-data),
        biodiversity-multiplier: (get biodiversity-multiplier bio-data),
        equity-multiplier: (get equity-multiplier eq-data),
        total-multiplier: combined-mult,
        assessment-date: stacks-block-height,
        assessed-by: tx-sender
      }
    )
    
    (var-set total-assessments (+ (var-get total-assessments) u1))
    (ok combined-mult)
  )
)

;; read only functions
;;

(define-read-only (get-project (project-id uint))
  (ok (map-get? projects { project-id: project-id }))
)

(define-read-only (get-heat-data (project-id uint))
  (ok (map-get? heat-island-data { project-id: project-id }))
)

(define-read-only (get-biodiversity-data (project-id uint))
  (ok (map-get? biodiversity-data { project-id: project-id }))
)

(define-read-only (get-equity-data (project-id uint))
  (ok (map-get? equity-data { project-id: project-id }))
)

(define-read-only (get-combined-score (project-id uint))
  (ok (map-get? combined-scores { project-id: project-id }))
)

(define-read-only (get-total-projects)
  (ok (var-get total-projects))
)

;; private functions
;;

;; Calculate heat island reduction score
(define-private (calculate-heat-score (albedo uint) (veg-coverage uint) (canopy uint))
  (/ (+ (+ (* albedo u4) (* veg-coverage u3)) (* canopy u3)) u10)
)

;; Calculate heat island multiplier
(define-private (calculate-heat-multiplier (score uint))
  (+ min-multiplier (/ (* score (- max-heat-multiplier min-multiplier)) max-score))
)

;; Calculate biodiversity score
(define-private (calculate-biodiversity-score (habitat uint) (connectivity uint) (pollinator uint))
  (/ (+ (+ (* habitat u4) (* connectivity u3)) (* pollinator u3)) u10)
)

;; Calculate biodiversity multiplier
(define-private (calculate-biodiversity-multiplier (score uint))
  (+ min-multiplier (/ (* score (- max-biodiversity-multiplier min-multiplier)) max-score))
)

;; Calculate equity score
(define-private (calculate-equity-score (income-level uint) (ej-area bool) (public-access bool) (jobs uint))
  (let
    (
      (income-score (* (- u6 income-level) u15))  ;; Lower income = higher score
      (ej-score (if ej-area u25 u0))
      (access-score (if public-access u20 u0))
      (job-score (if (> jobs u5) u20 (if (> jobs u0) u10 u0)))
    )
    (+ (+ (+ income-score ej-score) access-score) job-score)
  )
)

;; Calculate equity multiplier
(define-private (calculate-equity-multiplier (score uint))
  (+ min-multiplier (/ (* score (- max-equity-multiplier min-multiplier)) max-score))
)

;; Calculate combined multiplier (geometric mean)
(define-private (calculate-combined-multiplier (heat uint) (bio uint) (equity uint))
  (let
    (
      (product (* (* heat bio) equity))
      (cube-root (/ product u1000000))  ;; Simplified cube root approximation
    )
    (/ (* cube-root u10000) u10000)
  )
)


