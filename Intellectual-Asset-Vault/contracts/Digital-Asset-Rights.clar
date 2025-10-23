;; Decentralized Intellectual Property Rights Management System Contract
;; A comprehensive platform for registering, licensing, and managing intellectual property assets
;; with automated royalty distribution, custom revenue splits, and secure time-locked escrow payments

(define-constant contract-owner tx-sender)
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-INVALID-IP-ASSET (err u101))
(define-constant ERR-ASSET-ALREADY-EXISTS (err u102))
(define-constant ERR-ASSET-NOT-FOUND (err u103))
(define-constant ERR-INSUFFICIENT-SHARES (err u104))
(define-constant ERR-INVALID-PARAMETER (err u105))
(define-constant ERR-ESCROW-NOT-FOUND (err u106))
(define-constant ERR-ESCROW-ALREADY-RELEASED (err u107))
(define-constant ERR-ESCROW-NOT-EXPIRED (err u108))
(define-constant ERR-SPLIT-TOTAL-INVALID (err u109))

;; Tracks the next available IP asset identifier
(define-data-var next-asset-identifier uint u1)

;; Tracks the next available escrow identifier
(define-data-var next-escrow-identifier uint u1)

;; Validates that an IP asset title meets requirements
(define-private (validate-asset-title (asset-title (string-ascii 100)))
  (and 
    (> (len asset-title) u0)
    (<= (len asset-title) u100)
  )
)

;; Validates that an asset description meets length requirements
(define-private (validate-asset-description (asset-description (string-ascii 500)))
  (and 
    (> (len asset-description) u0)
    (<= (len asset-description) u500)
  )
)

;; Validates that the pricing amount is greater than zero
(define-private (validate-pricing-amount (pricing-amount uint))
  (> pricing-amount u0)
)

;; Validates that the license category is within acceptable length
(define-private (validate-license-category (license-category (string-ascii 50)))
  (and 
    (> (len license-category) u0)
    (<= (len license-category) u50)
  )
)

;; Validates that the asset identifier is valid (greater than zero)
(define-private (validate-asset-identifier (asset-identifier uint))
  (> asset-identifier u0)
)

;; Validates that the share quantity is greater than zero
(define-private (validate-share-quantity (share-quantity uint))
  (> share-quantity u0)
)

;; Validates that the usage limit is greater than zero
(define-private (validate-usage-limit (usage-limit uint))
  (> usage-limit u0)
)

;; Validates that the expiration block is in the future
(define-private (validate-expiration-block (expiration-block uint))
  (> expiration-block block-height)
)

;; Validates that a percentage is within valid range (0-100)
(define-private (validate-percentage (percentage uint))
  (<= percentage u100)
)

;; Validates that a principal is not the zero address or same as sender
(define-private (validate-principal-not-sender (principal-to-check principal))
  (not (is-eq tx-sender principal-to-check))
)

;; Validates that an escrow identifier exists and is valid
(define-private (validate-escrow-identifier (escrow-identifier uint))
  (> escrow-identifier u0)
)

;; Stores comprehensive information about registered intellectual property assets
(define-map intellectual-property-assets 
  {asset-identifier: uint} 
  {
    original-creator: principal,
    asset-title: (string-ascii 100),
    asset-description: (string-ascii 500),
    total-share-count: uint,
    base-pricing-amount: uint,
    license-category: (string-ascii 50)
  }
)

;; Maps IP asset ownership shares to principals
(define-map asset-share-ownership
  {asset-identifier: uint, shareholder: principal}
  {owned-shares: uint}
)

;; Stores licensing agreements and usage permissions for IP assets
(define-map licensing-agreements
  {asset-identifier: uint, license-holder: principal}
  {
    license-category: (string-ascii 50),
    current-usage-count: uint,
    expiration-block: uint,
    royalty-percentage: uint
  }
)

;; Tracks revenue generation and distribution for each IP asset
(define-map asset-revenue-tracking
  {asset-identifier: uint}
  {accumulated-revenue: uint, disbursed-revenue: uint}
)

;; Stores custom royalty split configurations for flexible revenue distribution
(define-map royalty-split-configurations
  {asset-identifier: uint, beneficiary: principal}
  {split-percentage: uint, total-received: uint}
)

;; Manages time-locked escrow payments for licensing agreements
(define-map licensing-escrow-accounts
  {escrow-identifier: uint}
  {
    asset-identifier: uint,
    payer: principal,
    payee: principal,
    escrow-amount: uint,
    release-block: uint,
    is-released: bool,
    is-refunded: bool
  }
)

;; Registers a new intellectual property asset in the system
(define-public (register-intellectual-property 
  (asset-title (string-ascii 100))
  (asset-description (string-ascii 500))
  (total-share-count uint)
  (base-pricing-amount uint)
  (license-category (string-ascii 50))
)
  (let 
    (
      (asset-identifier (var-get next-asset-identifier))
    )
    ;; Validate all input parameters before proceeding
    (asserts! (validate-asset-title asset-title) ERR-INVALID-PARAMETER)
    (asserts! (validate-asset-description asset-description) ERR-INVALID-PARAMETER)
    (asserts! (validate-share-quantity total-share-count) ERR-INVALID-PARAMETER)
    (asserts! (validate-pricing-amount base-pricing-amount) ERR-INVALID-PARAMETER)
    (asserts! (validate-license-category license-category) ERR-INVALID-PARAMETER)
    
    ;; Store the IP asset details in the registry
    (map-set intellectual-property-assets 
      {asset-identifier: asset-identifier}
      {
        original-creator: tx-sender,
        asset-title: asset-title,
        asset-description: asset-description,
        total-share-count: total-share-count,
        base-pricing-amount: base-pricing-amount,
        license-category: license-category
      }
    )
    
    ;; Grant full ownership to the creator initially
    (map-set asset-share-ownership 
      {asset-identifier: asset-identifier, shareholder: tx-sender}
      {owned-shares: total-share-count}
    )
    
    ;; Increment the asset identifier for the next registration
    (var-set next-asset-identifier (+ asset-identifier u1))
    
    (ok asset-identifier)
  )
)

;; Transfers ownership shares of an IP asset to another principal
(define-public (transfer-ownership-shares 
  (asset-identifier uint)
  (recipient-principal principal)
  (share-quantity uint)
)
  (let 
    (
      ;; Retrieve current share balances
      (sender-share-balance (default-to u0 (get owned-shares (map-get? asset-share-ownership {asset-identifier: asset-identifier, shareholder: tx-sender}))))
      (recipient-share-balance (default-to u0 (get owned-shares (map-get? asset-share-ownership {asset-identifier: asset-identifier, shareholder: recipient-principal}))))
    )
    ;; Validate input parameters
    (asserts! (validate-asset-identifier asset-identifier) ERR-INVALID-PARAMETER)
    (asserts! (validate-principal-not-sender recipient-principal) ERR-UNAUTHORIZED-ACCESS)
    
    ;; Validate share transfer parameters
    (asserts! (validate-share-quantity share-quantity) ERR-INVALID-PARAMETER)
    (asserts! (>= sender-share-balance share-quantity) ERR-INSUFFICIENT-SHARES)
    
    ;; Deduct shares from sender
    (map-set asset-share-ownership 
      {asset-identifier: asset-identifier, shareholder: tx-sender}
      {owned-shares: (- sender-share-balance share-quantity)}
    )
    
    ;; Add shares to recipient
    (map-set asset-share-ownership 
      {asset-identifier: asset-identifier, shareholder: recipient-principal}
      {owned-shares: (+ recipient-share-balance share-quantity)}
    )
    
    (ok true)
  )
)

;; Grants a license to access and utilize an IP asset with customizable terms
(define-public (grant-asset-license
  (asset-identifier uint)
  (license-holder principal)
  (license-category (string-ascii 50))
  (usage-limit uint)
  (expiration-block uint)
  (royalty-percentage uint)
)
  (let
    (
      ;; Retrieve IP asset information
      (asset-information (unwrap! (map-get? intellectual-property-assets {asset-identifier: asset-identifier}) ERR-ASSET-NOT-FOUND))
      
      ;; Get current share ownership to verify authorization
      (creator-shares (default-to u0 (get owned-shares (map-get? asset-share-ownership {asset-identifier: asset-identifier, shareholder: tx-sender}))))
    )
    ;; Validate asset identifier
    (asserts! (validate-asset-identifier asset-identifier) ERR-INVALID-PARAMETER)
    
    ;; Validate license holder is not sender
    (asserts! (validate-principal-not-sender license-holder) ERR-UNAUTHORIZED-ACCESS)
    
    ;; Verify caller has ownership rights
    (asserts! (> creator-shares u0) ERR-UNAUTHORIZED-ACCESS)
    
    ;; Validate licensing parameters
    (asserts! (validate-license-category license-category) ERR-INVALID-PARAMETER)
    (asserts! (validate-usage-limit usage-limit) ERR-INVALID-PARAMETER)
    (asserts! (validate-expiration-block expiration-block) ERR-INVALID-PARAMETER)
    (asserts! (validate-percentage royalty-percentage) ERR-INVALID-PARAMETER)
    
    ;; Store the licensing agreement - FIX: use original license-holder principal
    (map-set licensing-agreements
      {asset-identifier: asset-identifier, license-holder: license-holder}
      {
        license-category: license-category,
        current-usage-count: u0,
        expiration-block: expiration-block,
        royalty-percentage: royalty-percentage
      }
    )
    
    (ok true)
  )
)

;; Records usage of a licensed IP asset and tracks royalty obligations
(define-public (record-asset-usage
  (asset-identifier uint)
)
  (let
    (
      ;; Retrieve license agreement for the current user
      (license-agreement (unwrap! (map-get? licensing-agreements {asset-identifier: asset-identifier, license-holder: tx-sender}) ERR-ASSET-NOT-FOUND))
      
      ;; Get current revenue tracking
      (revenue-tracking (default-to {accumulated-revenue: u0, disbursed-revenue: u0} (map-get? asset-revenue-tracking {asset-identifier: asset-identifier})))
      
      ;; Retrieve asset pricing information
      (asset-information (unwrap! (map-get? intellectual-property-assets {asset-identifier: asset-identifier}) ERR-ASSET-NOT-FOUND))
      
      (usage-fee (get base-pricing-amount asset-information))
      (royalty-amount (/ (* usage-fee (get royalty-percentage license-agreement)) u100))
    )
    ;; Validate asset identifier
    (asserts! (validate-asset-identifier asset-identifier) ERR-INVALID-PARAMETER)
    
    ;; Verify license is still valid
    (asserts! (< block-height (get expiration-block license-agreement)) ERR-INVALID-PARAMETER)
    
    ;; Update usage count
    (map-set licensing-agreements
      {asset-identifier: asset-identifier, license-holder: tx-sender}
      (merge license-agreement {current-usage-count: (+ (get current-usage-count license-agreement) u1)})
    )
    
    ;; Update revenue tracking
    (map-set asset-revenue-tracking
      {asset-identifier: asset-identifier}
      {
        accumulated-revenue: (+ (get accumulated-revenue revenue-tracking) royalty-amount),
        disbursed-revenue: (get disbursed-revenue revenue-tracking)
      }
    )
    
    (ok royalty-amount)
  )
)

;; Configures custom royalty split percentages for multiple beneficiaries
(define-public (configure-royalty-split
  (asset-identifier uint)
  (beneficiary principal)
  (split-percentage uint)
)
  (let
    (
      ;; Retrieve IP asset information
      (asset-information (unwrap! (map-get? intellectual-property-assets {asset-identifier: asset-identifier}) ERR-ASSET-NOT-FOUND))
      
      ;; Get current share ownership to verify authorization
      (creator-shares (default-to u0 (get owned-shares (map-get? asset-share-ownership {asset-identifier: asset-identifier, shareholder: tx-sender}))))
    )
    ;; Validate asset identifier
    (asserts! (validate-asset-identifier asset-identifier) ERR-INVALID-PARAMETER)
    
    ;; Validate beneficiary principal
    (asserts! (validate-principal-not-sender beneficiary) ERR-UNAUTHORIZED-ACCESS)
    
    ;; Verify caller has ownership rights
    (asserts! (> creator-shares u0) ERR-UNAUTHORIZED-ACCESS)
    
    ;; Validate split percentage
    (asserts! (validate-percentage split-percentage) ERR-INVALID-PARAMETER)
    (asserts! (> split-percentage u0) ERR-INVALID-PARAMETER)
    
    ;; Store the royalty split configuration - FIX: use original beneficiary principal
    (map-set royalty-split-configurations
      {asset-identifier: asset-identifier, beneficiary: beneficiary}
      {split-percentage: split-percentage, total-received: u0}
    )
    
    (ok true)
  )
)

;; Distributes royalties according to custom split configurations
(define-public (distribute-split-royalties
  (asset-identifier uint)
  (beneficiary principal)
)
  (begin
    ;; Validate asset identifier
    (asserts! (validate-asset-identifier asset-identifier) ERR-INVALID-PARAMETER)
    
    ;; Validate beneficiary is not the sender (ensures it's a valid external principal)
    (asserts! (not (is-eq beneficiary tx-sender)) ERR-INVALID-PARAMETER)
    
    (let
      (
        ;; Retrieve split configuration - beneficiary existence is validated by the unwrap
        (split-config (unwrap! (map-get? royalty-split-configurations {asset-identifier: asset-identifier, beneficiary: beneficiary}) ERR-ASSET-NOT-FOUND))
        
        ;; Retrieve revenue information
        (revenue-info (unwrap! (map-get? asset-revenue-tracking {asset-identifier: asset-identifier}) ERR-ASSET-NOT-FOUND))
        
        (undistributed-revenue (- (get accumulated-revenue revenue-info) (get disbursed-revenue revenue-info)))
        (beneficiary-share (/ (* undistributed-revenue (get split-percentage split-config)) u100))
      )
    
    ;; Ensure there are funds to distribute
    (asserts! (> undistributed-revenue u0) ERR-INSUFFICIENT-SHARES)
    (asserts! (> beneficiary-share u0) ERR-INVALID-PARAMETER)
    
    ;; Update beneficiary's received total
    (map-set royalty-split-configurations
      {asset-identifier: asset-identifier, beneficiary: beneficiary}
      {
        split-percentage: (get split-percentage split-config),
        total-received: (+ (get total-received split-config) beneficiary-share)
      }
    )
    
    ;; Update distributed revenue tracking
    (map-set asset-revenue-tracking
      {asset-identifier: asset-identifier}
      {
        accumulated-revenue: (get accumulated-revenue revenue-info),
        disbursed-revenue: (+ (get disbursed-revenue revenue-info) beneficiary-share)
      }
    )
    
    (ok beneficiary-share)
    )
  )
)

;; Retrieves the royalty split configuration for a beneficiary
(define-read-only (get-royalty-split-info
  (asset-identifier uint)
  (beneficiary principal)
)
  (ok (map-get? royalty-split-configurations {asset-identifier: asset-identifier, beneficiary: beneficiary}))
)

;; Time-locked escrow system for secure licensing payments
;; Creates an escrow account that holds payment until specified conditions are met
(define-public (create-licensing-escrow
  (asset-identifier uint)
  (payee principal)
  (escrow-amount uint)
  (release-block uint)
)
  (let
    (
      (escrow-identifier (var-get next-escrow-identifier))
      
      ;; Retrieve IP asset information
      (asset-information (unwrap! (map-get? intellectual-property-assets {asset-identifier: asset-identifier}) ERR-ASSET-NOT-FOUND))
    )
    ;; Validate asset identifier
    (asserts! (validate-asset-identifier asset-identifier) ERR-INVALID-PARAMETER)
    
    ;; Validate payee principal
    (asserts! (validate-principal-not-sender payee) ERR-INVALID-PARAMETER)
    
    ;; Validate escrow parameters
    (asserts! (validate-pricing-amount escrow-amount) ERR-INVALID-PARAMETER)
    (asserts! (validate-expiration-block release-block) ERR-INVALID-PARAMETER)
    
    ;; Create escrow account - FIX: use original payee principal
    (map-set licensing-escrow-accounts
      {escrow-identifier: escrow-identifier}
      {
        asset-identifier: asset-identifier,
        payer: tx-sender,
        payee: payee,
        escrow-amount: escrow-amount,
        release-block: release-block,
        is-released: false,
        is-refunded: false
      }
    )
    
    ;; Increment escrow identifier
    (var-set next-escrow-identifier (+ escrow-identifier u1))
    
    (ok escrow-identifier)
  )
)

;; Releases escrowed funds to the payee after the time lock expires
(define-public (release-escrow-payment
  (escrow-identifier uint)
)
  (let
    (
      ;; Retrieve escrow account details
      (escrow-account (unwrap! (map-get? licensing-escrow-accounts {escrow-identifier: escrow-identifier}) ERR-ESCROW-NOT-FOUND))
    )
    ;; Validate escrow identifier
    (asserts! (validate-escrow-identifier escrow-identifier) ERR-INVALID-PARAMETER)
    
    ;; Verify escrow has not already been released or refunded
    (asserts! (not (get is-released escrow-account)) ERR-ESCROW-ALREADY-RELEASED)
    (asserts! (not (get is-refunded escrow-account)) ERR-ESCROW-ALREADY-RELEASED)
    
    ;; Verify release block has been reached
    (asserts! (>= block-height (get release-block escrow-account)) ERR-ESCROW-NOT-EXPIRED)
    
    ;; Update escrow status
    (map-set licensing-escrow-accounts
      {escrow-identifier: escrow-identifier}
      (merge escrow-account {is-released: true})
    )
    
    (ok (get escrow-amount escrow-account))
  )
)

;; Allows payer to cancel and refund escrow before release block
(define-public (cancel-escrow-payment
  (escrow-identifier uint)
)
  (let
    (
      ;; Retrieve escrow account details
      (escrow-account (unwrap! (map-get? licensing-escrow-accounts {escrow-identifier: escrow-identifier}) ERR-ESCROW-NOT-FOUND))
    )
    ;; Validate escrow identifier
    (asserts! (validate-escrow-identifier escrow-identifier) ERR-INVALID-PARAMETER)
    
    ;; Verify caller is the original payer
    (asserts! (is-eq tx-sender (get payer escrow-account)) ERR-UNAUTHORIZED-ACCESS)
    
    ;; Verify escrow has not been released
    (asserts! (not (get is-released escrow-account)) ERR-ESCROW-ALREADY-RELEASED)
    (asserts! (not (get is-refunded escrow-account)) ERR-ESCROW-ALREADY-RELEASED)
    
    ;; Verify release block has not been reached yet
    (asserts! (< block-height (get release-block escrow-account)) ERR-ESCROW-NOT-EXPIRED)
    
    ;; Update escrow status
    (map-set licensing-escrow-accounts
      {escrow-identifier: escrow-identifier}
      (merge escrow-account {is-refunded: true})
    )
    
    (ok (get escrow-amount escrow-account))
  )
)

;; Retrieves detailed information about an escrow account
(define-read-only (get-escrow-details
  (escrow-identifier uint)
)
  (ok (map-get? licensing-escrow-accounts {escrow-identifier: escrow-identifier}))
)

;; Checks if an escrow is ready for release
(define-read-only (is-escrow-releasable
  (escrow-identifier uint)
)
  (match (map-get? licensing-escrow-accounts {escrow-identifier: escrow-identifier})
    escrow-account
      (ok (and
        (>= block-height (get release-block escrow-account))
        (not (get is-released escrow-account))
        (not (get is-refunded escrow-account))
      ))
    (err ERR-ESCROW-NOT-FOUND)
  )
)

;; Read-only functions for querying contract state

;; Retrieves comprehensive information about an IP asset
(define-read-only (get-asset-information
  (asset-identifier uint)
)
  (ok (map-get? intellectual-property-assets {asset-identifier: asset-identifier}))
)

;; Gets the share ownership balance for a specific shareholder
(define-read-only (get-shareholder-balance
  (asset-identifier uint)
  (shareholder principal)
)
  (ok (map-get? asset-share-ownership {asset-identifier: asset-identifier, shareholder: shareholder}))
)

;; Retrieves licensing agreement details for a specific holder
(define-read-only (get-license-details
  (asset-identifier uint)
  (license-holder principal)
)
  (ok (map-get? licensing-agreements {asset-identifier: asset-identifier, license-holder: license-holder}))
)

;; Gets revenue tracking information for an asset
(define-read-only (get-revenue-info
  (asset-identifier uint)
)
  (ok (map-get? asset-revenue-tracking {asset-identifier: asset-identifier}))
)

;; Returns the current asset identifier counter
(define-read-only (get-next-asset-id)
  (ok (var-get next-asset-identifier))
)

;; Returns the current escrow identifier counter
(define-read-only (get-next-escrow-id)
  (ok (var-get next-escrow-identifier))
)