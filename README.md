# Emergency Medical Dispatch

## Overview

The Emergency Medical Dispatch platform is a blockchain-based EMS coordination system optimizing ambulance routing, hospital capacity matching, and emergency response times. This smart contract solution provides transparent, efficient management of emergency medical services with real-time coordination and comprehensive incident logging.

## Purpose

This platform addresses critical challenges in emergency medical response by:
- Optimizing ambulance routing to reduce response times
- Matching patients with appropriate hospital capacity
- Tracking ambulance and hospital resource availability
- Coordinating multi-unit responses for major incidents
- Maintaining comprehensive incident logs for quality improvement
- Ensuring accountability through immutable audit trails

## Features

### Ambulance Routing
- Real-time ambulance location and availability tracking
- Automated route optimization based on incident location
- Priority-based dispatch for critical cases
- Multi-unit coordination for mass casualty events
- Response time tracking and analytics

### Hospital Capacity Matching
- Real-time emergency department capacity monitoring
- Specialty service availability tracking
- Automated hospital selection based on patient needs
- Diversion status management
- Transfer coordination between facilities

### Emergency Response
- Incident creation and classification
- Priority level assignment (critical, urgent, routine)
- Resource allocation and dispatch
- Real-time status updates
- Response time monitoring

### Incident Logging
- Comprehensive incident documentation
- Timeline tracking from dispatch to hospital arrival
- Treatment interventions recording
- Outcome tracking
- Quality improvement data collection

## Smart Contract Architecture

### Core Contract: `dispatch-coordinator`

The main contract implements:
- **Incident Management**: Create and track emergency incidents
- **Ambulance Dispatch**: Assign resources based on availability and location
- **Hospital Coordination**: Match patients with appropriate facilities
- **Resource Tracking**: Monitor ambulance and hospital capacity
- **Incident Logging**: Record all emergency response activities

### Data Structures

- **Incidents Map**: Stores emergency incident details and status
- **Ambulances Map**: Tracks ambulance units and availability
- **Hospitals Map**: Monitors hospital capacity and capabilities
- **Dispatches Map**: Records dispatch decisions and assignments
- **Response Times Map**: Tracks performance metrics

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- Node.js and npm (for testing)

### Installation

```bash
# Clone the repository
git clone https://github.com/busolamartins211/Emergency-medical-dispatch.git

# Navigate to project directory
cd Emergency-medical-dispatch

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

### Development

```bash
# Create a new contract
clarinet contract new <contract-name>

# Open Clarinet console for interactive testing
clarinet console

# Check all contracts
clarinet check
```

## Usage Examples

### Create Emergency Incident

```clarity
(contract-call? .dispatch-coordinator create-incident
  {
    location-x: u1000,
    location-y: u2000,
    priority: "critical",
    incident-type: "cardiac-arrest",
    reported-by: tx-sender
  }
)
```

### Dispatch Ambulance

```clarity
(contract-call? .dispatch-coordinator dispatch-ambulance
  {
    incident-id: u1,
    ambulance-id: u5,
    estimated-arrival: u10
  }
)
```

### Update Hospital Capacity

```clarity
(contract-call? .dispatch-coordinator update-hospital-capacity
  {
    hospital-id: u3,
    available-beds: u12,
    trauma-capable: true,
    on-diversion: false
  }
)
```

## Security Considerations

- Only authorized dispatchers can create and assign incidents
- Hospital capacity updates restricted to hospital administrators
- Immutable incident logs for accountability
- Real-time data integrity validation
- Emergency override capabilities for critical situations

## Testing

The project includes comprehensive test coverage:

```bash
# Run all tests
npm test

# Run specific test file
npm test -- tests/dispatch-coordinator.test.ts
```

## Deployment

Contracts can be deployed to Stacks blockchain:

```bash
# Deploy to testnet
clarinet deploy --testnet

# Deploy to mainnet (requires additional configuration)
clarinet deploy --mainnet
```

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

This project is licensed under the MIT License.

## Support

For issues, questions, or contributions, please open an issue on GitHub.

## Compliance

This system is designed to support compliance with:
- Emergency Medical Treatment and Labor Act (EMTALA)
- Health Insurance Portability and Accountability Act (HIPAA)
- State EMS regulations
- Quality improvement standards

## Roadmap

- [ ] Real-time GPS integration for ambulance tracking
- [ ] Predictive analytics for demand forecasting
- [ ] Integration with hospital information systems
- [ ] Mobile app for field personnel
- [ ] Advanced routing algorithms with traffic data

## Acknowledgments

Built with Clarity smart contract language on the Stacks blockchain, supporting efficient and transparent emergency medical services coordination.
