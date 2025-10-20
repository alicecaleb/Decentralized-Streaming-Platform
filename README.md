# Decentralized Streaming Platform Smart Contract

A comprehensive Clarity smart contract for building a decentralized content streaming and monetization platform on the Stacks blockchain.

## Overview

This smart contract enables content creators to upload, monetize, and distribute their content while providing viewers with multiple ways to access and support creators through subscriptions, purchases, and tips.

## Features

### Creator Features
- **Registration**: Creators can register with a unique profile
- **Content Upload**: Upload content with metadata and custom pricing
- **Dual Monetization**: Support both subscription and pay-per-view models
- **Earnings Management**: Track and withdraw earnings at any time
- **Analytics**: View subscriber counts, content stats, and total earnings

### Viewer Features
- **Subscriptions**: Subscribe to creators for a specified duration
- **Pay-Per-View**: Purchase individual content pieces
- **Tipping**: Send direct tips to support favorite creators
- **Access Control**: Automatic access verification for purchased/subscribed content

### Platform Features
- **Revenue Sharing**: Automatic fee distribution (5% default platform fee)
- **Fee Management**: Adjustable platform fees (max 20%)
- **Revenue Tracking**: Complete transparency of platform earnings

## Contract Functions

### Read-Only Functions

| Function | Description |
|----------|-------------|
| `get-creator` | Retrieve creator profile information |
| `get-content` | Get content details by content ID |
| `get-subscription` | Check subscription status between user and creator |
| `has-access` | Verify if a user has access to specific content |
| `get-platform-fee` | Get current platform fee percentage |
| `calculate-platform-fee` | Calculate fee for a given amount |
| `get-creator-balance` | Check creator's pending earnings |

### Public Functions

#### Creator Functions
```clarity
(register-creator (name (string-ascii 50)))
```
Register as a content creator on the platform.

```clarity
(upload-content (title) (description) (content-hash) (price) (is-premium))
```
Upload new content. Set `is-premium` to `true` for subscription-only content.

```clarity
(withdraw-earnings)
```
Withdraw accumulated earnings to your wallet.

#### Viewer Functions
```clarity
(subscribe-to-creator (creator principal) (duration uint))
```
Subscribe to a creator for specified duration (in blocks). Cost: 1 STX per block period.

```clarity
(purchase-content (content-id uint))
```
Purchase pay-per-view content at the creator's set price.

```clarity
(tip-creator (creator principal) (amount uint))
```
Send a direct tip to support a creator.

#### Admin Functions
```clarity
(update-platform-fee (new-fee uint))
```
Update platform fee percentage (owner only, max 20%).

```clarity
(withdraw-platform-revenue (amount uint))
```
Withdraw platform revenue (owner only).

## Data Structures

### Creator Profile
```clarity
{
  creator-id: uint,
  name: (string-ascii 50),
  total-earnings: uint,
  subscriber-count: uint,
  content-count: uint,
  is-active: bool
}
```

### Content
```clarity
{
  creator: principal,
  title: (string-ascii 100),
  description: (string-ascii 500),
  content-hash: (string-ascii 64),
  price: uint,
  views: uint,
  tips-received: uint,
  created-at: uint,
  is-premium: bool
}
```

## Error Codes

| Code | Description |
|------|-------------|
| `u100` | Owner-only function |
| `u101` | Resource not found |
| `u102` | Unauthorized access |
| `u103` | Resource already exists |
| `u104` | Insufficient funds |
| `u105` | Invalid amount |
| `u106` | Subscription expired |
| `u107` | Invalid parameters |

## Usage Example

### For Creators
1. Register as a creator:
   ```clarity
   (contract-call? .streaming-platform register-creator "John Doe")
   ```

2. Upload content:
   ```clarity
   (contract-call? .streaming-platform upload-content 
     "My Video Title" 
     "An amazing video description"
     "ipfs-hash-of-content"
     u5000000  ;; 5 STX
     false)    ;; pay-per-view
   ```

3. Withdraw earnings:
   ```clarity
   (contract-call? .streaming-platform withdraw-earnings)
   ```

### For Viewers
1. Subscribe to a creator (1000 blocks):
   ```clarity
   (contract-call? .streaming-platform subscribe-to-creator 
     'SP2CREATOR-ADDRESS
     u1000)
   ```

2. Purchase content:
   ```clarity
   (contract-call? .streaming-platform purchase-content u1)
   ```

3. Tip a creator:
   ```clarity
   (contract-call? .streaming-platform tip-creator 
     'SP2CREATOR-ADDRESS
     u2000000) ;; 2 STX tip
   ```

## Revenue Model

- **Platform Fee**: 5% default (adjustable by owner)
- **Creator Share**: 95% of all payments
- **Automatic Distribution**: Fees are automatically split on every transaction
- **Transparent Tracking**: All earnings are tracked on-chain

## Security Considerations

- All functions include proper authorization checks
- Input validation on all public functions
- Protection against duplicate registrations and purchases
- Safe STX transfer handling with error propagation
- Creator cannot purchase their own content or subscribe to themselves

## Development & Testing

### Prerequisites
- Stacks blockchain node or Clarinet for testing
- STX tokens for transactions

### Deployment
Deploy the contract to Stacks blockchain (mainnet/testnet) using:
```bash
clarinet deploy
```

### Testing
Run comprehensive tests covering:
- Creator registration and content upload
- Subscription and purchase flows
- Earnings withdrawal
- Access control verification
- Platform fee calculations
