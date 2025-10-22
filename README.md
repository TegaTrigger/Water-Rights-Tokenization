# Water Rights Market Smart Contract

A blockchain-based water allocation and management system built on the Stacks blockchain using Clarity smart contracts. This contract creates a transparent, auditable system for managing water quotas through tokenized water credits.

## Overview

The Water Rights Market contract implements a fungible token (WTR) that represents water allocation rights. Each token equals one cubic meter of water. The system allows a governing water authority to issue credits to stakeholders (farms, industrial users, municipalities) and enables users to log their water consumption, which automatically burns their token balance.

## Key Features

- **Fungible Token Standard**: SIP-010 compliant water credit tokens
- **Authority-Based Issuance**: Centralized control over credit distribution
- **Consumption Tracking**: Immutable, on-chain logging of water usage
- **Secondary Market Support**: Transferable credits enable market-based allocation
- **Transparent Auditing**: All usage permanently recorded on blockchain
- **Regulatory Compliance**: Authority can revoke credits when necessary

## Token Details

- **Name**: Water Credits
- **Symbol**: WTR
- **Decimals**: 6 (allows for micro-credit precision)
- **Unit**: 1 token = 1 cubic meter of water

## Contract Functions

### Administrative Functions

#### `set-water-authority`
Sets or updates the governing water authority.

```clarity
(set-water-authority (new-authority principal))
```

**Parameters:**
- `new-authority`: The principal address of the new authority

**Access**: Current water authority only

**Returns**: `(response bool uint)`

---

#### `issue-water-credits`
Mints new water credits to a specified recipient.

```clarity
(issue-water-credits (amount uint) (recipient principal))
```

**Parameters:**
- `amount`: Number of credits to issue (in cubic meters)
- `recipient`: Principal address receiving the credits

**Access**: Water authority only

**Returns**: `(response bool uint)`

**Validations**:
- Amount must be greater than zero
- Only callable by water authority

---

#### `revoke-water-credits`
Burns credits from a user's balance (regulatory clawback).

```clarity
(revoke-water-credits (amount uint) (target-user principal))
```

**Parameters:**
- `amount`: Number of credits to revoke
- `target-user`: Principal address from whom to revoke credits

**Access**: Water authority only

**Returns**: `(response bool uint)`

---

### User Functions

#### `log-water-usage`
Records water consumption and burns the corresponding credits.

```clarity
(log-water-usage (volume-used uint) (usage-notes (string-utf8 256)))
```

**Parameters:**
- `volume-used`: Volume of water consumed (in cubic meters)
- `usage-notes`: Optional memo (e.g., "Q3 Irrigation", "Industrial cooling")

**Returns**: `(response uint uint)` - Returns the log entry ID

**Behavior**:
1. Validates user has sufficient balance
2. Burns the specified amount from user's balance
3. Creates immutable usage log entry
4. Returns unique log ID for reference

**Validations**:
- Volume must be greater than zero
- User must have sufficient balance

---

#### `transfer-credits`
Transfers water credits to another user (enables secondary market).

```clarity
(transfer-credits (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
```

**Parameters:**
- `amount`: Number of credits to transfer
- `sender`: Current owner (must be tx-sender)
- `recipient`: Receiving principal
- `memo`: Optional transfer memo

**Returns**: `(response bool uint)`

**Validations**:
- Sender must be the transaction sender
- Amount must be greater than zero
- Sender and recipient cannot be the same

---

### Read-Only Functions

#### `get-total-supply`
Returns the total supply of water credits in circulation.

```clarity
(get-total-supply)
```

**Returns**: `(response uint uint)`

---

#### `get-balance`
Returns the water credit balance of a specific principal.

```clarity
(get-balance (who principal))
```

**Parameters:**
- `who`: Principal address to query

**Returns**: `(response uint uint)`

---

#### `get-usage-log`
Retrieves details of a specific usage log entry.

```clarity
(get-usage-log (log-id uint))
```

**Parameters:**
- `log-id`: ID of the log entry to retrieve

**Returns**: 
```clarity
(response (optional {
  user: principal,
  volume-cubic-meters: uint,
  notes: (string-utf8 256)
}) uint)
```

---

#### `get-water-authority`
Returns the current water authority principal.

```clarity
(get-water-authority)
```

**Returns**: `(response principal uint)`

---

#### `get-usage-log-count`
Returns the total number of usage log entries.

```clarity
(get-usage-log-count)
```

**Returns**: `(response uint uint)`

---

#### SIP-010 Standard Functions

```clarity
(get-name)          ;; Returns: "Water Credits"
(get-symbol)        ;; Returns: "WTR"
(get-decimals)      ;; Returns: u6
(get-token-uri)     ;; Returns: IPFS metadata URI
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `ERR_UNAUTHORIZED` | Caller not authorized for this operation |
| u101 | `ERR_INSUFFICIENT_BALANCE` | Insufficient token balance |
| u102 | `ERR_ZERO_AMOUNT_NOT_ALLOWED` | Amount must be greater than zero |
| u103 | `ERR_INVALID_RECIPIENT` | Invalid recipient (e.g., self-transfer) |

## Use Cases

### 1. Agricultural Water Management
Farms receive seasonal water allocations and log irrigation usage throughout growing seasons.

### 2. Industrial Allocation
Manufacturing facilities purchase credits on secondary market and track consumption for compliance.

### 3. Municipal Distribution
City water departments manage residential allocations and enable citizen-to-citizen trading.

### 4. Drought Response
During water scarcity, authority can adjust total supply and track usage patterns for policy decisions.

## Deployment

### Prerequisites
- [Clarinet CLI](https://github.com/hirosystems/clarinet) v0.31.1 or higher
- Stacks wallet for deployment

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd water-rights-market
```

2. Verify contract syntax:
```bash
clarinet check
```

3. Run tests:
```bash
clarinet test
```

4. Deploy to testnet/mainnet:
```bash
clarinet deploy --testnet
```

## Testing

Create a test file at `tests/water-rights-market_test.ts`:

```typescript
import { Clarinet, Tx, Chain, Account, types } from 'https://deno.land/x/clarinet@v1.0.0/index.ts';
import { assertEquals } from 'https://deno.land/std@0.90.0/testing/asserts.ts';

Clarinet.test({
    name: "Authority can issue water credits",
    async fn(chain: Chain, accounts: Map<string, Account>) {
        const deployer = accounts.get('deployer')!;
        const user = accounts.get('wallet_1')!;

        let block = chain.mineBlock([
            Tx.contractCall('water-rights-market', 'issue-water-credits', 
                [types.uint(1000), types.principal(user.address)], 
                deployer.address)
        ]);

        block.receipts[0].result.expectOk().expectBool(true);
    }
});
```

## Security Considerations

1. **Authority Control**: The water authority has significant power. Consider implementing multi-sig or DAO governance for production use.

2. **Immutable Logs**: Usage logs cannot be deleted or modified, ensuring audit integrity.

3. **No Emergency Pause**: Contract doesn't include pause functionality. Consider adding for production deployments.

4. **Balance Checks**: All burn operations validate sufficient balance before execution.

5. **Zero Amount Prevention**: All functions reject zero-amount operations to prevent spam.

## Future Enhancements

- [ ] Multi-signature authority control
- [ ] Time-locked credits (seasonal allocations)
- [ ] Automated market maker for credit trading
- [ ] Geographic region tracking
- [ ] Integration with IoT water meters
- [ ] Penalty mechanisms for over-consumption
- [ ] Reward programs for conservation

## License

MIT License - See LICENSE file for details

## Contributing

Contributions are welcome! Please open an issue or submit a pull request.

## Contact

For questions or support, please open an issue on GitHub.

---

**Disclaimer**: This smart contract is provided as-is for educational and demonstration purposes. Thoroughly audit and test before using in production environments involving real water rights management.