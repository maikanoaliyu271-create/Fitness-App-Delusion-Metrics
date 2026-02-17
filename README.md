# Fitness App Delusion Metrics

A Clarity smart contract system that tracks the gap between fitness aspirations and reality. This project provides blockchain-based metrics to measure workout plan downloads versus actual activity, quantifying the universal experience of fitness app optimism.

## Overview

The Fitness App Delusion Metrics system consists of two interconnected smart contracts designed to track and analyze fitness-related behavioral patterns:

1. **New Year Resolution Decay Rate Contract** - Monitors gym membership activity and calculates the time elapsed until memberships become nothing more than expensive door cards.

2. **Notification Ignore Velocity Contract** - Measures the speed at which users dismiss "Time to move!" and other motivational fitness notifications.

## Project Description

This system gamifies fitness accountability by permanently recording user engagement patterns on the Stacks blockchain. Rather than focusing solely on achievements, it embraces the reality of fitness journey struggles with humor and transparency.

### Key Features

- **Blockchain-based accountability**: Immutable records of fitness commitments and actual behavior
- **Decay rate tracking**: Quantifies how quickly initial enthusiasm fades
- - **Notification response analytics**: Measures user interaction patterns with fitness reminders
- **Privacy-first design**: Users control their own data and metrics
- **No token economics**: Pure utility contracts without financial speculation

## Smart Contracts

### 1. New Year Resolution Decay Rate

**Purpose**: Track gym membership activation dates and measure the decay of actual usage over time.

**Core Functions**:
- Register new gym memberships with start dates
- Record gym check-ins and workout sessions
- Calculate days since last activity
- Determine "dormancy threshold" when membership becomes unused
- Generate decay rate metrics and statistics

**Use Cases**:
- Personal accountability tracking
- Gym membership ROI analysis
- Behavioral pattern recognition
- Social accountability challenges

### 2. Notification Ignore Velocity

**Purpose**: Measure how quickly users dismiss fitness app notifications and track engagement fatigue.

**Core Functions**:
- Log notification send times
- Record user response times (dismiss or engage)
- Calculate average ignore velocity
- Track notification fatigue trends
- Identify optimal notification timing

**Use Cases**:
- App notification optimization
- User engagement analysis
- Behavioral psychology research
- Personalized reminder scheduling

## Technical Stack

- **Language**: Clarity (Smart Contract Language)
- **Blockchain**: Stacks (Bitcoin-secured)
- **Development Tool**: Clarinet
- **Testing Framework**: Vitest
- **Version Control**: Git

## Project Structure

```
Fitness-App-Delusion-Metrics/
├── contracts/
│   ├── new-year-resolution-decay-rate.clar
│   └── notification-ignore-velocity.clar
├── tests/
│   ├── new-year-resolution-decay-rate.test.ts
│   └── notification-ignore-velocity.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
├── tsconfig.json
├── vitest.config.js
└── README.md
```

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development tool
- Node.js (v16 or higher)
- Git

### Installation

```bash
# Clone the repository
git clone https://github.com/maikanoaliyu271-create/Fitness-App-Delusion-Metrics.git

# Navigate to project directory
cd Fitness-App-Delusion-Metrics

# Install dependencies
npm install
```

### Development

```bash
# Check contract syntax
clarinet check

# Run tests
npm test

# Start local development console
clarinet console

# Deploy to devnet
clarinet integrate
```

## Contract Testing

Each contract includes comprehensive test suites covering:
- Function parameter validation
- Edge case handling
- Access control verification
- State management
- Error conditions

Run tests with:
```bash
npm test
```

## Deployment

### Devnet (Local)
```bash
clarinet integrate
```

### Testnet
Update `settings/Testnet.toml` with your configuration, then:
```bash
clarinet deploy --testnet
```

### Mainnet
Update `settings/Mainnet.toml` with your configuration, then:
```bash
clarinet deploy --mainnet
```

## Usage Examples

### Registering a Gym Membership

```clarity
(contract-call? .new-year-resolution-decay-rate register-membership 
    "2026-01-01-Fitness-First"
    u1735689600)  ;; Unix timestamp for Jan 1, 2026
```

### Recording a Check-in

```clarity
(contract-call? .new-year-resolution-decay-rate record-checkin
    "2026-01-01-Fitness-First"
    u1735776000)  ;; Current timestamp
```

### Logging Notification Response

```clarity
(contract-call? .notification-ignore-velocity log-notification
    u1735776000   ;; Notification sent time
    u1735776003   ;; User response time (3 seconds later)
    true)         ;; Dismissed (not engaged)
```

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

## Roadmap

- [ ] Add visualization dashboard for metrics
- [ ] Implement social comparison features
- [ ] Create mobile app integration
- [ ] Add gamification rewards system
- [ ] Develop AI-powered behavior predictions
- [ ] Build community challenges feature

## License

This project is open source and available under the MIT License.

## Acknowledgments

- Stacks Foundation for blockchain infrastructure
- Hiro Systems for Clarinet development tools
- The fitness app community for inspiration
- Everyone who's ever bought a gym membership in January

## Contact

Project Maintainer: [@maikanoaliyu271-create](https://github.com/maikanoaliyu271-create)

Project Link: [https://github.com/maikanoaliyu271-create/Fitness-App-Delusion-Metrics](https://github.com/maikanoaliyu271-create/Fitness-App-Delusion-Metrics)

---

*"The first step is admitting you have a problem... and we've got the blockchain data to prove it."* 🏋️‍♂️📉
