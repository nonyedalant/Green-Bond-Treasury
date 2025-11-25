# Eco-Bond Platform: Decentralized Green Finance Infrastructure

## Overview

The Eco-Bond Platform is a comprehensive smart contract system built on the Stacks blockchain for issuing, trading, and managing green bonds backed by verifiable environmental projects. The platform enables automated coupon payments, impact tracking, and transparent environmental reporting.

## Key Features

- Decentralized green bond issuance and management
- Automated quarterly coupon payments
- Environmental impact tracking and verification
- Role-based access control for issuers and auditors
- Principal protection with maturity-based withdrawals
- Platform fee mechanism for sustainability
- Comprehensive investment tracking

## Contract Architecture

### Data Structures

**Ecological Bonds Map**
Stores core bond information including issuer details, fundraising targets, interest rates, maturity dates, and environmental impact goals.

**Investor Positions Map**
Tracks individual investor stakes in each bond, including principal invested, investment timestamp, and last coupon withdrawal date.

**Environmental Reports Map**
Documents environmental impact metrics by reporting period, including carbon offsets, energy conservation, and water savings.

**Coupon Distribution Log Map**
Maintains historical records of coupon payments for audit and transparency purposes.

### Platform Constants

- Minimum Investment: 1,000,000 microSTX (1 STX)
- Maximum Bond Duration: 31,536,000 seconds (1 year)
- Minimum Bond Duration: 2,592,000 seconds (30 days)
- Coupon Payment Interval: 7,776,000 seconds (90 days)
- Maximum Target Amount: 1,000,000,000,000 microSTX
- Maximum Interest Rate: 2000 basis points (20%)
- Maximum Platform Fee: 1000 basis points (10%)
- Default Platform Fee: 50 basis points (0.5%)

## Core Functions

### Administrative Functions

**authorize-bond-issuer**
```clarity
(authorize-bond-issuer (issuer-address principal))
```
Grants bond issuance privileges to a specified principal. Only callable by contract owner.

**authorize-environmental-auditor**
```clarity
(authorize-environmental-auditor (auditor-address principal))
```
Grants environmental auditing privileges to a specified principal. Only callable by contract owner.

**adjust-platform-fee**
```clarity
(adjust-platform-fee (new-fee-rate uint))
```
Updates the platform fee rate in basis points. Only callable by contract owner.

### Bond Management Functions

**create-ecological-bond**
```clarity
(create-ecological-bond 
  (project-title (string-utf8 100))
  (project-details (string-utf8 500))
  (fundraising-goal uint)
  (annual-yield-rate uint)
  (duration-in-seconds uint)
  (environmental-category (string-ascii 50))
  (impact-goal-metric uint))
```
Creates a new green bond with specified parameters. Caller must be an authorized issuer.

Parameters:
- project-title: Brief title of the environmental project
- project-details: Detailed description of the project
- fundraising-goal: Target amount to raise in microSTX
- annual-yield-rate: Annual interest rate in basis points
- duration-in-seconds: Bond duration from issuance to maturity
- environmental-category: Category of environmental impact
- impact-goal-metric: Quantified environmental impact goal

**certify-environmental-project**
```clarity
(certify-environmental-project (bond-identifier uint))
```
Marks a bond's environmental project as verified. Only callable by authorized auditors.

**finalize-bond-maturity**
```clarity
(finalize-bond-maturity (bond-identifier uint))
```
Transitions a bond from active to mature status at maturity date. Only callable by bond issuer.

### Investment Functions

**contribute-to-bond**
```clarity
(contribute-to-bond (bond-identifier uint) (contribution-amount uint))
```
Allows investors to contribute STX to an active bond. Platform fee is automatically deducted from the contribution.

**withdraw-coupon-payment**
```clarity
(withdraw-coupon-payment (bond-identifier uint))
```
Allows investors to withdraw quarterly coupon payments. Can only be called once per 90-day period.

**withdraw-principal-at-maturity**
```clarity
(withdraw-principal-at-maturity (bond-identifier uint))
```
Allows investors to withdraw their principal investment after bond maturity.

### Impact Reporting Functions

**record-environmental-impact**
```clarity
(record-environmental-impact 
  (bond-identifier uint) 
  (reporting-period uint)
  (carbon-offset-tons uint)
  (energy-conserved-kwh uint)
  (water-conserved-liters uint))
```
Records environmental impact metrics for a specific reporting period. Only callable by bond issuer.

**certify-impact-report**
```clarity
(certify-impact-report (bond-identifier uint) (reporting-period uint))
```
Verifies and certifies an environmental impact report. Only callable by authorized auditors.

### Read-Only Functions

**get-bond-information**
```clarity
(get-bond-information (bond-identifier uint))
```
Returns complete bond information for a given bond identifier.

**get-investor-stake**
```clarity
(get-investor-stake (bond-identifier uint) (investor-address principal))
```
Returns investor's position details for a specific bond.

**get-environmental-report**
```clarity
(get-environmental-report (bond-identifier uint) (reporting-period uint))
```
Returns environmental impact report for a given reporting period.

**calculate-investor-coupon**
```clarity
(calculate-investor-coupon (bond-identifier uint) (investor-address principal))
```
Calculates the quarterly coupon payment amount for an investor.

**get-platform-metrics**
```clarity
(get-platform-metrics)
```
Returns aggregated platform statistics including total bonds issued and capital raised.

**check-issuer-authorization**
```clarity
(check-issuer-authorization (user-address principal))
```
Checks if a principal is authorized to issue bonds.

**check-auditor-authorization**
```clarity
(check-auditor-authorization (user-address principal))
```
Checks if a principal is authorized to audit environmental reports.

## Error Codes

- ERR-UNAUTHORIZED-ACCESS (u100): Caller lacks required permissions
- ERR-BOND-NOT-FOUND (u101): Specified bond does not exist
- ERR-BOND-ALREADY-EXISTS (u102): Bond identifier already in use
- ERR-INSUFFICIENT-FUNDS (u103): Insufficient funds for operation
- ERR-BOND-NOT-ACTIVE (u104): Bond is not in active status
- ERR-BOND-ALREADY-MATURED (u105): Bond has already matured
- ERR-INVESTMENT-TOO-SMALL (u106): Investment below minimum threshold
- ERR-PROJECT-NOT-VERIFIED (u107): Project verification incomplete
- ERR-INVALID-MATURITY-DATE (u108): Maturity date outside valid range
- ERR-BOND-OVERSUBSCRIBED (u109): Investment exceeds fundraising goal
- ERR-IMPACT-ALREADY-REPORTED (u110): Impact data already submitted
- ERR-INVALID-IMPACT-DATA (u111): Impact data validation failed
- ERR-COUPON-ALREADY-PAID (u112): Coupon payment not yet due
- ERR-INVALID-INPUT (u113): Input parameter validation failed
- ERR-INVALID-BOND-ID (u114): Bond identifier is invalid

## Usage Example

### 1. Create a Bond

```clarity
(contract-call? .eco-bond-platform create-ecological-bond
  u"Solar Farm Installation"
  u"100MW solar farm to provide clean energy to 50,000 homes"
  u100000000000  ;; 100,000 STX goal
  u500           ;; 5% annual yield
  u15768000      ;; 6 months duration
  "renewable-energy"
  u50000000      ;; 50M kWh energy target
)
```

### 2. Invest in a Bond

```clarity
(contract-call? .eco-bond-platform contribute-to-bond
  u1             ;; Bond ID
  u10000000000   ;; 10,000 STX investment
)
```

### 3. Withdraw Coupon Payment

```clarity
(contract-call? .eco-bond-platform withdraw-coupon-payment u1)
```

### 4. Record Environmental Impact

```clarity
(contract-call? .eco-bond-platform record-environmental-impact
  u1             ;; Bond ID
  u1             ;; Reporting period
  u1000          ;; 1000 tons carbon offset
  u25000000      ;; 25M kWh energy conserved
  u0             ;; No water impact
)
```

## Security Considerations

- All administrative functions require contract owner privileges
- Bond issuance and auditing require explicit authorization
- Investment amounts are validated against minimum thresholds
- Time-based checks prevent premature withdrawals
- Double-spending protection through position tracking
- Contract address cannot be used as user principal

## Platform Economics

The platform implements a fee mechanism where a configurable percentage (default 0.5%) is deducted from each investment contribution. This fee remains in the contract to support platform operations while the net contribution is tracked for the investor's position and coupon calculations.