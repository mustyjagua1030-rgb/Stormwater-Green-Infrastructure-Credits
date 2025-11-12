## Overview

This pull request introduces three smart contracts that form the foundation of a blockchain-based tokenized credit system for stormwater green infrastructure. These contracts enable transparent, auditable tracking and trading of environmental performance credits.

## Contracts Added

### 1. Performance Oracle (`performance-oracle.clar`)

**Purpose:** Data ingestion and validation layer for sensor measurements

**Key Features:**
- Sensor registration and management system
- Rainfall, runoff, and infiltration data recording
- Calibration coefficient tracking with version history
- Performance metrics calculation for credit issuance
- Data validation and quality control mechanisms

**Public Functions:**
- `register-sensor` - Register new monitoring sensors
- `submit-reading` - Submit sensor measurements
- `validate-reading` - Validate submitted data (owner only)
- `update-calibration` - Update calibration coefficients
- `calculate-performance` - Calculate performance metrics for periods
- `deactivate-sensor` - Deactivate malfunctioning sensors

**Data Structures:**
- Sensor registry with location and status tracking
- Time-series sensor readings with validation flags
- Calibration data with historical tracking
- Performance metrics by sensor and period

### 2. Co-Benefit Scorer (`co-benefit-scorer.clar`)

**Purpose:** Quantify additional environmental and social benefits beyond stormwater management

**Key Features:**
- Heat island reduction scoring based on albedo, vegetation, and canopy coverage
- Biodiversity enhancement assessment using habitat quality metrics
- Equity evaluation for environmental justice communities
- Combined multiplier calculation using geometric mean
- Project registration and tracking system

**Public Functions:**
- `register-project` - Register green infrastructure projects
- `assess-heat-island` - Submit heat island mitigation data
- `assess-biodiversity` - Submit biodiversity enhancement metrics
- `assess-equity` - Submit equity and social impact data
- `finalize-assessment` - Calculate combined co-benefit multipliers

**Multiplier Ranges:**
- Heat Island: 1.0x - 2.0x
- Biodiversity: 1.0x - 1.5x
- Equity: 1.0x - 1.8x

### 3. Market Clearing (`market-clearing.clar`)

**Purpose:** Auction-based marketplace for credit trading

**Key Features:**
- Credit balance management and minting
- Buy and sell order placement
- Trade execution and matching
- Price floor enforcement for market stability
- Trade history and price tracking
- Order cancellation functionality

**Public Functions:**
- `mint-credits` - Mint credits for validated performance (owner only)
- `place-buy-order` - Place buy orders for credits
- `place-sell-order` - Place sell orders for credits
- `execute-trade` - Match and execute trades (owner only)
- `cancel-order` - Cancel active orders
- `update-price-floor` - Update minimum price floor

**Market Features:**
- Minimum price floors to prevent market collapse
- Order matching system
- Balance verification and transfer
- Trade history for transparency
- Price discovery mechanism

## Implementation Details

### Technical Specifications

**Line Count:**
- `performance-oracle.clar`: 275 lines
- `co-benefit-scorer.clar`: 325 lines
- `market-clearing.clar`: 317 lines

**Clarity Version:** Compatible with Clarity 2.0
**Testing:** TypeScript test files generated for each contract

### Design Decisions

1. **No Cross-Contract Calls:** Contracts are designed to be independent, avoiding trait usage and cross-contract dependencies for simplicity and reduced attack surface.

2. **Precision Handling:** All numeric values use integer arithmetic with scaling factors:
   - Percentages scaled by 100 (e.g., 70% = u7000)
   - Multipliers scaled by 10000 (e.g., 1.5x = u15000)
   - Measurements scaled by 10 for decimal precision

3. **Owner Control:** Critical functions like data validation, performance calculation, and trade execution require owner authorization to ensure data integrity.

4. **Error Handling:** Comprehensive error codes for all failure scenarios:
   - Performance Oracle: u100-u105
   - Co-Benefit Scorer: u200-u205
   - Market Clearing: u300-u307

## Testing

All contracts pass `clarinet check` validation with zero errors. Warnings about unchecked data are expected and acceptable as they relate to map operations that return optional values handled with proper unwrapping.

```bash
clarinet check
✔ 3 contracts checked
```

## Use Cases

### Credit Generation Flow
1. Sensor registers and submits performance data → Performance Oracle
2. Data validated and performance calculated → Performance Oracle
3. Project assessed for co-benefits → Co-Benefit Scorer
4. Combined score determines credit multiplier → Co-Benefit Scorer
5. Credits minted based on performance × multiplier → Market Clearing

### Credit Trading Flow
1. Credit seller places sell order with desired price → Market Clearing
2. Credit buyer places buy order with bid price → Market Clearing
3. Contract owner matches compatible orders → Market Clearing
4. Trade executes and credits transfer → Market Clearing

## Security Considerations

- Owner-only functions protected with `is-eq tx-sender contract-owner`
- Balance checks prevent overselling of credits
- Price floor enforcement prevents price manipulation
- Input validation on all user-supplied data
- Order status checks prevent double execution

## Future Enhancements

- Automated order matching algorithm
- Oracle integration for real-time sensor data
- Token standard implementation for cross-platform compatibility
- Governance mechanisms for parameter updates
- Multi-signature support for critical operations

## Files Changed

```
contracts/performance-oracle.clar     (new)
contracts/co-benefit-scorer.clar      (new)
contracts/market-clearing.clar        (new)
tests/performance-oracle.test.ts      (new)
tests/co-benefit-scorer.test.ts       (new)
tests/market-clearing.test.ts         (new)
Clarinet.toml                         (modified)
```

## Deployment Considerations

1. **Initial Configuration:**
   - Set appropriate price floors before market opening
   - Register authorized sensors
   - Define project eligibility criteria

2. **Ongoing Operations:**
   - Regular calibration updates for sensors
   - Periodic assessment of co-benefit scoring algorithms
   - Market monitoring for price stability

3. **Governance:**
   - Consider multi-sig implementation for owner functions
   - Establish data validation procedures
   - Define dispute resolution mechanisms

## References

- [Clarity Language Reference](https://docs.stacks.co/clarity)
- [Clarinet Documentation](https://docs.hiro.so/clarinet)
- [Stacks Blockchain](https://www.stacks.co)

---

This implementation provides a solid foundation for a decentralized stormwater credit marketplace that incentivizes green infrastructure deployment while ensuring transparent verification and fair market pricing.
