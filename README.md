# Stormwater Green Infrastructure Credits

A blockchain-based tokenized credit system for stormwater management, enabling transparent trading of environmental performance credits for runoff retention, peak flow reduction, and water quality improvements.

## Overview

This project implements a decentralized marketplace for stormwater green infrastructure credits on the Stacks blockchain using Clarity smart contracts. The system creates a transparent, auditable mechanism for valuing and trading the environmental benefits provided by green infrastructure installations such as bioswales, rain gardens, permeable pavements, and green roofs.

## System Architecture

The Stormwater Green Infrastructure Credits system consists of three core smart contracts:

### 1. Performance Oracle Contract
The performance oracle serves as the data ingestion and validation layer for the system. It processes real-world measurements from rainfall-runoff sensors and integrates modeled infiltration data with regular calibrations.

**Key Functions:**
- Ingests sensor data from rainfall and runoff monitoring equipment
- Validates and calibrates modeled infiltration performance
- Calculates actual performance metrics against design specifications
- Provides verified performance data to the credit issuance system

### 2. Co-Benefit Scorer Contract
The co-benefit scorer evaluates and quantifies the additional environmental and social benefits beyond basic stormwater management.

**Key Functions:**
- Calculates heat island reduction multipliers based on surface albedo and vegetation coverage
- Assesses biodiversity enhancement through habitat quality metrics
- Evaluates equity multipliers for projects in underserved communities
- Applies weighted scoring to generate comprehensive credit multipliers

### 3. Market Clearing Contract
The market clearing contract manages the auction-based marketplace where credits are traded between buyers and sellers.

**Key Functions:**
- Facilitates auction-based clearing mechanisms for credit trading
- Enforces minimum price floors to ensure market stability
- Matches buyers and sellers based on bid and ask orders
- Processes credit transfers upon successful trades
- Maintains transparent price discovery

## Use Cases

### Credit Generators
- Property owners with green infrastructure installations
- Developers implementing stormwater best management practices
- Municipalities with distributed green infrastructure networks
- Industrial facilities exceeding stormwater performance requirements

### Credit Buyers
- Properties unable to meet on-site stormwater requirements
- New development projects with space constraints
- Entities seeking to offset stormwater impacts
- Municipalities pursuing watershed-scale stormwater goals

## Benefits

### Environmental
- Incentivizes distributed green infrastructure adoption
- Reduces combined sewer overflows and water pollution
- Enhances urban biodiversity and ecosystem services
- Mitigates urban heat island effects

### Economic
- Creates market-based financing for green infrastructure
- Reduces public infrastructure costs through distributed solutions
- Generates revenue streams for property owners
- Enables flexible compliance pathways

### Social
- Prioritizes investments in underserved communities through equity multipliers
- Creates green jobs in installation and maintenance
- Improves neighborhood aesthetics and property values
- Enhances community resilience to climate change

## Technical Stack

- **Blockchain:** Stacks (Bitcoin-secured smart contracts)
- **Smart Contract Language:** Clarity
- **Development Framework:** Clarinet
- **Testing Framework:** Vitest with Clarinet SDK

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Git

### Installation

```bash
git clone https://github.com/mustyjagua1030-rgb/Stormwater-Green-Infrastructure-Credits.git
cd Stormwater-Green-Infrastructure-Credits
npm install
```

### Running Tests

```bash
clarinet test
```

### Checking Contract Syntax

```bash
clarinet check
```

## Project Structure

```
Stormwater-Green-Infrastructure-Credits/
├── contracts/
│   ├── performance-oracle.clar
│   ├── co-benefit-scorer.clar
│   └── market-clearing.clar
├── tests/
│   ├── performance-oracle.test.ts
│   ├── co-benefit-scorer.test.ts
│   └── market-clearing.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Contract Details

### Performance Oracle
- Validates sensor data inputs
- Maintains calibration coefficients
- Calculates performance credits based on measured outcomes
- Provides data feeds to other contracts

### Co-Benefit Scorer
- Applies multipliers for heat island reduction (1.0x - 2.0x)
- Scores biodiversity enhancement (1.0x - 1.5x)
- Evaluates equity considerations (1.0x - 1.8x)
- Combines scores for total credit multiplier

### Market Clearing
- Supports limit orders and market orders
- Implements Dutch auction mechanisms
- Enforces minimum price floors
- Provides price history and volume data

## Roadmap

### Phase 1: Core Functionality (Current)
- Implement three core smart contracts
- Deploy to testnet
- Basic testing and validation

### Phase 2: Integration
- IoT sensor integration protocols
- API development for data ingestion
- User interface for credit marketplace

### Phase 3: Expansion
- Additional co-benefit metrics
- Cross-chain bridge capabilities
- Mobile application development

### Phase 4: Scale
- Regional deployment partnerships
- Regulatory framework collaboration
- Enterprise adoption initiatives

## Contributing

Contributions are welcome! Please feel free to submit pull requests or open issues for bugs, feature requests, or documentation improvements.

## License

MIT License - See LICENSE file for details

## Contact

For questions or collaboration opportunities, please open an issue on GitHub.

## Acknowledgments

This project was developed to address the growing need for innovative financing mechanisms for green infrastructure and to create transparent, market-based solutions for urban stormwater management challenges.
