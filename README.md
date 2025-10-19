# SupplyChainFinance

A multi-signature wallet smart contract for supply chain funding that requires both supplier and buyer approval for fund transfers on the Stacks blockchain.

## Overview

SupplyChainFinance is a Clarity smart contract designed to facilitate secure financial transactions in supply chain ecosystems. It implements a multi-signature approval system where both suppliers and buyers must authorize transactions before funds can be disbursed, ensuring transparency and mutual agreement in business-to-business payments.

## Features

- **Multi-signature Authorization**: Requires approval from both supplier and buyer before executing transactions
- **Role-based Access Control**: Separate permissions for suppliers and buyers
- **Transaction Proposals**: Any authorized party can propose a transaction for approval
- **Signature Tracking**: Records which parties have approved each transaction
- **STX Deposits**: Supports depositing STX tokens into the contract
- **Secure Execution**: Transactions can only be executed after receiving all required signatures
- **Audit Trail**: Tracks transaction creation time, creator, and approval status
- **Dynamic Membership**: Add or remove suppliers and buyers as needed

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Clarity Version**: 2
- **Epoch**: 2.5

### Contract Architecture

The contract uses the following data structures:

- **suppliers**: Map of authorized supplier principals
- **buyers**: Map of authorized buyer principals
- **transactions**: Map storing transaction details (recipient, amount, description, signatures, execution status)
- **transaction-signatures**: Map tracking individual signatures for each transaction
- **transaction-nonce**: Counter for generating unique transaction IDs

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Stacks CLI](https://docs.stacks.co/docs/write-smart-contracts/cli-wallet-quickstart) - For deployment and interaction
- Node.js (optional, for testing with TypeScript)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd SupplyChainFinance
```

2. Navigate to the contract directory:
```bash
cd SupplyChainFinance_contract
```

3. Install dependencies (if using TypeScript):
```bash
npm install
```

4. Verify the contract compiles:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Initialize the Contract

```clarity
;; Initialize with a supplier and buyer
(contract-call? .SupplyChainFinance initialize 'SP2ABC...SUPPLIER 'SP2XYZ...BUYER)
```

### Deposit Funds

```clarity
;; Deposit 1000 microSTX into the contract
(contract-call? .SupplyChainFinance deposit u1000000)
```

### Propose a Transaction

```clarity
;; Propose a payment of 500 microSTX
(contract-call? .SupplyChainFinance propose-transaction
    'SP2RECIPIENT...
    u500000
    "Payment for Q4 2024 inventory")
```

### Sign a Transaction

```clarity
;; Supplier or buyer signs transaction with ID 0
(contract-call? .SupplyChainFinance sign-transaction u0)
```

### Execute a Transaction

```clarity
;; Execute transaction after both parties have signed
(contract-call? .SupplyChainFinance execute-transaction u0)
```

### Query Functions

```clarity
;; Check if an address is a supplier
(contract-call? .SupplyChainFinance is-supplier 'SP2ABC...ADDRESS)

;; Check if an address is a buyer
(contract-call? .SupplyChainFinance is-buyer 'SP2XYZ...ADDRESS)

;; Get transaction details
(contract-call? .SupplyChainFinance get-transaction u0)

;; Check contract balance
(contract-call? .SupplyChainFinance get-balance)

;; Check if someone signed a transaction
(contract-call? .SupplyChainFinance has-signed u0 'SP2ABC...SIGNER)

;; Get current transaction nonce
(contract-call? .SupplyChainFinance get-transaction-nonce)
```

## Contract Functions Documentation

### Public Functions

#### `initialize`
```clarity
(initialize (supplier principal) (buyer principal))
```
Initializes the contract with the first supplier and buyer. Can only be called once.

**Parameters:**
- `supplier`: Principal address of the initial supplier
- `buyer`: Principal address of the initial buyer

**Returns:** `(ok true)` on success

**Errors:**
- `ERR-NOT-AUTHORIZED (u100)`: If contract is already initialized

---

#### `add-supplier`
```clarity
(add-supplier (new-supplier principal))
```
Adds a new supplier to the authorized list.

**Parameters:**
- `new-supplier`: Principal address to add as supplier

**Authorization:** Must be called by an existing supplier or buyer

**Returns:** `(ok true)` on success

**Errors:**
- `ERR-NOT-AUTHORIZED (u100)`: If caller is not an authorized supplier or buyer

---

#### `add-buyer`
```clarity
(add-buyer (new-buyer principal))
```
Adds a new buyer to the authorized list.

**Parameters:**
- `new-buyer`: Principal address to add as buyer

**Authorization:** Must be called by an existing supplier or buyer

**Returns:** `(ok true)` on success

**Errors:**
- `ERR-NOT-AUTHORIZED (u100)`: If caller is not an authorized supplier or buyer

---

#### `remove-supplier`
```clarity
(remove-supplier (supplier principal))
```
Removes a supplier from the authorized list.

**Parameters:**
- `supplier`: Principal address to remove

**Authorization:** Must be called by an existing supplier or buyer

**Returns:** `(ok true)` on success

**Errors:**
- `ERR-NOT-AUTHORIZED (u100)`: If caller is not an authorized supplier or buyer

---

#### `remove-buyer`
```clarity
(remove-buyer (buyer principal))
```
Removes a buyer from the authorized list.

**Parameters:**
- `buyer`: Principal address to remove

**Authorization:** Must be called by an existing supplier or buyer

**Returns:** `(ok true)` on success

**Errors:**
- `ERR-NOT-AUTHORIZED (u100)`: If caller is not an authorized supplier or buyer

---

#### `deposit`
```clarity
(deposit (amount uint))
```
Deposits STX tokens into the contract.

**Parameters:**
- `amount`: Amount of microSTX to deposit

**Returns:** `(ok true)` on success

**Errors:**
- `ERR-INVALID-AMOUNT (u106)`: If amount is zero

---

#### `propose-transaction`
```clarity
(propose-transaction (recipient principal) (amount uint) (description (string-ascii 256)))
```
Creates a new transaction proposal. The proposer's signature is automatically added.

**Parameters:**
- `recipient`: Principal address to receive the funds
- `amount`: Amount of microSTX to transfer
- `description`: ASCII string description (max 256 characters)

**Authorization:** Must be called by an authorized supplier or buyer

**Returns:** `(ok tx-id)` - The transaction ID

**Errors:**
- `ERR-NOT-AUTHORIZED (u100)`: If caller is not authorized
- `ERR-INVALID-AMOUNT (u106)`: If amount is zero
- `ERR-INVALID-RECIPIENT (u107)`: If recipient is the contract itself

---

#### `sign-transaction`
```clarity
(sign-transaction (tx-id uint))
```
Signs an existing transaction proposal.

**Parameters:**
- `tx-id`: The transaction ID to sign

**Authorization:** Must be called by an authorized supplier or buyer

**Returns:** `(ok true)` on success

**Errors:**
- `ERR-NOT-AUTHORIZED (u100)`: If caller is not authorized
- `ERR-INVALID-TRANSACTION (u102)`: If transaction does not exist
- `ERR-ALREADY-EXECUTED (u104)`: If transaction was already executed
- `ERR-ALREADY-SIGNED (u101)`: If caller already signed this transaction

---

#### `execute-transaction`
```clarity
(execute-transaction (tx-id uint))
```
Executes a transaction after it has been signed by both a supplier and a buyer.

**Parameters:**
- `tx-id`: The transaction ID to execute

**Returns:** `(ok true)` on success

**Errors:**
- `ERR-INVALID-TRANSACTION (u102)`: If transaction does not exist
- `ERR-ALREADY-EXECUTED (u104)`: If transaction was already executed
- `ERR-NOT-ENOUGH-SIGNATURES (u105)`: If missing supplier or buyer signature
- `ERR-INSUFFICIENT-FUNDS (u103)`: If contract has insufficient balance

---

### Read-only Functions

#### `is-supplier`
```clarity
(is-supplier (address principal))
```
Checks if an address is an authorized supplier.

**Returns:** `true` or `false`

---

#### `is-buyer`
```clarity
(is-buyer (address principal))
```
Checks if an address is an authorized buyer.

**Returns:** `true` or `false`

---

#### `get-transaction`
```clarity
(get-transaction (tx-id uint))
```
Retrieves transaction details.

**Returns:** Optional tuple containing transaction data or `none` if not found

---

#### `get-transaction-nonce`
```clarity
(get-transaction-nonce)
```
Gets the current transaction nonce (next transaction ID).

**Returns:** `(ok uint)` - The current nonce value

---

#### `has-signed`
```clarity
(has-signed (tx-id uint) (signer principal))
```
Checks if a specific address has signed a transaction.

**Returns:** `true` or `false`

---

#### `get-balance`
```clarity
(get-balance)
```
Gets the contract's STX balance.

**Returns:** `(ok uint)` - Balance in microSTX

---

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller is not authorized to perform this action |
| u101 | ERR-ALREADY-SIGNED | Signer has already signed this transaction |
| u102 | ERR-INVALID-TRANSACTION | Transaction does not exist |
| u103 | ERR-INSUFFICIENT-FUNDS | Contract has insufficient funds |
| u104 | ERR-ALREADY-EXECUTED | Transaction has already been executed |
| u105 | ERR-NOT-ENOUGH-SIGNATURES | Transaction lacks required signatures |
| u106 | ERR-INVALID-AMOUNT | Amount is invalid (zero or negative) |
| u107 | ERR-INVALID-RECIPIENT | Recipient address is invalid |

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Note the deployed contract address

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml`

2. Ensure thorough testing on testnet

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

### Post-Deployment Steps

1. Initialize the contract with initial supplier and buyer:
```bash
stx call <contract-address> initialize <supplier-principal> <buyer-principal>
```

2. Deposit initial funds if needed:
```bash
stx call <contract-address> deposit <amount>
```

3. Verify deployment:
```bash
stx call <contract-address> get-balance
```

## Security Notes

### Best Practices

1. **Initialization**: The contract can only be initialized once. Ensure correct supplier and buyer addresses are used during initialization.

2. **Access Control**: Only authorized suppliers and buyers can propose, sign, and execute transactions. Regularly audit the authorized parties list.

3. **Signature Verification**: Transactions require signatures from both a supplier and a buyer before execution. This prevents unilateral fund transfers.

4. **Amount Validation**: The contract validates that transaction amounts are greater than zero and that the recipient is not the contract itself.

5. **Execution Protection**: Transactions can only be executed once and cannot be executed until properly signed.

6. **Balance Checks**: Ensure the contract has sufficient balance before proposing large transactions.

### Security Considerations

- **Authorization Management**: Be cautious when adding or removing suppliers and buyers. Any authorized party can manage the authorized lists.

- **No Transaction Cancellation**: Once a transaction is proposed, it cannot be cancelled, only not executed if signatures are not obtained.

- **No Timelock**: Transactions do not have expiration times. Consider implementing timelocks for enhanced security in production environments.

- **Single Signature per Role**: The contract requires at least one supplier signature and one buyer signature, but the same person could theoretically be both if misconfigured during setup.

- **Reentrancy**: The contract uses Clarity's built-in protections against reentrancy attacks.

### Audit Recommendations

Before production use, consider:
- Professional smart contract audit
- Comprehensive test coverage
- Stress testing with various scenarios
- Review of all edge cases
- Documentation of operational procedures

## Transaction Workflow

```
1. Initialization
   └─> initialize(supplier, buyer)

2. Fund the Contract
   └─> deposit(amount)

3. Propose Transaction
   └─> propose-transaction(recipient, amount, description)
       └─> Returns: tx-id
       └─> Creator's signature automatically added

4. Sign Transaction
   └─> sign-transaction(tx-id)
       └─> Must be signed by both supplier and buyer
       └─> Different parties than the proposer (or proposer from opposite role)

5. Execute Transaction
   └─> execute-transaction(tx-id)
       └─> Verifies all signatures
       └─> Transfers funds to recipient
       └─> Marks transaction as executed
```

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with a clear description

## License

This project is provided as-is for educational and commercial use. Please review and comply with applicable licenses.

## Support

For questions, issues, or feature requests, please open an issue in the repository.

## Version History

- **1.0.0**: Initial release with multi-signature functionality for supply chain finance
