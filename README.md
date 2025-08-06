# Decentralized Public Agricultural Extension and Farming Support System

A comprehensive blockchain-based platform for supporting farmers and agricultural communities through smart contracts that manage crop planning, equipment sharing, disease tracking, education programs, and financial assistance.

## System Overview

This system consists of five interconnected smart contracts that provide essential agricultural services:

### 1. Crop Yield Prediction and Planning Contract (`crop-yield-predictor.clar`)
- Analyzes soil conditions, weather patterns, and market demand
- Helps farmers optimize planting decisions
- Stores historical yield data for predictive modeling
- Provides crop recommendations based on environmental factors

### 2. Agricultural Equipment Sharing Contract (`equipment-sharing.clar`)
- Coordinates sharing of expensive farming equipment
- Manages rental schedules for tractors, harvesters, and other machinery
- Handles deposits and rental payments
- Tracks equipment availability and maintenance schedules

### 3. Pest and Disease Outbreak Tracking Contract (`pest-disease-tracker.clar`)
- Monitors crop diseases and pest infestations
- Enables farmers to report outbreaks in their area
- Provides early warning systems for neighboring farms
- Tracks treatment effectiveness and prevention measures

### 4. Farmer Education Program Coordination Contract (`education-coordinator.clar`)
- Manages workshops on sustainable farming practices
- Coordinates training sessions on new agricultural technologies
- Tracks farmer participation and certification
- Handles instructor payments and resource allocation

### 5. Agricultural Loan and Subsidy Distribution Contract (`loan-subsidy-distributor.clar`)
- Processes government assistance programs
- Manages loan applications and approvals
- Distributes subsidies to eligible farmers
- Tracks repayment schedules and compliance

## Key Features

- **Decentralized Governance**: Community-driven decision making
- **Transparent Operations**: All transactions and data publicly verifiable
- **Automated Processes**: Smart contract automation reduces bureaucracy
- **Data Integrity**: Immutable records of agricultural activities
- **Fair Distribution**: Algorithmic allocation of resources and assistance

## Contract Architecture

Each contract operates independently while maintaining data consistency through standardized interfaces. The system uses:

- **Principal-based Authentication**: Secure farmer and administrator identification
- **Map-based Data Storage**: Efficient storage of agricultural data
- **Event Logging**: Comprehensive activity tracking
- **Error Handling**: Robust validation and error management

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm for testing
- Basic understanding of Clarity smart contracts

### Installation

1. Clone the repository
2. Install dependencies: `npm install`
3. Run tests: `npm test`
4. Deploy contracts: `clarinet deploy`

### Usage

Each contract provides specific functions for different agricultural activities:

- Register as a farmer or service provider
- Submit data (soil conditions, equipment availability, etc.)
- Request services (equipment rental, education programs)
- Apply for loans and subsidies
- Report pest/disease outbreaks

## Testing

The system includes comprehensive tests using Vitest:
- Unit tests for each contract function
- Integration tests for cross-contract workflows
- Edge case testing for error conditions
- Performance testing for large datasets

## Security Considerations

- Input validation on all user-submitted data
- Access control for administrative functions
- Rate limiting on resource-intensive operations
- Audit trails for all financial transactions

## Contributing

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For technical support or questions about the agricultural extension system, please open an issue in the repository or contact the development team.
