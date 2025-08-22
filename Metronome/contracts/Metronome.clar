;; Metronome - Precision Nutrition Measurement and Tracking Contract
;; A subsidiary contract to CalorieMiner focused on consistent measurement standards and data validation

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-invalid-measurement (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-contract-paused (err u205))
(define-constant err-invalid-precision (err u206))
(define-constant err-measurement-out-of-range (err u207))
(define-constant err-invalid-unit (err u208))
(define-constant err-consistency-violation (err u209))
(define-constant err-invalid-timestamp (err u210))
(define-constant err-insufficient-data (err u211))

;; Data Variables
(define-data-var contract-paused bool false)
(define-data-var total-measurements uint u0)
(define-data-var measurement-precision uint u100) ;; 2 decimal places (multiply by 100)
(define-data-var consistency-threshold uint u5) ;; 5% variance allowed
(define-data-var minimum-sample-size uint u3) ;; Minimum measurements for consistency check
(define-data-var next-measurement-id uint u1)
(define-data-var authorized-calorie-miner principal 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM) ;; Placeholder

;; Measurement Types
(define-constant measurement-type-calories u1)
(define-constant measurement-type-protein u2)
(define-constant measurement-type-carbs u3)
(define-constant measurement-type-fats u4)
(define-constant measurement-type-fiber u5)
(define-constant measurement-type-sodium u6)
(define-constant measurement-type-sugar u7)
(define-constant measurement-type-water u8)
(define-constant measurement-type-weight u9)
(define-constant measurement-type-portion u10)

;; Unit Types
(define-constant unit-grams u1)
(define-constant unit-milligrams u2)
(define-constant unit-milliliters u3)
(define-constant unit-ounces u4)
(define-constant unit-cups u5)
(define-constant unit-tablespoons u6)
(define-constant unit-teaspoons u7)
(define-constant unit-pounds u8)
(define-constant unit-kilograms u9)
(define-constant unit-liters u10)

;; Data Maps
(define-map measurement-standards
  { measurement-type: uint }
  {
    name: (string-ascii 50),
    min-value: uint,
    max-value: uint,
    default-unit: uint,
    precision-factor: uint,
    is-active: bool
  }
)

(define-map precision-measurements
  { measurement-id: uint }
  {
    user-address: principal,
    measurement-type: uint,
    value: uint, ;; Stored with precision factor applied
    unit: uint,
    raw-value: uint, ;; Original value before precision adjustment
    timestamp: uint,
    source: (string-ascii 100), ;; Data source (manual, scanner, api, etc.)
    confidence-score: uint, ;; 1-100 confidence in measurement accuracy
    validated: bool,
    created-block: uint
  }
)

(define-map user-measurement-stats
  { user-address: principal, measurement-type: uint }
  {
    total-measurements: uint,
    average-value: uint,
    min-value: uint,
    max-value: uint,
    consistency-score: uint, ;; 1-100 based on measurement variance
    last-measurement-block: uint,
    last-measurement-value: uint
  }
)

(define-map measurement-consistency-log
  { user-address: principal, date: uint }
  {
    measurements-count: uint,
    consistency-violations: uint,
    average-confidence: uint,
    total-variance: uint
  }
)

(define-map authorized-validators
  { validator-address: principal }
  { is-authorized: bool }
)

(define-map unit-conversion-rates
  { from-unit: uint, to-unit: uint }
  { conversion-factor: uint } ;; Multiplied by precision factor
)

(define-map food-portion-standards
  { food-category: uint }
  {
    standard-portion-grams: uint,
    calories-per-gram: uint,
    protein-ratio: uint, ;; Percentage * 100
    carb-ratio: uint,
    fat-ratio: uint
  }
)

;; Read-only functions
(define-read-only (get-measurement-standard (measurement-type uint))
  (map-get? measurement-standards { measurement-type: measurement-type })
)

(define-read-only (get-precision-measurement (measurement-id uint))
  (map-get? precision-measurements { measurement-id: measurement-id })
)

(define-read-only (get-user-measurement-stats (user-address principal) (measurement-type uint))
  (map-get? user-measurement-stats { user-address: user-address, measurement-type: measurement-type })
)

(define-read-only (get-consistency-log (user-address principal) (date uint))
  (map-get? measurement-consistency-log { user-address: user-address, date: date })
)

(define-read-only (get-conversion-rate (from-unit uint) (to-unit uint))
  (map-get? unit-conversion-rates { from-unit: from-unit, to-unit: to-unit })
)

(define-read-only (get-portion-standard (food-category uint))
  (map-get? food-portion-standards { food-category: food-category })
)

(define-read-only (is-validator-authorized (validator-addr principal))
  (default-to false (get is-authorized (map-get? authorized-validators { validator-address: validator-addr })))
)

(define-read-only (get-total-measurements)
  (var-get total-measurements)
)

(define-read-only (get-measurement-precision)
  (var-get measurement-precision)
)

(define-read-only (is-contract-paused)
  (var-get contract-paused)
)

(define-read-only (calculate-precision-value (raw-value uint) (measurement-type uint))
  (let
    (
      (standard (unwrap! (get-measurement-standard measurement-type) (err err-not-found)))
      (precision-factor (get precision-factor standard))
    )
    (ok (* raw-value precision-factor))
  )
)

(define-read-only (convert-units (value uint) (from-unit uint) (to-unit uint))
  (if (is-eq from-unit to-unit)
    (ok value)
    (let
      (
        (conversion (map-get? unit-conversion-rates { from-unit: from-unit, to-unit: to-unit }))
      )
      (match conversion
        rate-data
        (ok (/ (* value (get conversion-factor rate-data)) (var-get measurement-precision)))
        (err err-not-found)
      )
    )
  )
)

(define-read-only (get-current-date)
  (/ stacks-block-height u144)
)

;; Private functions
(define-private (is-valid-measurement-type (measurement-type uint))
  (and (>= measurement-type u1) (<= measurement-type u10))
)

(define-private (is-valid-unit (unit uint))
  (and (>= unit u1) (<= unit u10))
)

(define-private (is-measurement-in-range (value uint) (measurement-type uint))
  (let
    (
      (standard (map-get? measurement-standards { measurement-type: measurement-type }))
    )
    (match standard
      std-data
      (and (>= value (get min-value std-data))
           (<= value (get max-value std-data)))
      false
    )
  )
)

(define-private (calculate-simple-variance (current-avg uint) (new-value uint) (measurement-count uint))
  (if (<= measurement-count u1)
    u0
    (let
      (
        (diff (if (>= new-value current-avg) 
                 (- new-value current-avg) 
                 (- current-avg new-value)))
        (percentage-diff (if (> current-avg u0) 
                           (/ (* diff u100) current-avg) 
                           u0))
      )
      percentage-diff
    )
  )
)

(define-private (update-user-stats (user-address principal) (measurement-type uint) (new-value uint))
  (let
    (
      (current-stats (map-get? user-measurement-stats { user-address: user-address, measurement-type: measurement-type }))
    )
    (match current-stats
      stats
      (let
        (
          (new-count (+ (get total-measurements stats) u1))
          (old-avg (get average-value stats))
          (new-avg (/ (+ (* old-avg (get total-measurements stats)) new-value) new-count))
          (new-min (if (< new-value (get min-value stats)) new-value (get min-value stats)))
          (new-max (if (> new-value (get max-value stats)) new-value (get max-value stats)))
          (variance (calculate-simple-variance old-avg new-value (get total-measurements stats)))
          (decreased-score (if (>= (get consistency-score stats) u10) 
                             (- (get consistency-score stats) u10) 
                             u0))
          (increased-score (if (<= (get consistency-score stats) u95) 
                             (+ (get consistency-score stats) u5) 
                             u100))
          (new-consistency (if (> variance (var-get consistency-threshold)) 
                             decreased-score
                             increased-score))
        )
        (map-set user-measurement-stats
          { user-address: user-address, measurement-type: measurement-type }
          {
            total-measurements: new-count,
            average-value: new-avg,
            min-value: new-min,
            max-value: new-max,
            consistency-score: new-consistency,
            last-measurement-block: stacks-block-height,
            last-measurement-value: new-value
          }
        )
      )
      ;; First measurement for this user/type
      (map-set user-measurement-stats
        { user-address: user-address, measurement-type: measurement-type }
        {
          total-measurements: u1,
          average-value: new-value,
          min-value: new-value,
          max-value: new-value,
          consistency-score: u100, ;; Perfect score for single measurement
          last-measurement-block: stacks-block-height,
          last-measurement-value: new-value
        }
      )
    )
  )
)

(define-private (validate-measurement-consistency (user-address principal) (measurement-type uint) (new-value uint))
  (let
    (
      (stats (map-get? user-measurement-stats { user-address: user-address, measurement-type: measurement-type }))
    )
    (match stats
      user-stats
      (if (>= (get total-measurements user-stats) (var-get minimum-sample-size))
        (let
          (
            (avg (get average-value user-stats))
            (threshold-amount (/ (* avg (var-get consistency-threshold)) u100))
            (upper-bound (+ avg threshold-amount))
            (lower-bound (if (>= avg threshold-amount) (- avg threshold-amount) u0))
          )
          (and (>= new-value lower-bound) (<= new-value upper-bound))
        )
        true ;; Not enough data for consistency check
      )
      true ;; No previous measurements
    )
  )
)

;; Public functions

;; Initialize measurement standards
(define-public (initialize-measurement-standards)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    ;; Initialize calorie measurement standard
    (map-set measurement-standards
      { measurement-type: measurement-type-calories }
      {
        name: "Calories",
        min-value: u0,
        max-value: u1000000, ;; 10,000 calories max (100x precision)
        default-unit: unit-grams,
        precision-factor: u100,
        is-active: true
      }
    )
    
    ;; Initialize protein measurement standard
    (map-set measurement-standards
      { measurement-type: measurement-type-protein }
      {
        name: "Protein",
        min-value: u0,
        max-value: u50000, ;; 500g max (100x precision)
        default-unit: unit-grams,
        precision-factor: u100,
        is-active: true
      }
    )
    
    ;; Initialize carbs measurement standard
    (map-set measurement-standards
      { measurement-type: measurement-type-carbs }
      {
        name: "Carbohydrates",
        min-value: u0,
        max-value: u100000, ;; 1000g max (100x precision)
        default-unit: unit-grams,
        precision-factor: u100,
        is-active: true
      }
    )
    
    ;; Initialize fats measurement standard
    (map-set measurement-standards
      { measurement-type: measurement-type-fats }
      {
        name: "Fats",
        min-value: u0,
        max-value: u50000, ;; 500g max (100x precision)
        default-unit: unit-grams,
        precision-factor: u100,
        is-active: true
      }
    )
    
    ;; Initialize water measurement standard
    (map-set measurement-standards
      { measurement-type: measurement-type-water }
      {
        name: "Water",
        min-value: u0,
        max-value: u1000000, ;; 10L max (100x precision)
        default-unit: unit-milliliters,
        precision-factor: u100,
        is-active: true
      }
    )
    
    (ok true)
  )
)

;; Initialize unit conversion rates
(define-public (initialize-conversion-rates)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    ;; Grams to milligrams
    (map-set unit-conversion-rates
      { from-unit: unit-grams, to-unit: unit-milligrams }
      { conversion-factor: u100000 } ;; 1g = 1000mg (100x precision)
    )
    
    ;; Milligrams to grams
    (map-set unit-conversion-rates
      { from-unit: unit-milligrams, to-unit: unit-grams }
      { conversion-factor: u1 } ;; 1000mg = 1g (with precision)
    )
    
    ;; Milliliters to liters
    (map-set unit-conversion-rates
      { from-unit: unit-milliliters, to-unit: unit-liters }
      { conversion-factor: u1 } ;; 1000ml = 1L (with precision)
    )
    
    ;; Liters to milliliters
    (map-set unit-conversion-rates
      { from-unit: unit-liters, to-unit: unit-milliliters }
      { conversion-factor: u100000 } ;; 1L = 1000ml (100x precision)
    )
    
    ;; Ounces to grams (approximately)
    (map-set unit-conversion-rates
      { from-unit: unit-ounces, to-unit: unit-grams }
      { conversion-factor: u2835 } ;; 1oz ~= 28.35g (100x precision)
    )
    
    ;; Pounds to kilograms
    (map-set unit-conversion-rates
      { from-unit: unit-pounds, to-unit: unit-kilograms }
      { conversion-factor: u45 } ;; 1lb ~= 0.45kg (100x precision)
    )
    
    (ok true)
  )
)

;; Record a precision measurement
(define-public (record-measurement 
  (measurement-type uint) 
  (raw-value uint) 
  (unit uint) 
  (source (string-ascii 100))
  (confidence-score uint))
  (let
    (
      (user-address tx-sender)
      (measurement-id (var-get next-measurement-id))
      (current-date (get-current-date))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-valid-measurement-type measurement-type) err-invalid-measurement)
    (asserts! (is-valid-unit unit) err-invalid-unit)
    (asserts! (> raw-value u0) err-invalid-measurement)
    (asserts! (and (>= confidence-score u1) (<= confidence-score u100)) err-invalid-precision)
    
    ;; Calculate precision value
    (let
      (
        (precision-value (unwrap! (calculate-precision-value raw-value measurement-type) err-invalid-precision))
      )
      (asserts! (is-measurement-in-range precision-value measurement-type) err-measurement-out-of-range)
      
      ;; Check consistency if enough previous measurements exist
      (let
        (
          (is-consistent (validate-measurement-consistency user-address measurement-type precision-value))
        )
        ;; Record measurement even if not consistent, but flag it
        (map-set precision-measurements
          { measurement-id: measurement-id }
          {
            user-address: user-address,
            measurement-type: measurement-type,
            value: precision-value,
            unit: unit,
            raw-value: raw-value,
            timestamp: current-date,
            source: source,
            confidence-score: confidence-score,
            validated: is-consistent,
            created-block: stacks-block-height
          }
        )
        
        ;; Update user statistics
        (update-user-stats user-address measurement-type precision-value)
        
        ;; Update daily consistency log
        (let
          (
            (daily-log (map-get? measurement-consistency-log { user-address: user-address, date: current-date }))
          )
          (match daily-log
            log-data
            (map-set measurement-consistency-log
              { user-address: user-address, date: current-date }
              {
                measurements-count: (+ (get measurements-count log-data) u1),
                consistency-violations: (+ (get consistency-violations log-data) (if is-consistent u0 u1)),
                average-confidence: (/ (+ (* (get average-confidence log-data) (get measurements-count log-data)) confidence-score) 
                                      (+ (get measurements-count log-data) u1)),
                total-variance: (get total-variance log-data)
              }
            )
            (map-set measurement-consistency-log
              { user-address: user-address, date: current-date }
              {
                measurements-count: u1,
                consistency-violations: (if is-consistent u0 u1),
                average-confidence: confidence-score,
                total-variance: u0
              }
            )
          )
        )
        
        ;; Update counters
        (var-set next-measurement-id (+ measurement-id u1))
        (var-set total-measurements (+ (var-get total-measurements) u1))
        
        (ok measurement-id)
      )
    )
  )
)

;; Validate a measurement (for authorized validators)
(define-public (validate-measurement (measurement-id uint) (is-valid bool))
  (let
    (
      (measurement (unwrap! (get-precision-measurement measurement-id) err-not-found))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (or (is-validator-authorized tx-sender) 
                  (is-eq tx-sender (var-get authorized-calorie-miner))) err-unauthorized)
    
    (map-set precision-measurements
      { measurement-id: measurement-id }
      (merge measurement { validated: is-valid })
    )
    
    (ok true)
  )
)

;; Get measurement history for user
(define-read-only (get-user-measurement-summary (user-address principal))
  (let
    (
      (calories-stats (get-user-measurement-stats user-address measurement-type-calories))
      (protein-stats (get-user-measurement-stats user-address measurement-type-protein))
      (carbs-stats (get-user-measurement-stats user-address measurement-type-carbs))
      (fats-stats (get-user-measurement-stats user-address measurement-type-fats))
      (water-stats (get-user-measurement-stats user-address measurement-type-water))
    )
    {
      calories: calories-stats,
      protein: protein-stats,
      carbs: carbs-stats,
      fats: fats-stats,
      water: water-stats
    }
  )
)

;; Admin functions

;; Set CalorieMiner contract address
(define-public (set-calorie-miner-address (new-address principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set authorized-calorie-miner new-address)
    (ok true)
  )
)

;; Authorize validator
(define-public (authorize-validator (validator-addr principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set authorized-validators
      { validator-address: validator-addr }
      { is-authorized: true }
    )
    (ok true)
  )
)

;; Revoke validator authorization
(define-public (revoke-validator (validator-addr principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set authorized-validators
      { validator-address: validator-addr }
      { is-authorized: false }
    )
    (ok true)
  )
)

;; Update measurement precision
(define-public (update-measurement-precision (new-precision uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-precision u0) err-invalid-precision)
    (var-set measurement-precision new-precision)
    (ok true)
  )
)

;; Update consistency threshold
(define-public (update-consistency-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (and (> new-threshold u0) (<= new-threshold u100)) err-invalid-measurement)
    (var-set consistency-threshold new-threshold)
    (ok true)
  )
)

;; Pause/unpause contract
(define-public (set-contract-paused (paused bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused paused)
    (ok paused)
  )
)

;; Update measurement standard
(define-public (update-measurement-standard 
  (measurement-type uint) 
  (name (string-ascii 50))
  (min-value uint) 
  (max-value uint)
  (default-unit uint)
  (precision-factor uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-valid-measurement-type measurement-type) err-invalid-measurement)
    (asserts! (is-valid-unit default-unit) err-invalid-unit)
    (asserts! (< min-value max-value) err-invalid-measurement)
    (asserts! (> precision-factor u0) err-invalid-precision)
    
    (map-set measurement-standards
      { measurement-type: measurement-type }
      {
        name: name,
        min-value: min-value,
        max-value: max-value,
        default-unit: default-unit,
        precision-factor: precision-factor,
        is-active: true
      }
    )
    
    (ok true)
  )
)

;; Emergency functions
(define-public (emergency-pause)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused true)
    (ok true)
  )
)