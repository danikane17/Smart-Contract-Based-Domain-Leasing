# 🌐 Smart Contract-Based Domain Leasing

A decentralized domain naming system built on the Stacks blockchain using Clarity smart contracts. Lease domains with automatic expiration and renewal functionality.

## 🚀 Features

- **Domain Registration**: Register unique domains with custom resolvers
- **Lease Management**: Time-based domain ownership with automatic expiration
- **Renewal System**: Extend domain ownership before expiration
- **Transfer Ownership**: Transfer domains to other principals
- **Expired Domain Claims**: Claim expired domains for new ownership
- **Configurable Pricing**: Owner-controlled lease and renewal prices

## 📋 Contract Functions

### Public Functions

#### `register-domain`
Register a new domain with a resolver address.
- **Parameters**: `name` (string-ascii 64), `resolver` (string-ascii 256)
- **Cost**: 1 STX (default lease price)
- **Returns**: `(ok true)` on success

#### `renew-domain`
Extend domain lease duration.
- **Parameters**: `name` (string-ascii 64)
- **Cost**: 0.5 STX (default renewal price)
- **Returns**: `(ok true)` on success

#### `transfer-domain`
Transfer domain ownership to another principal.
- **Parameters**: `name` (string-ascii 64), `new-owner` (principal)
- **Requirements**: Must be domain owner and domain not expired
- **Returns**: `(ok true)` on success

#### `update-resolver`
Update domain resolver address.
- **Parameters**: `name` (string-ascii 64), `resolver` (string-ascii 256)
- **Requirements**: Must be domain owner and domain not expired
- **Returns**: `(ok true)` on success

#### `claim-expired-domain`
Register an expired domain under new ownership.
- **Parameters**: `name` (string-ascii 64), `resolver` (string-ascii 256)
- **Cost**: 1 STX (default lease price)
- **Returns**: `(ok true)` on success

### Read-Only Functions

#### `get-domain`
Get domain information including owner and expiration.
- **Parameters**: `name` (string-ascii 64)
- **Returns**: Domain info or `none`

#### `get-resolver`
Get domain resolver address.
- **Parameters**: `name` (string-ascii 64)
- **Returns**: Resolver info or `none`

#### `is-domain-available`
Check if domain is available for registration.
- **Parameters**: `name` (string-ascii 64)
- **Returns**: `true` if available, `false` if taken

#### `get-domain-owner`
Get current domain owner (returns `none` if expired).
- **Parameters**: `name` (string-ascii 64)
- **Returns**: Owner principal or `none`

## 💰 Pricing

- **Initial Lease**: 1 STX (1,000,000 µSTX)
- **Renewal**: 0.5 STX (500,000 µSTX)
- **Lease Duration**: 52,560 blocks (~1 year)

## 🔧 Usage Examples

### Register a Domain
```clarity
(contract-call? .Smart-Contract-Based-Domain-Leasing register-domain "mydomain" "https://mydomain.com")
```

### Renew a Domain
```clarity
(contract-call? .Smart-Contract-Based-Domain-Leasing renew-domain "mydomain")
```

### Transfer Domain
```clarity
(contract-call? .Smart-Contract-Based-Domain-Leasing transfer-domain "mydomain" 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Check Domain Availability
```clarity
(contract-call? .Smart-Contract-Based-Domain-Leasing is-domain-available "mydomain")
```

## 🛠️ Development

### Prerequisites
- [Clarinet](https://docs.hiro.so/clarinet/getting-started) installed
- Node.js for testing

### Setup
```bash
git clone <repository-url>
cd Smart-Contract-Based-Domain-Leasing
clarinet check
```

### Testing
```bash
clarinet test
```

### Deployment
```bash
clarinet deploy --network testnet
```

## 📊 Contract Constants

| Constant | Value | Description |
|----------|-------|-------------|
| `lease-price` | 1,000,000 µSTX | Initial domain registration cost |
| `renewal-price` | 500,000 µSTX | Domain renewal cost |
| `lease-duration` | 52,560 blocks | Domain lease duration (~1 year) |

## 🔐 Security Features

- Owner-only price configuration
- Automatic domain expiration
- Transfer authorization checks
- Payment verification for all operations

## 📜 License

This project is open source and available under the [MIT License](LICENSE).

## 🤝 Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

---

Built with ❤️ on Stacks blockchain using Clarity smart contracts
