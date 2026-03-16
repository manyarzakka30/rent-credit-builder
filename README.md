
## Overview

This smart contract enables property managers and tenants to collaboratively build transparent, immutable credit histories based on rental payment patterns. Tenants who consistently pay rent on time can establish a strong credit profile that follows them across rentals, providing proof of financial responsibility to future landlords and financial institutions.

## Core Features

### Property Registration
Property managers register rental properties with monthly rent amounts and lease terms, establishing the foundation for credit tracking.

### Tenant Onboarding
Landlords assign tenants to properties, creating dedicated credit profiles that track payment behavior over time.

### Payment Recording
Each rent payment is logged with timestamp, amount, and status (on-time, late, or partial), building a comprehensive payment history.

### Credit Score Calculation
An algorithmic score (0-1000 scale) evaluates payment consistency, timeliness, and history length to generate a numerical credit rating.

### Payment Analytics
Track total payments made, consecutive on-time payments, late payment counts, and overall payment reliability metrics.

### Verifiable History
All payment records remain permanently on-chain, providing tamper-proof verification for future landlords and lenders.

## Use Cases

- **Tenant Empowerment**: Build credit history without traditional credit cards or loans
- **Landlord Verification**: Quickly assess prospective tenants' payment reliability
- **Financial Inclusion**: Help underbanked populations establish creditworthiness
- **Rental References**: Replace paper references with blockchain-verified records
- **Credit Building**: Transform rent payments into valuable credit history data

## Technical Details

The contract implements role-based access with property managers controlling their listings and payment recording, while maintaining public read access for verification purposes. Credit scores automatically update with each payment, reflecting real-time creditworthiness based on payment patterns.

## Getting Started

1. Property managers register properties with rental terms
2. Tenants get assigned to specific properties
3. Payments are recorded as they occur throughout the lease
4. Credit profiles grow automatically with each documented payment
5. Tenants can reference their scores and history for future rentals

## Contract Functions

- Property and tenant management
- Payment recording and tracking
- Credit score generation
- Historical payment queries
- Profile verification and analytics
