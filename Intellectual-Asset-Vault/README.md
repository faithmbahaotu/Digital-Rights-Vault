# Decentralized Intellectual Property Rights Management System

A comprehensive blockchain-based platform for registering, licensing, and managing intellectual property assets with automated royalty distribution, custom revenue splits, and secure time-locked escrow payments.

## Overview

This smart contract provides a complete solution for intellectual property rights management on the blockchain. It enables creators to register their IP assets, manage ownership through shares, grant licenses, distribute royalties with custom splits, and utilize time-locked escrow accounts for secure licensing payments.

## Core Features

### IP Asset Registration
- Register intellectual property assets with title, description, and licensing details
- Define total share counts and base pricing
- Automatic assignment of unique asset identifiers
- Full initial ownership granted to the creator

### Share-Based Ownership
- Fractional ownership through share distribution
- Transfer ownership shares between principals
- Track share balances for all stakeholders
- Prevent unauthorized share transfers

### Licensing Management
- Grant customizable licenses to users
- Define license categories and terms
- Set usage limits and expiration blocks
- Configure royalty percentages for each license
- Track license usage and enforce limits

### Revenue Tracking and Distribution
- Automated revenue accumulation for licensed assets
- Record and distribute royalty payments
- Track total revenue and disbursed amounts
- Transparent revenue history per asset

### Custom Royalty Splits
- Configure custom revenue distribution among multiple beneficiaries
- Set individual split percentages for each beneficiary
- Validate that total splits equal 100%
- Automatic calculation and distribution of royalty shares
- Track total amounts received by each beneficiary

### Time-Locked Escrow System
- Create secure escrow accounts for licensing payments
- Set release blocks for time-locked payments
- Automatic fund release after time lock expires
- Cancel and refund escrow before release (by payer)
- Prevent double-spending with release/refund flags

## Contract Structure

### Constants

**Error Codes:**
- ERR-UNAUTHORIZED-ACCESS (u100): Unauthorized operation attempt
- ERR-INVALID-IP-ASSET (u101): Invalid IP asset reference
- ERR-ASSET-ALREADY-EXISTS (u102): Asset already registered
- ERR-ASSET-NOT-FOUND (u103): Asset does not exist
- ERR-INSUFFICIENT-SHARES (u104): Insufficient shares for operation
- ERR-INVALID-PARAMETER (u105): Invalid input parameter
- ERR-ESCROW-NOT-FOUND (u106): Escrow account not found
- ERR-ESCROW-ALREADY-RELEASED (u107): Escrow already processed
- ERR-ESCROW-NOT-EXPIRED (u108): Time lock not yet expired
- ERR-SPLIT-TOTAL-INVALID (u109): Royalty splits do not sum to 100%

### Data Variables

- **next-asset-identifier**: Tracks the next available IP asset ID (starts at 1)
- **next-escrow-identifier**: Tracks the next available escrow ID (starts at 1)

### Data Maps

**intellectual-property-assets**
Stores comprehensive IP asset information:
- asset-identifier (key)
- original-creator
- asset-title (max 100 characters)
- asset-description (max 500 characters)
- total-share-count
- base-pricing-amount
- license-category (max 50 characters)

**asset-share-ownership**
Maps ownership shares to principals:
- asset-identifier, shareholder (composite key)
- owned-shares

**licensing-agreements**
Stores active licenses and usage tracking:
- asset-identifier, license-holder (composite key)
- license-category
- current-usage-count
- expiration-block
- royalty-percentage

**asset-revenue-tracking**
Tracks revenue generation and distribution:
- asset-identifier (key)
- accumulated-revenue
- disbursed-revenue

**royalty-split-configurations**
Custom revenue distribution settings:
- asset-identifier, beneficiary (composite key)
- split-percentage
- total-received

**licensing-escrow-accounts**
Time-locked payment accounts:
- escrow-identifier (key)
- asset-identifier
- payer
- payee
- escrow-amount
- release-block
- is-released
- is-refunded

## Public Functions

### register-intellectual-property
Registers a new IP asset in the system.

Parameters:
- asset-title (string-ascii 100): Title of the IP asset
- asset-description (string-ascii 500): Detailed description
- total-share-count (uint): Total shares for ownership
- base-pricing-amount (uint): Base licensing price
- license-category (string-ascii 50): Type of license

Returns: Asset identifier (uint)

### transfer-ownership-shares
Transfers ownership shares to another principal.

Parameters:
- asset-identifier (uint): ID of the asset
- recipient-principal (principal): Recipient address
- share-quantity (uint): Number of shares to transfer

Returns: Boolean success indicator

### grant-asset-license
Grants a license to access and utilize an IP asset.

Parameters:
- asset-identifier (uint): ID of the asset
- license-holder (principal): License recipient
- license-category (string-ascii 50): License type
- usage-limit (uint): Maximum allowed uses
- expiration-block (uint): Block height when license expires
- royalty-percentage (uint): Royalty rate (0-100)

Returns: Boolean success indicator

### record-royalty-payment
Records a royalty payment for asset usage.

Parameters:
- asset-identifier (uint): ID of the asset
- payment-amount (uint): Amount paid in royalties

Returns: Boolean success indicator

### configure-royalty-split
Sets up custom revenue distribution among beneficiaries.

Parameters:
- asset-identifier (uint): ID of the asset
- beneficiaries (list of principals): Revenue recipients
- split-percentages (list of uint): Percentage for each beneficiary

Returns: Boolean success indicator

### distribute-royalty-share
Distributes accumulated royalties to a specific beneficiary.

Parameters:
- asset-identifier (uint): ID of the asset
- beneficiary (principal): Recipient of distribution

Returns: Amount distributed (uint)

### create-licensing-escrow
Creates a time-locked escrow account for licensing payments.

Parameters:
- asset-identifier (uint): ID of the asset
- payee (principal): Payment recipient
- escrow-amount (uint): Amount to escrow
- release-block (uint): Block when funds can be released

Returns: Escrow identifier (uint)

### release-escrow-payment
Releases escrowed funds after the time lock expires.

Parameters:
- escrow-identifier (uint): ID of the escrow account

Returns: Escrow amount (uint)

### cancel-escrow-payment
Cancels escrow and refunds payer before release block.

Parameters:
- escrow-identifier (uint): ID of the escrow account

Returns: Refunded amount (uint)

## Read-Only Functions

### get-asset-information
Retrieves comprehensive information about an IP asset.

Parameters:
- asset-identifier (uint)

Returns: Optional asset details

### get-shareholder-balance
Gets share ownership balance for a shareholder.

Parameters:
- asset-identifier (uint)
- shareholder (principal)

Returns: Optional share balance

### get-license-details
Retrieves licensing agreement details.

Parameters:
- asset-identifier (uint)
- license-holder (principal)

Returns: Optional license information

### get-revenue-info
Gets revenue tracking information for an asset.

Parameters:
- asset-identifier (uint)

Returns: Optional revenue data

### get-royalty-split-info
Retrieves royalty split configuration for a beneficiary.

Parameters:
- asset-identifier (uint)
- beneficiary (principal)

Returns: Optional split configuration

### get-escrow-details
Retrieves detailed information about an escrow account.

Parameters:
- escrow-identifier (uint)

Returns: Optional escrow details

### is-escrow-releasable
Checks if an escrow is ready for release.

Parameters:
- escrow-identifier (uint)

Returns: Boolean indicating releasability

### get-next-asset-id
Returns the current asset identifier counter.

Returns: Next available asset ID (uint)

### get-next-escrow-id
Returns the current escrow identifier counter.

Returns: Next available escrow ID (uint)

## Validation Functions

The contract includes comprehensive private validation functions:

- validate-asset-title: Ensures title is 1-100 characters
- validate-asset-description: Ensures description is 1-500 characters
- validate-pricing-amount: Ensures amount is greater than zero
- validate-license-category: Ensures category is 1-50 characters
- validate-asset-identifier: Ensures ID is greater than zero
- validate-share-quantity: Ensures quantity is greater than zero
- validate-usage-limit: Ensures limit is greater than zero
- validate-expiration-block: Ensures block is in the future
- validate-percentage: Ensures value is 0-100
- validate-principal-not-sender: Prevents self-transfers
- validate-escrow-identifier: Ensures escrow ID is valid

## Usage Examples

### Registering an IP Asset

```clarity
(register-intellectual-property
  "My Novel Concept"
  "A revolutionary approach to data management"
  u1000
  u500
  "Commercial"
)
```

### Transferring Ownership Shares

```clarity
(transfer-ownership-shares
  u1
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
  u250
)
```

### Granting a License

```clarity
(grant-asset-license
  u1
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
  "Personal"
  u100
  u1000000
  u5
)
```

### Configuring Royalty Splits

```clarity
(configure-royalty-split
  u1
  (list 'ST1ADDR1 'ST2ADDR2 'ST3ADDR3)
  (list u50 u30 u20)
)
```

### Creating an Escrow

```clarity
(create-licensing-escrow
  u1
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
  u1000
  u1000000
)
```

## Security Features

- Authorization checks on all sensitive operations
- Validation of all input parameters
- Prevention of self-transfers and invalid operations
- Time-lock mechanism for secure escrow payments
- Double-spending prevention in escrow system
- Balance verification before share transfers
- Percentage validation for royalty configurations

## Use Cases

- Digital content licensing (music, video, art)
- Patent and trademark management
- Software licensing and distribution
- Creative commons asset management
- Collaborative IP ownership
- Automated royalty distribution for content creators
- Secure payment processing for licensing agreements
- Multi-stakeholder revenue sharing

## Technical Specifications

- Language: Clarity
- Platform: Stacks Blockchain
- Asset ID Type: Unsigned Integer
- Maximum Title Length: 100 ASCII characters
- Maximum Description Length: 500 ASCII characters
- Maximum License Category Length: 50 ASCII characters
- Royalty Percentage Range: 0-100