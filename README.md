# 🏗️ Public Infrastructure Bidding Portal

A decentralized tender system for public works with transparent bids and contracts built on the Stacks blockchain.

## 🌟 Features

- 📋 **Project Creation**: Government entities can create infrastructure projects with budgets and deadlines
- 💰 **Secure Bidding**: Contractors submit bids with required deposits to ensure serious participation  
- 🔒 **Deposit System**: Bidders must deposit 10% of their bid amount as collateral
- 🏆 **Transparent Selection**: Public selection of winning bids with full transparency
- 💸 **Fund Management**: Secure deposit and withdrawal system for all participants

## 🚀 Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing

### Installation

```bash
git clone <repository-url>
cd public-infrastructure-bidding-portal
clarinet check
```

## 📖 Usage Guide

### For Government/Contract Owners

#### 1️⃣ Create a New Project
```clarity
(contract-call? .Public-Infrastructure-Bidding-Portal create-project 
  "Highway Bridge Construction" 
  "Construction of 500m bridge over river with modern safety standards"
  u1000000
  u1000)
```

#### 2️⃣ Select Winning Bid
```clarity
(contract-call? .Public-Infrastructure-Bidding-Portal select-winning-bid u1 u1)
```

#### 3️⃣ Close Project
```clarity
(contract-call? .Public-Infrastructure-Bidding-Portal close-project u1)
```

### For Contractors/Bidders

#### 1️⃣ Deposit Funds (Required before bidding)
```clarity
(contract-call? .Public-Infrastructure-Bidding-Portal deposit-funds u100000)
```

#### 2️⃣ Submit a Bid
```clarity
(contract-call? .Public-Infrastructure-Bidding-Portal submit-bid 
  u1 
  u800000 
  "We propose using eco-friendly materials with 18-month completion timeline")
```

#### 3️⃣ Withdraw Unused Deposits
```clarity
(contract-call? .Public-Infrastructure-Bidding-Portal withdraw-funds u50000)
```

## 🔍 Read-Only Functions

### Check Project Details
```clarity
(contract-call? .Public-Infrastructure-Bidding-Portal get-project u1)
```

### View Bid Information  
```clarity
(contract-call? .Public-Infrastructure-Bidding-Portal get-bid u1)
```

### Check Your Deposit Balance
```clarity
(contract-call? .Public-Infrastructure-Bidding-Portal get-user-deposit 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Get User's Bid for Project
```clarity
(contract-call? .Public-Infrastructure-Bidding-Portal get-user-bid u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## 🏗️ Contract Architecture

### Data Structures
- **Projects**: Store project details, budgets, deadlines, and status
- **Bids**: Track all submitted bids with proposals and amounts
- **User Deposits**: Manage bidder deposit balances
- **Project Bids**: Map bidders to their bids per project

### Key Features
- ✅ Only contract owner can create projects and select winners
- ✅ Bidders must deposit 10% of bid amount as collateral  
- ✅ One bid per bidder per project
- ✅ Automatic deadline enforcement
- ✅ Transparent bid tracking and selection

## 🧪 Testing

```bash
clarinet test
```

## 🔐 Security Features

- Owner-only project management
- Deposit requirements prevent spam bidding
- Deadline enforcement
- Secure fund management with STX transfers
- Input validation and error handling

## 📊 Project Status Types

- `open` - Accepting bids
- `awarded` - Winner selected
- `closed` - No longer active

## 🤝 Contributing

1. Fork the repository
2. Create your feature branch
3. Commit your changes  
4. Push to the branch
5. Create a Pull Request

## 📄 License

This project is licensed under the MIT License.

---

Built with ❤️ for transparent public infrastructure development on Stacks blockchain.
```

**Git Commit Message:**
```
feat: implement MVP for decentralized public infrastructure bidding portal with transparent tender system
```

**GitHub Pull Request Title:**
```
🏗️ Add Public Infrastructure Bidding Portal MVP - Decentralized Tender System
```

**GitHub Pull Request Description:**
```
## 🚀 What's Added

This PR introduces a complete MVP for a decentralized public infrastructure bidding portal built on Stacks blockchain.

### ✨ Key Features
- **Project Management**: Government entities can create infrastructure projects with budgets and deadlines
- **Secure Bidding System**: Contractors submit bids with required 10% deposits as collateral
- **Transparent Selection**: Public and verifiable winning bid selection process
- **Fund Management**: Secure STX deposit/withdrawal system for all participants
- **Access Control**: Owner-only project creation and bid selection

### 🔧 Technical Implementation
- Complete Clarity smart contract (200+ lines)
- Comprehensive data structures for projects, bids, and deposits
- Input validation and error handling
- Read-only functions for transparency
- Secure STX transfer mechanisms

### 📚 Documentation
- Detailed README with usage examples
- Clear setup and testing instructions
- Complete API documentation for all functions

### 🧪 Ready for Testing
- Syntactically valid Clarity code
- Ready for Clarinet testing environment
- Production-ready MVP implementation

This creates a foundation for transparent, decentralized public infrastructure procurement.
