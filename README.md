# Carbon Offset Verification and Trading System

A comprehensive blockchain-based platform for carbon offset verification, trading, and retirement built on the Stacks blockchain using Clarity smart contracts.

## System Overview

This system provides a complete solution for managing carbon offset credits from project registration through verification, trading, and retirement. It ensures transparency, accountability, and compliance in the carbon offset marketplace.

## Architecture

The system consists of five interconnected Clarity smart contracts:

### 1. Project Registry Contract (`project-registry.clar`)
- **Purpose**: Manages carbon reduction project registration and metadata
- **Key Features**:
    - Project registration with detailed metadata
    - Project status tracking (pending, active, suspended, completed)
    - Project owner management and permissions
    - Geographic and temporal project data
    - Project type classification (renewable energy, forestry, etc.)

### 2. Credit Generation Contract (`credit-generation.clar`)
- **Purpose**: Handles the creation and issuance of carbon offset credits
- **Key Features**:
    - Credit minting based on verified carbon reductions
    - Batch credit generation with unique identifiers
    - Credit quality scoring and metadata
    - Integration with project registry for validation
    - Temporal credit tracking (vintage years)

### 3. Verification and Auditing Contract (`verification-auditing.clar`)
- **Purpose**: Manages third-party verification and auditing processes
- **Key Features**:
    - Verifier registration and credential management
    - Audit request creation and assignment
    - Verification result recording with evidence links
    - Multi-stage verification workflow
    - Dispute resolution mechanisms

### 4. Trading and Marketplace Contract (`trading-marketplace.clar`)
- **Purpose**: Facilitates secure trading of carbon offset credits
- **Key Features**:
    - Credit listing and marketplace functionality
    - Bid/ask order matching
    - Secure escrow for transactions
    - Price discovery and market data
    - Trading fee management

### 5. Retirement and Compliance Contract (`retirement-compliance.clar`)
- **Purpose**: Handles credit retirement and compliance reporting
- **Key Features**:
    - Permanent credit retirement to prevent double-counting
    - Corporate compliance tracking and reporting
    - Retirement certificate generation
    - Regulatory reporting integration
    - Sustainability goal tracking

## Key Benefits

- **Transparency**: All transactions and verifications recorded on-chain
- **Security**: Immutable records prevent fraud and double-counting
- **Efficiency**: Automated processes reduce administrative overhead
- **Compliance**: Built-in regulatory reporting and audit trails
- **Quality Assurance**: Multi-stage verification ensures credit integrity

## Data Flow

1. **Project Registration**: Organizations register carbon reduction projects
2. **Credit Generation**: Verified reductions generate tradeable credits
3. **Verification**: Third-party auditors verify project claims
4. **Trading**: Credits are bought and sold on the marketplace
5. **Retirement**: Credits are permanently retired for compliance

## Smart Contract Interactions

\`\`\`
Project Registry ←→ Credit Generation ←→ Verification & Auditing
↓                    ↓                       ↓
Trading & Marketplace ←→ Retirement & Compliance
\`\`\`

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js 18+ for testing
- Stacks wallet for deployment

### Installation
\`\`\`bash
npm install
clarinet check
\`\`\`

### Testing
\`\`\`bash
npm test
\`\`\`

### Deployment
\`\`\`bash
clarinet deploy --testnet
\`\`\`

## Contract Addresses

*To be updated after deployment*

## API Documentation

Each contract exposes public functions for:
- Read-only queries (get functions)
- State-changing operations (set functions)
- Administrative functions (admin-only)

Detailed API documentation is available in each contract file.

## Security Considerations

- All contracts implement proper access controls
- Critical functions require multi-signature approval
- Emergency pause mechanisms for security incidents
- Regular security audits recommended

## Contributing

Please read our contributing guidelines and submit pull requests for any improvements.

## License

MIT License - see LICENSE file for details.
