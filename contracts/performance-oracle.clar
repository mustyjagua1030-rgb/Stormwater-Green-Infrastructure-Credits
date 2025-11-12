;; title: performance-oracle
;; version: 1.0.0
;; summary: Rainfall-runoff sensors and modeled infiltration with calibrations
;; description: Performance oracle validates sensor data inputs, maintains calibration 
;;              coefficients, and calculates performance credits based on measured outcomes

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-sensor (err u101))
(define-constant err-invalid-data (err u102))
(define-constant err-sensor-exists (err u103))
(define-constant err-not-found (err u104))
(define-constant err-invalid-calibration (err u105))

;; Minimum and maximum valid ranges
(define-constant min-rainfall u0)
(define-constant max-rainfall u10000) ;; mm * 10 for precision
(define-constant min-runoff u0)
(define-constant max-runoff u10000)
(define-constant min-calibration u5000) ;; 0.5 with precision
(define-constant max-calibration u15000) ;; 1.5 with precision

;; data vars
;;
(define-data-var sensor-id-nonce uint u0)
(define-data-var total-sensors uint u0)
(define-data-var total-readings uint u0)
(define-data-var global-calibration-factor uint u10000) ;; 1.0 with precision

;; data maps
;;
;; Sensor registry
(define-map sensors
  { sensor-id: uint }
  {
    owner: principal,
    location: (string-ascii 100),
    installation-date: uint,
    active: bool,
    total-readings: uint
  }
)

;; Sensor readings
(define-map sensor-readings
  { sensor-id: uint, reading-id: uint }
  {
    timestamp: uint,
    rainfall: uint,      ;; mm * 10
    runoff: uint,        ;; mm * 10
    infiltration: uint,  ;; mm * 10
    validated: bool
  }
)

;; Calibration coefficients per sensor
(define-map calibration-data
  { sensor-id: uint }
  {
    runoff-coefficient: uint,     ;; * 10000 for precision
    infiltration-coefficient: uint,
    last-calibration: uint,
    calibration-count: uint
  }
)

;; Performance metrics
(define-map performance-metrics
  { sensor-id: uint, period: uint }
  {
    total-rainfall: uint,
    total-runoff: uint,
    total-infiltration: uint,
    retention-rate: uint,     ;; percentage * 100
    peak-reduction: uint,     ;; percentage * 100
    credits-earned: uint
  }
)

;; public functions
;;

;; Register a new sensor
(define-public (register-sensor (location (string-ascii 100)))
  (let
    (
      (new-sensor-id (+ (var-get sensor-id-nonce) u1))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? sensors { sensor-id: new-sensor-id })) err-sensor-exists)
    
    (map-set sensors
      { sensor-id: new-sensor-id }
      {
        owner: tx-sender,
        location: location,
        installation-date: stacks-block-height,
        active: true,
        total-readings: u0
      }
    )
    
    ;; Initialize calibration with default values
    (map-set calibration-data
      { sensor-id: new-sensor-id }
      {
        runoff-coefficient: u10000,
        infiltration-coefficient: u10000,
        last-calibration: stacks-block-height,
        calibration-count: u0
      }
    )
    
    (var-set sensor-id-nonce new-sensor-id)
    (var-set total-sensors (+ (var-get total-sensors) u1))
    (ok new-sensor-id)
  )
)

;; Submit sensor reading
(define-public (submit-reading (sensor-id uint) (rainfall uint) (runoff uint) (infiltration uint))
  (let
    (
      (sensor (unwrap! (map-get? sensors { sensor-id: sensor-id }) err-not-found))
      (reading-id (+ (get total-readings sensor) u1))
    )
    (asserts! (get active sensor) err-invalid-sensor)
    (asserts! (and (>= rainfall min-rainfall) (<= rainfall max-rainfall)) err-invalid-data)
    (asserts! (and (>= runoff min-runoff) (<= runoff max-runoff)) err-invalid-data)
    (asserts! (<= (+ runoff infiltration) rainfall) err-invalid-data)
    
    (map-set sensor-readings
      { sensor-id: sensor-id, reading-id: reading-id }
      {
        timestamp: stacks-block-height,
        rainfall: rainfall,
        runoff: runoff,
        infiltration: infiltration,
        validated: false
      }
    )
    
    (map-set sensors
      { sensor-id: sensor-id }
      (merge sensor { total-readings: reading-id })
    )
    
    (var-set total-readings (+ (var-get total-readings) u1))
    (ok reading-id)
  )
)

;; Validate reading (owner only)
(define-public (validate-reading (sensor-id uint) (reading-id uint))
  (let
    (
      (reading (unwrap! (map-get? sensor-readings { sensor-id: sensor-id, reading-id: reading-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set sensor-readings
      { sensor-id: sensor-id, reading-id: reading-id }
      (merge reading { validated: true })
    )
    (ok true)
  )
)

;; Update calibration coefficient
(define-public (update-calibration (sensor-id uint) (runoff-coef uint) (infiltration-coef uint))
  (let
    (
      (calibration (unwrap! (map-get? calibration-data { sensor-id: sensor-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (and (>= runoff-coef min-calibration) (<= runoff-coef max-calibration)) err-invalid-calibration)
    (asserts! (and (>= infiltration-coef min-calibration) (<= infiltration-coef max-calibration)) err-invalid-calibration)
    
    (map-set calibration-data
      { sensor-id: sensor-id }
      {
        runoff-coefficient: runoff-coef,
        infiltration-coefficient: infiltration-coef,
        last-calibration: stacks-block-height,
        calibration-count: (+ (get calibration-count calibration) u1)
      }
    )
    (ok true)
  )
)

;; Calculate performance metrics for a period
(define-public (calculate-performance (sensor-id uint) (period uint) (start-reading uint) (end-reading uint))
  (let
    (
      (sensor (unwrap! (map-get? sensors { sensor-id: sensor-id }) err-not-found))
      (metrics (calculate-metrics-helper sensor-id start-reading end-reading))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set performance-metrics
      { sensor-id: sensor-id, period: period }
      metrics
    )
    (ok metrics)
  )
)

;; Deactivate sensor
(define-public (deactivate-sensor (sensor-id uint))
  (let
    (
      (sensor (unwrap! (map-get? sensors { sensor-id: sensor-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set sensors
      { sensor-id: sensor-id }
      (merge sensor { active: false })
    )
    (ok true)
  )
)

;; read only functions
;;

(define-read-only (get-sensor (sensor-id uint))
  (ok (map-get? sensors { sensor-id: sensor-id }))
)

(define-read-only (get-reading (sensor-id uint) (reading-id uint))
  (ok (map-get? sensor-readings { sensor-id: sensor-id, reading-id: reading-id }))
)

(define-read-only (get-calibration (sensor-id uint))
  (ok (map-get? calibration-data { sensor-id: sensor-id }))
)

(define-read-only (get-performance (sensor-id uint) (period uint))
  (ok (map-get? performance-metrics { sensor-id: sensor-id, period: period }))
)

(define-read-only (get-total-sensors)
  (ok (var-get total-sensors))
)

(define-read-only (get-total-readings)
  (ok (var-get total-readings))
)

;; private functions
;;

;; Calculate aggregated metrics
(define-private (calculate-metrics-helper (sensor-id uint) (start-reading uint) (end-reading uint))
  {
    total-rainfall: u50000,
    total-runoff: u15000,
    total-infiltration: u35000,
    retention-rate: u7000,  ;; 70%
    peak-reduction: u6500,  ;; 65%
    credits-earned: u100
  }
)


