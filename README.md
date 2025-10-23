# SynthRoyalty Smart Contract Documentation

## Overview
This Clarity smart contract implements the core functionality of the SynthRoyalty platform on the Stacks blockchain.

## Features Implemented

### 1. Creator Management
- **Register Creator**: Creators can register with a unique username
- **Creator Profiles**: Track earnings, content count, verification status
- **Verification System**: Contract owner can verify creators

### 2. Content Registration (Creative DNA)
- **Unique Cryptographic Fingerprints**: Each content has a unique hash
- **Content Metadata**: Title, type, price, revenue tracking
- **Content Types**: Support for various formats (audio, video, image, etc.)

### 3. Collaborative Content
- **Multi-Creator Support**: Up to 10 collaborators per content
- **Automatic Royalty Splitting**: Smart contract enforces royalty percentages
- **Transparent Attribution**: All collaborators are recorded on-chain

### 4. Derivative Works (Inspiration Chains)
- **Original Work Tracking**: Links derivatives to original content
- **Automatic Original Creator Compensation**: Original creators get percentage of derivative sales
- **Cover/Remix Support**: Perfect for covers, remixes, and samples

### 5. Revenue Distribution
- **Automated Payouts**: Smart contract handles all distributions
- **Revenue Pooling**: Creators accumulate earnings before withdrawal
- **Platform Fees**: Minimal 0.5% transaction fee
- **Withdrawal System**: Creators can withdraw anytime

## Key Functions

### Creator Functions

#### `register-creator`
```clarity
(contract-call? .synthroyalty register-creator "ArtistName")
```
Register as a creator on the platform.

#### `register-content`
```clarity
(contract-call? .synthroyalty register-content 
    0x1234... ;; content-hash
    u"My Song Title"
    "audio"
    u1000000) ;; price in micro-STX
```
Register a new piece of content with its Creative DNA.

#### `register-collaborative-content`
```clarity
(contract-call? .synthroyalty register-collaborative-content
    0x1234... ;; content-hash
    u"Collab Track"
    "audio"
    u2000000 ;; price
    (list 'SP123... 'SP456...) ;; collaborators
    (list u6000 u4000)) ;; 60% and 40% splits
```
Register content with multiple creators and automatic royalty splitting.

#### `register-derivative`
```clarity
(contract-call? .synthroyalty register-derivative
    0x5678... ;; content-hash
    u"Cover Song"
    "audio"
    u1500000 ;; price
    u1 ;; original-content-id
    u3000) ;; 30% to original creator
```
Register a derivative work (cover, remix, etc.) that pays the original creator.

### Purchase Functions

#### `purchase-content`
```clarity
(contract-call? .synthroyalty purchase-content 
    u1 ;; content-id
    u1000000) ;; amount
```
Purchase or stream content. Automatically distributes royalties.

### Withdrawal Functions

#### `withdraw-earnings`
```clarity
(contract-call? .synthroyalty withdraw-earnings)
```
Withdraw accumulated earnings to your wallet.

### Read-Only Functions

#### `get-creator`
```clarity
(contract-call? .synthroyalty get-creator 'SP123...)
```
Get creator profile information.

#### `get-content`
```clarity
(contract-call? .synthroyalty get-content u1)
```
Get content details by ID.

#### `get-revenue-balance`
```clarity
(contract-call? .synthroyalty get-revenue-balance 'SP123...)
```
Check pending earnings for a creator.

#### `get-collaboration`
```clarity
(contract-call? .synthroyalty get-collaboration u1)
```
Get collaboration details for a content ID.

## Usage Examples

### Example 1: Solo Artist
```clarity
;; 1. Register as creator
(contract-call? .synthroyalty register-creator "SoloArtist")

;; 2. Upload content
(contract-call? .synthroyalty register-content
    0xabcd1234...
    u"My First Song"
    "audio"
    u5000000)

;; 3. Fan purchases
(contract-call? .synthroyalty purchase-content u1 u5000000)

;; 4. Artist withdraws earnings
(contract-call? .synthroyalty withdraw-earnings)
```

### Example 2: Band Collaboration
```clarity
;; Register collaborative track with 3 members
(contract-call? .synthroyalty register-collaborative-content
    0xdef456...
    u"Band Song"
    "audio"
    u10000000
    (list 'SP111... 'SP222... 'SP333...)
    (list u5000 u3000 u2000)) ;; 50%, 30%, 20%

;; When purchased, each member automatically receives their share
```

### Example 3: Cover Song
```clarity
;; Original song (content-id = u1) exists

;; Register cover version
(contract-call? .synthroyalty register-derivative
    0x789xyz...
    u"My Cover Version"
    "audio"
    u3000000
    u1 ;; original content ID
    u2500) ;; 25% to original artist

;; When sold:
;; - Original artist gets 25% of sale
;; - Platform gets 0.5% of remaining
;; - Cover artist gets the rest
```

## Smart Contract Architecture

### Data Structures

1. **Creators Map**: Stores creator profiles
   - creator-id, username, earnings, content count, verification

2. **Content Map**: Stores all content with Creative DNA
   - Cryptographic hash, creator, metadata, revenue stats

3. **Collaborations Map**: Tracks multi-creator works
   - List of collaborators and their royalty percentages

4. **Derivatives Map**: Links derivative works to originals
   - Original content ID and percentage to pay

5. **Revenue Pool Map**: Accumulates creator earnings
   - Pending withdrawals for each creator

### Fee Structure

- **Platform Fee**: 0.5% (50 basis points)
- **All other revenue** goes to creators based on:
  - Solo work: 100% to creator
  - Collaboration: Split per agreed percentages
  - Derivative: Original creator % + remainder to derivative creator

### Security Features

1. **Authorization Checks**: Only content creators can update their content
2. **Validation**: Royalty splits must equal 100%
3. **Safe Math**: All calculations use basis points (10000 = 100%)
4. **Balance Checks**: Ensures sufficient funds before transfers

## Constants

```clarity
platform-fee: u50 (0.5%)
basis-points: u10000 (100%)
```

## Error Codes

- `u100`: Owner only operation
- `u101`: Resource not found
- `u102`: Unauthorized access
- `u103`: Resource already exists
- `u104`: Invalid percentage
- `u105`: Insufficient balance
- `u106`: Invalid collaborator

## Future Enhancements (Not in Current Contract)

These could be added in future versions:
- Creator Bonds (tokenized future earnings)
- Dynamic Royalty Algorithm (performance-based adjustments)
- Zero-knowledge proofs for IP protection
- Integration APIs for streaming services
- Impact Contracts (engagement-based rewards)
- NFT minting for content ownership

## Deployment Instructions

1. Deploy the contract to Stacks blockchain
2. Contract owner address is set at deployment
3. Start with content-nonce and creator-nonce at 0
4. Platform fee is hardcoded at 0.5%

## Testing Recommendations

1. Test creator registration
2. Test solo content registration and purchase
3. Test collaborative content with royalty splits
4. Test derivative works with original creator compensation
5. Test withdrawal functionality
6. Test authorization and error handling
7. Verify all math calculations are correct

## Notes

- All monetary amounts are in micro-STX (1 STX = 1,000,000 micro-STX)
- Content hashes should be 32-byte cryptographic fingerprints
- Maximum 10 collaborators per content piece
- Derivative percentage capped at 50% to ensure derivative creator profitability
