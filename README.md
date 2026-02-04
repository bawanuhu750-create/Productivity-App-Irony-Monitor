# Productivity-App-Irony-Monitor

A blockchain-based system that ironically tracks the time spent configuring productivity tools versus actual productive work. Built with Clarity smart contracts on the Stacks blockchain.

## Overview

The Productivity-App-Irony-Monitor is a tongue-in-cheek yet functional smart contract system that measures and records the eternal struggle of spending more time setting up productivity tools than actually being productive. This project leverages blockchain technology to create an immutable record of productivity theater.

## Description

This system measures time spent configuring productivity tools versus actual work done. It provides two core tracking mechanisms:

1. **Notion Template Rabbit Hole Depth** - Tracks hours spent customizing dashboards that will inevitably be abandoned by Friday
2. **Todo App Migration Frequency** - Counts switches between Todoist, TickTick, and plain paper solutions

## Architecture

The system consists of two independent Clarity smart contracts:

### 1. notion-template-rabbit-hole-depth
This contract tracks user activity in customizing notion templates and dashboards. It records:
- Time spent customizing templates
- Number of templates created
- Dashboard configurations attempted
- Abandonment predictions based on historical patterns

### 2. todo-app-migration-frequency
This contract monitors task management tool switching behavior. It tracks:
- Migrations between different todo applications
- Frequency of switches
- Time invested in each migration
- Tool preferences over time

## Features

- **Immutable Tracking**: All productivity procrastination is permanently recorded on the blockchain
- **User Statistics**: Aggregate metrics for individual users
- **Historical Analysis**: View patterns of productivity tool obsession over time
- **Leaderboards**: Compare your tool-switching addiction with others
- **Privacy**: Users control their own data and tracking permissions

## Technical Stack

- **Language**: Clarity (Smart Contract Language)
- **Blockchain**: Stacks
- **Development Tool**: Clarinet
- **Testing**: Clarinet test framework

## Smart Contract Features

### Data Structures
- User activity logs with timestamps
- Cumulative time tracking
- Migration event records
- Statistical aggregations

### Core Functions
- Activity logging and time recording
- User statistics retrieval
- Historical data queries
- Administrative controls

### Security
- Principal-based access control
- Input validation
- Safe arithmetic operations
- Error handling

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity smart contracts
- Stacks wallet for deployment

### Installation

```bash
# Clone the repository
git clone https://github.com/bawanuhu750-create/Productivity-App-Irony-Monitor.git

# Navigate to project directory
cd Productivity-App-Irony-Monitor

# Check contracts syntax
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

# Run all tests
clarinet test
```

## Usage Examples

### Logging Notion Template Time
```clarity
(contract-call? .notion-template-rabbit-hole-depth log-customization-time u120)
```

### Recording Todo App Migration
```clarity
(contract-call? .todo-app-migration-frequency record-migration "Todoist" "TickTick")
```

### Querying User Statistics
```clarity
(contract-call? .notion-template-rabbit-hole-depth get-user-stats tx-sender)
```

## Project Structure

```
Productivity-App-Irony-Monitor/
├── contracts/
│   ├── notion-template-rabbit-hole-depth.clar
│   └── todo-app-migration-frequency.clar
├── tests/
│   ├── notion-template-rabbit-hole-depth_test.ts
│   └── todo-app-migration-frequency_test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Testing

The project includes comprehensive test suites for both contracts:

```bash
# Run all tests
clarinet test

# Run specific test file
clarinet test tests/notion-template-rabbit-hole-depth_test.ts
```

## Deployment

### Testnet Deployment
```bash
clarinet deploy --testnet
```

### Mainnet Deployment
```bash
clarinet deploy --mainnet
```

## Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## Roadmap

- [ ] Integration with actual productivity tools
- [ ] Dashboard for visualization
- [ ] Mobile app for on-the-go tracking
- [ ] NFT badges for productivity ironies achieved
- [ ] Social features and community challenges

## License

This project is open source and available under the MIT License.

## Acknowledgments

- Built with Clarinet by Hiro
- Inspired by the universal struggle of productivity tool addiction
- Special thanks to the Stacks community

## Contact

- GitHub: [@bawanuhu750-create](https://github.com/bawanuhu750-create)
- Project Link: [https://github.com/bawanuhu750-create/Productivity-App-Irony-Monitor](https://github.com/bawanuhu750-create/Productivity-App-Irony-Monitor)

---

*Remember: The best productivity system is the one you'll actually use... until you find a better one next week.* 🎯
