# Personal Knowledge Base Archaeologist

> Unearths the note you swore you'd remember

A decentralized smart contract system built with Clarity for managing personal knowledge bases on the Stacks blockchain. This project helps you organize, tag, and link notes across time with minimal judgment about your past organizational decisions.

## Overview

The Personal Knowledge Base Archaeologist consists of two core smart contracts that work together to create a robust, blockchain-based personal knowledge management system:

1. **tag-taxonomy-tangler** - A flexible tagging system that embraces the chaos of multiple tags meaning the same thing
2. **zettelkasten-time-traveler** - A note linking system that connects your past thoughts to your present self

## Features

### Tag Taxonomy Tangler
- Create and manage tags for your notes
- Support for tag aliases and synonyms
- Tag popularity tracking
- User-owned tag namespaces
- Decentralized tag definitions

### Zettelkasten Time Traveler
- Create immutable notes on the blockchain
- Bidirectional linking between notes
- Temporal note connections
- Note metadata tracking
- Link relationship types

## Architecture

The system is designed with simplicity and clarity in mind:

- **No cross-contract dependencies** - Each contract operates independently
- **User-centric design** - All data is tied to user principals
- **Immutable knowledge** - Once created, notes and tags are permanent records
- **Transparent operations** - All actions are recorded on-chain

## Smart Contracts

### tag-taxonomy-tangler.clar
Manages the tag ecosystem with support for:
- Tag creation and registration
- Tag usage counting
- Tag alias management
- User tag collections

### zettelkasten-time-traveler.clar
Handles note creation and linking with:
- Note storage with timestamps
- Bidirectional link creation
- Note discovery by user
- Link traversal capabilities

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity smart contracts
- Stacks wallet for deployment

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd Personal-Knowledge-Base-Archaeologist

# Check contracts
clarinet check

# Run tests
npm test
```

### Usage

Deploy the contracts to Stacks blockchain and interact with them using:
- Stacks CLI
- Web interface (build your own!)
- Direct contract calls

## Development

```bash
# Create a new contract
clarinet contract new <contract-name>

# Run syntax check
clarinet check

# Run tests
npm test

# Start local devnet
clarinet integrate
```

## Use Cases

- **Personal Knowledge Management** - Build your second brain on the blockchain
- **Research Organization** - Connect ideas across time and disciplines
- **Note Taking** - Create permanent, linkable notes
- **Tag Management** - Organize content with flexible tagging
- **Knowledge Archaeology** - Rediscover forgotten notes and connections

## Why Blockchain?

- **Permanence** - Your notes and connections never disappear
- **Ownership** - You truly own your knowledge base
- **Portability** - Access from any Stacks-compatible application
- **Transparency** - All relationships are verifiable
- **Censorship Resistance** - No one can delete your thoughts

## Contributing

Contributions are welcome! This is a learning project and improvements are encouraged.

## License

MIT License - Feel free to use and modify

## Acknowledgments

Inspired by:
- Zettelkasten note-taking methodology
- The eternal struggle of finding that one note you wrote months ago
- The acceptance that we all create redundant tags

---

*"The best time to organize your notes was 6 months ago. The second best time is now."*
