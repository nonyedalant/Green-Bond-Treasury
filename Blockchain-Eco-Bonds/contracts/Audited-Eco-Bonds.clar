;; Eco-Bond Platform: Decentralized Green Finance Infrastructure Contract
;; A comprehensive smart contract system for issuing, trading, and managing green bonds
;; backed by verifiable environmental projects with automated coupon payments and impact tracking

;; Error codes for contract operations
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-BOND-NOT-FOUND (err u101))
(define-constant ERR-BOND-ALREADY-EXISTS (err u102))
(define-constant ERR-INSUFFICIENT-FUNDS (err u103))
(define-constant ERR-BOND-NOT-ACTIVE (err u104))
(define-constant ERR-BOND-ALREADY-MATURED (err u105))
(define-constant ERR-INVESTMENT-TOO-SMALL (err u106))
(define-constant ERR-PROJECT-NOT-VERIFIED (err u107))
(define-constant ERR-INVALID-MATURITY-DATE (err u108))
(define-constant ERR-BOND-OVERSUBSCRIBED (err u109))
(define-constant ERR-IMPACT-ALREADY-REPORTED (err u110))
(define-constant ERR-INVALID-IMPACT-DATA (err u111))
(define-constant ERR-COUPON-ALREADY-PAID (err u112))
(define-constant ERR-INVALID-INPUT (err u113))
(define-constant ERR-INVALID-BOND-ID (err u114))

;; Platform constraints and business rules
(define-constant minimum-investment-amount u1000000)
(define-constant maximum-bond-duration u31536000)
(define-constant minimum-bond-duration u2592000)
(define-constant coupon-payment-interval u7776000)
(define-constant maximum-target-amount u1000000000000)
(define-constant maximum-interest-rate u2000)
(define-constant maximum-platform-fee u1000)

;; Contract administrator principal
(define-constant contract-owner tx-sender)

;; Core bond data structure storing all bond attributes
(define-map ecological-bonds
  { bond-identifier: uint }
  {
    bond-issuer: principal,
    project-title: (string-utf8 100),
    project-details: (string-utf8 500),
    fundraising-goal: uint,
    funds-raised: uint,
    annual-yield-rate: uint,
    maturity-timestamp: uint,
    issuance-timestamp: uint,
    current-status: (string-ascii 20),
    environmental-category: (string-ascii 50),
    impact-goal-metric: uint,
    verification-complete: bool
  }
)

;; Investor position tracking for each bond
(define-map investor-positions
  { bond-identifier: uint, investor-address: principal }
  {
    principal-invested: uint,
    investment-timestamp: uint,
    last-coupon-timestamp: uint
  }
)

;; Environmental impact documentation by reporting period
(define-map environmental-reports
  { bond-identifier: uint, reporting-period: uint }
  {
    report-submitter: principal,
    carbon-offset-tons: uint,
    energy-conserved-kwh: uint,
    water-conserved-liters: uint,
    submission-timestamp: uint,
    auditor-verified: bool
  }
)

;; Historical coupon payment records
(define-map coupon-distribution-log
  { bond-identifier: uint, distribution-period: uint }
  {
    distribution-timestamp: uint,
    payment-per-unit: uint,
    total-distributed: uint
  }
)

;; Platform-wide counters and configuration
(define-data-var next-bond-identifier uint u0)
(define-data-var platform-fee-basis-points uint u50)
(define-data-var cumulative-bonds-issued uint u0)
(define-data-var cumulative-capital-raised uint u0)

;; Access control lists for different roles
(define-map authorized-auditors principal bool)
(define-map authorized-bond-issuers principal bool)

;; Bootstrap contract with owner privileges
(map-set authorized-bond-issuers contract-owner true)
(map-set authorized-auditors contract-owner true)

;; Validates bond identifier is within valid range
(define-private (validate-bond-identifier (bond-identifier uint))
  (and 
    (> bond-identifier u0) 
    (<= bond-identifier (var-get next-bond-identifier))
  )
)

;; Ensures UTF-8 strings contain actual content
(define-private (validate-utf8-content (text-input (string-utf8 500)))
  (> (len text-input) u0)
)

;; Ensures ASCII strings contain actual content
(define-private (validate-ascii-content (text-input (string-ascii 50)))
  (> (len text-input) u0)
)

;; Prevents contract address from being used as user principal
(define-private (validate-user-principal (user-address principal))
  (not (is-eq user-address (as-contract tx-sender)))
)

;; Validates monetary amounts are positive and within bounds
(define-private (validate-monetary-amount (amount-value uint))
  (and 
    (> amount-value u0)
    (<= amount-value maximum-target-amount)
  )
)

;; Retrieves complete bond information by identifier
(define-read-only (get-bond-information (bond-identifier uint))
  (if (validate-bond-identifier bond-identifier)
    (map-get? ecological-bonds { bond-identifier: bond-identifier })
    none
  )
)

;; Retrieves investor's stake in specific bond
(define-read-only (get-investor-stake (bond-identifier uint) (investor-address principal))
  (if (and (validate-bond-identifier bond-identifier) (validate-user-principal investor-address))
    (map-get? investor-positions { bond-identifier: bond-identifier, investor-address: investor-address })
    none
  )
)

;; Retrieves environmental impact report for given period
(define-read-only (get-environmental-report (bond-identifier uint) (reporting-period uint))
  (if (validate-bond-identifier bond-identifier)
    (map-get? environmental-reports { bond-identifier: bond-identifier, reporting-period: reporting-period })
    none
  )
)

;; Retrieves historical coupon payment data
(define-read-only (get-coupon-distribution-record (bond-identifier uint) (distribution-period uint))
  (if (validate-bond-identifier bond-identifier)
    (map-get? coupon-distribution-log { bond-identifier: bond-identifier, distribution-period: distribution-period })
    none
  )
)

;; Calculates quarterly coupon payment for investor
(define-read-only (calculate-investor-coupon (bond-identifier uint) (investor-address principal))
  (let (
    (bond-data-option (get-bond-information bond-identifier))
    (stake-data-option (get-investor-stake bond-identifier investor-address))
  )
    (match bond-data-option
      bond-record
      (match stake-data-option
        stake-record
        (let (
          (invested-principal (get principal-invested stake-record))
          (yield-rate (get annual-yield-rate bond-record))
          (quarterly-coupon (/ (* invested-principal yield-rate) u40000))
        )
          (ok quarterly-coupon)
        )
        ERR-BOND-NOT-FOUND
      )
      ERR-BOND-NOT-FOUND
    )
  )
)

;; Checks if principal has bond issuance authorization
(define-read-only (check-issuer-authorization (user-address principal))
  (default-to false (map-get? authorized-bond-issuers user-address))
)

;; Checks if principal has auditor authorization
(define-read-only (check-auditor-authorization (user-address principal))
  (default-to false (map-get? authorized-auditors user-address))
)

;; Returns aggregated platform metrics
(define-read-only (get-platform-metrics)
  {
    total-bonds: (var-get cumulative-bonds-issued),
    total-investment: (var-get cumulative-capital-raised),
    current-bond-counter: (var-get next-bond-identifier),
    platform-fee-rate: (var-get platform-fee-basis-points)
  }
)

;; Grants bond issuance privileges to new principal
(define-public (authorize-bond-issuer (issuer-address principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-user-principal issuer-address) ERR-INVALID-INPUT)
    (ok (map-set authorized-bond-issuers issuer-address true))
  )
)

;; Grants environmental auditing privileges to new principal
(define-public (authorize-environmental-auditor (auditor-address principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-user-principal auditor-address) ERR-INVALID-INPUT)
    (ok (map-set authorized-auditors auditor-address true))
  )
)

;; Creates new green bond with specified parameters
(define-public (create-ecological-bond 
  (project-title (string-utf8 100))
  (project-details (string-utf8 500))
  (fundraising-goal uint)
  (annual-yield-rate uint)
  (duration-in-seconds uint)
  (environmental-category (string-ascii 50))
  (impact-goal-metric uint))
  (let (
    (new-bond-identifier (+ (var-get next-bond-identifier) u1))
    (current-block-time (unwrap-panic (get-block-info? time (- block-height u1))))
    (calculated-maturity (+ current-block-time duration-in-seconds))
  )
    (asserts! (check-issuer-authorization tx-sender) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-utf8-content project-title) ERR-INVALID-INPUT)
    (asserts! (validate-utf8-content project-details) ERR-INVALID-INPUT)
    (asserts! (validate-ascii-content environmental-category) ERR-INVALID-INPUT)
    (asserts! (validate-monetary-amount fundraising-goal) ERR-INVALID-INPUT)
    (asserts! (validate-monetary-amount impact-goal-metric) ERR-INVALID-INPUT)
    (asserts! (>= duration-in-seconds minimum-bond-duration) ERR-INVALID-MATURITY-DATE)
    (asserts! (<= duration-in-seconds maximum-bond-duration) ERR-INVALID-MATURITY-DATE)
    (asserts! (<= annual-yield-rate maximum-interest-rate) ERR-INVALID-IMPACT-DATA)
    
    (map-set ecological-bonds
      { bond-identifier: new-bond-identifier }
      {
        bond-issuer: tx-sender,
        project-title: project-title,
        project-details: project-details,
        fundraising-goal: fundraising-goal,
        funds-raised: u0,
        annual-yield-rate: annual-yield-rate,
        maturity-timestamp: calculated-maturity,
        issuance-timestamp: current-block-time,
        current-status: "active",
        environmental-category: environmental-category,
        impact-goal-metric: impact-goal-metric,
        verification-complete: false
      }
    )
    
    (var-set next-bond-identifier new-bond-identifier)
    (var-set cumulative-bonds-issued (+ (var-get cumulative-bonds-issued) u1))
    
    (ok new-bond-identifier)
  )
)

;; Processes investor contribution to active bond
(define-public (contribute-to-bond (bond-identifier uint) (contribution-amount uint))
  (let (
    (bond-data-option (get-bond-information bond-identifier))
    (current-block-time (unwrap-panic (get-block-info? time (- block-height u1))))
    (platform-fee-amount (/ (* contribution-amount (var-get platform-fee-basis-points)) u10000))
    (net-contribution (- contribution-amount platform-fee-amount))
  )
    (asserts! (validate-bond-identifier bond-identifier) ERR-INVALID-BOND-ID)
    (asserts! (validate-monetary-amount contribution-amount) ERR-INVALID-INPUT)
    
    (match bond-data-option
      bond-record
      (begin
        (asserts! (>= contribution-amount minimum-investment-amount) ERR-INVESTMENT-TOO-SMALL)
        (asserts! (is-eq (get current-status bond-record) "active") ERR-BOND-NOT-ACTIVE)
        (asserts! (< current-block-time (get maturity-timestamp bond-record)) ERR-BOND-ALREADY-MATURED)
        (asserts! (<= (+ (get funds-raised bond-record) net-contribution) (get fundraising-goal bond-record)) ERR-BOND-OVERSUBSCRIBED)
        
        (try! (stx-transfer? contribution-amount tx-sender (as-contract tx-sender)))
        
        (let (
          (existing-stake-option (get-investor-stake bond-identifier tx-sender))
        )
          (match existing-stake-option
            existing-stake
            (map-set investor-positions
              { bond-identifier: bond-identifier, investor-address: tx-sender }
              {
                principal-invested: (+ (get principal-invested existing-stake) net-contribution),
                investment-timestamp: (get investment-timestamp existing-stake),
                last-coupon-timestamp: (get last-coupon-timestamp existing-stake)
              }
            )
            (map-set investor-positions
              { bond-identifier: bond-identifier, investor-address: tx-sender }
              {
                principal-invested: net-contribution,
                investment-timestamp: current-block-time,
                last-coupon-timestamp: current-block-time
              }
            )
          )
        )
        
        (map-set ecological-bonds
          { bond-identifier: bond-identifier }
          (merge bond-record { funds-raised: (+ (get funds-raised bond-record) net-contribution) })
        )
        
        (var-set cumulative-capital-raised (+ (var-get cumulative-capital-raised) net-contribution))
        
        (ok net-contribution)
      )
      ERR-BOND-NOT-FOUND
    )
  )
)

;; Certifies environmental project as legitimate
(define-public (certify-environmental-project (bond-identifier uint))
  (let (
    (bond-data-option (get-bond-information bond-identifier))
  )
    (asserts! (validate-bond-identifier bond-identifier) ERR-INVALID-BOND-ID)
    
    (match bond-data-option
      bond-record
      (begin
        (asserts! (check-auditor-authorization tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (not (get verification-complete bond-record)) ERR-IMPACT-ALREADY-REPORTED)
        
        (map-set ecological-bonds
          { bond-identifier: bond-identifier }
          (merge bond-record { verification-complete: true })
        )
        
        (ok true)
      )
      ERR-BOND-NOT-FOUND
    )
  )
)

;; Records environmental impact metrics for period
(define-public (record-environmental-impact 
  (bond-identifier uint) 
  (reporting-period uint)
  (carbon-offset-tons uint)
  (energy-conserved-kwh uint)
  (water-conserved-liters uint))
  (let (
    (bond-data-option (get-bond-information bond-identifier))
    (current-block-time (unwrap-panic (get-block-info? time (- block-height u1))))
    (existing-report-option (get-environmental-report bond-identifier reporting-period))
  )
    (asserts! (validate-bond-identifier bond-identifier) ERR-INVALID-BOND-ID)
    (asserts! (> reporting-period u0) ERR-INVALID-INPUT)
    
    (match bond-data-option
      bond-record
      (begin
        (asserts! (is-eq tx-sender (get bond-issuer bond-record)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-none existing-report-option) ERR-IMPACT-ALREADY-REPORTED)
        (asserts! (or (> carbon-offset-tons u0) (> energy-conserved-kwh u0) (> water-conserved-liters u0)) ERR-INVALID-IMPACT-DATA)
        
        (map-set environmental-reports
          { bond-identifier: bond-identifier, reporting-period: reporting-period }
          {
            report-submitter: tx-sender,
            carbon-offset-tons: carbon-offset-tons,
            energy-conserved-kwh: energy-conserved-kwh,
            water-conserved-liters: water-conserved-liters,
            submission-timestamp: current-block-time,
            auditor-verified: false
          }
        )
        
        (ok true)
      )
      ERR-BOND-NOT-FOUND
    )
  )
)

;; Audits and certifies environmental impact report
(define-public (certify-impact-report (bond-identifier uint) (reporting-period uint))
  (let (
    (report-data-option (get-environmental-report bond-identifier reporting-period))
  )
    (asserts! (validate-bond-identifier bond-identifier) ERR-INVALID-BOND-ID)
    (asserts! (> reporting-period u0) ERR-INVALID-INPUT)
    
    (match report-data-option
      report-record
      (begin
        (asserts! (check-auditor-authorization tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (not (get auditor-verified report-record)) ERR-IMPACT-ALREADY-REPORTED)
        
        (map-set environmental-reports
          { bond-identifier: bond-identifier, reporting-period: reporting-period }
          (merge report-record { auditor-verified: true })
        )
        
        (ok true)
      )
      ERR-BOND-NOT-FOUND
    )
  )
)

;; Processes quarterly coupon payment to investor
(define-public (withdraw-coupon-payment (bond-identifier uint))
  (let (
    (bond-data-option (get-bond-information bond-identifier))
    (stake-data-option (get-investor-stake bond-identifier tx-sender))
    (current-block-time (unwrap-panic (get-block-info? time (- block-height u1))))
  )
    (asserts! (validate-bond-identifier bond-identifier) ERR-INVALID-BOND-ID)
    
    (match bond-data-option
      bond-record
      (match stake-data-option
        stake-record
        (let (
          (last-withdrawal (get last-coupon-timestamp stake-record))
          (elapsed-time (- current-block-time last-withdrawal))
        )
          (asserts! (>= elapsed-time coupon-payment-interval) ERR-COUPON-ALREADY-PAID)
          (asserts! (or (is-eq (get current-status bond-record) "active") (is-eq (get current-status bond-record) "mature")) ERR-BOND-NOT-ACTIVE)
          
          (let (
            (invested-principal (get principal-invested stake-record))
            (yield-rate (get annual-yield-rate bond-record))
            (quarterly-coupon (/ (* invested-principal yield-rate) u40000))
          )
            (try! (as-contract (stx-transfer? quarterly-coupon tx-sender tx-sender)))
            
            (map-set investor-positions
              { bond-identifier: bond-identifier, investor-address: tx-sender }
              (merge stake-record { last-coupon-timestamp: current-block-time })
            )
            
            (ok quarterly-coupon)
          )
        )
        ERR-BOND-NOT-FOUND
      )
      ERR-BOND-NOT-FOUND
    )
  )
)

;; Transitions bond to mature status at maturity date
(define-public (finalize-bond-maturity (bond-identifier uint))
  (let (
    (bond-data-option (get-bond-information bond-identifier))
    (current-block-time (unwrap-panic (get-block-info? time (- block-height u1))))
  )
    (asserts! (validate-bond-identifier bond-identifier) ERR-INVALID-BOND-ID)
    
    (match bond-data-option
      bond-record
      (begin
        (asserts! (is-eq tx-sender (get bond-issuer bond-record)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (>= current-block-time (get maturity-timestamp bond-record)) ERR-BOND-NOT-ACTIVE)
        (asserts! (is-eq (get current-status bond-record) "active") ERR-BOND-ALREADY-MATURED)
        
        (map-set ecological-bonds
          { bond-identifier: bond-identifier }
          (merge bond-record { current-status: "mature" })
        )
        
        (ok true)
      )
      ERR-BOND-NOT-FOUND
    )
  )
)

;; Returns invested principal to investor at maturity
(define-public (withdraw-principal-at-maturity (bond-identifier uint))
  (let (
    (bond-data-option (get-bond-information bond-identifier))
    (stake-data-option (get-investor-stake bond-identifier tx-sender))
  )
    (asserts! (validate-bond-identifier bond-identifier) ERR-INVALID-BOND-ID)
    
    (match bond-data-option
      bond-record
      (match stake-data-option
        stake-record
        (begin
          (asserts! (is-eq (get current-status bond-record) "mature") ERR-BOND-NOT-ACTIVE)
          
          (let (
            (principal-amount (get principal-invested stake-record))
          )
            (try! (as-contract (stx-transfer? principal-amount tx-sender tx-sender)))
            
            (map-delete investor-positions { bond-identifier: bond-identifier, investor-address: tx-sender })
            
            (ok principal-amount)
          )
        )
        ERR-BOND-NOT-FOUND
      )
      ERR-BOND-NOT-FOUND
    )
  )
)

;; Updates platform fee percentage
(define-public (adjust-platform-fee (new-fee-rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (<= new-fee-rate maximum-platform-fee) ERR-INVALID-IMPACT-DATA)
    (ok (var-set platform-fee-basis-points new-fee-rate))
  )
)