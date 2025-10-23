;; SynthRoyalty - Decentralized Creative Economy Platform
;; A smart contract for managing digital creators, content, and royalty distribution

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-percentage (err u104))
(define-constant err-insufficient-balance (err u105))
(define-constant err-invalid-collaborator (err u106))

;; Platform fee (0.5% = 50 basis points out of 10000)
(define-constant platform-fee u50)
(define-constant basis-points u10000)

;; Data Variables
(define-data-var content-nonce uint u0)
(define-data-var creator-nonce uint u0)

;; Data Maps

;; Creator profiles
(define-map creators
    principal
    {
        creator-id: uint,
        username: (string-ascii 50),
        total-earnings: uint,
        content-count: uint,
        is-verified: bool,
        created-at: uint
    }
)

;; Content registry with Creative DNA
(define-map content
    uint ;; content-id
    {
        creator: principal,
        content-hash: (buff 32), ;; Cryptographic fingerprint
        title: (string-utf8 100),
        content-type: (string-ascii 20),
        price: uint,
        total-revenue: uint,
        play-count: uint,
        created-at: uint,
        is-active: bool
    }
)

;; Collaboration details
(define-map collaborations
    uint ;; content-id
    {
        collaborators: (list 10 principal),
        royalty-splits: (list 10 uint) ;; In basis points (out of 10000)
    }
)

;; Derivative work tracking (inspiration chains)
(define-map derivatives
    uint ;; derived-content-id
    {
        original-content-id: uint,
        derivative-percentage: uint ;; Percentage to pay to original
    }
)

;; Creator bonds for future earnings tokenization
(define-map creator-bonds
    {creator: principal, bond-id: uint}
    {
        bond-amount: uint,
        repaid-amount: uint,
        percentage-claim: uint, ;; Percentage of future earnings
        is-active: bool
    }
)

;; Revenue tracking
(define-map revenue-pool
    principal
    uint
)

;; Read-only functions

(define-read-only (get-creator (creator-address principal))
    (map-get? creators creator-address)
)

(define-read-only (get-content (content-id uint))
    (map-get? content content-id)
)

(define-read-only (get-collaboration (content-id uint))
    (map-get? collaborations content-id)
)

(define-read-only (get-derivative-info (content-id uint))
    (map-get? derivatives content-id)
)

(define-read-only (get-revenue-balance (creator-address principal))
    (default-to u0 (map-get? revenue-pool creator-address))
)

(define-read-only (get-platform-fee)
    platform-fee
)

(define-read-only (calculate-platform-fee (amount uint))
    (/ (* amount platform-fee) basis-points)
)

;; Public functions

;; Register as a creator
(define-public (register-creator (username (string-ascii 50)))
    (let
        (
            (caller tx-sender)
            (new-creator-id (+ (var-get creator-nonce) u1))
        )
        (asserts! (is-none (map-get? creators caller)) err-already-exists)
        (map-set creators caller {
            creator-id: new-creator-id,
            username: username,
            total-earnings: u0,
            content-count: u0,
            is-verified: false,
            created-at: block-height
        })
        (var-set creator-nonce new-creator-id)
        (ok new-creator-id)
    )
)

;; Register content with Creative DNA
(define-public (register-content 
    (content-hash (buff 32))
    (title (string-utf8 100))
    (content-type (string-ascii 20))
    (price uint))
    (let
        (
            (caller tx-sender)
            (new-content-id (+ (var-get content-nonce) u1))
            (creator-info (unwrap! (map-get? creators caller) err-not-found))
        )
        (map-set content new-content-id {
            creator: caller,
            content-hash: content-hash,
            title: title,
            content-type: content-type,
            price: price,
            total-revenue: u0,
            play-count: u0,
            created-at: block-height,
            is-active: true
        })
        
        ;; Update creator stats
        (map-set creators caller 
            (merge creator-info {content-count: (+ (get content-count creator-info) u1)})
        )
        
        (var-set content-nonce new-content-id)
        (ok new-content-id)
    )
)

;; Register collaborative content with royalty splits
(define-public (register-collaborative-content
    (content-hash (buff 32))
    (title (string-utf8 100))
    (content-type (string-ascii 20))
    (price uint)
    (collaborators (list 10 principal))
    (royalty-splits (list 10 uint)))
    (let
        (
            (caller tx-sender)
            (new-content-id (+ (var-get content-nonce) u1))
            (total-split (fold + royalty-splits u0))
        )
        ;; Validate that royalty splits sum to 10000 (100%)
        (asserts! (is-eq total-split basis-points) err-invalid-percentage)
        
        ;; Register the content
        (try! (register-content content-hash title content-type price))
        
        ;; Store collaboration details
        (map-set collaborations new-content-id {
            collaborators: collaborators,
            royalty-splits: royalty-splits
        })
        
        (ok new-content-id)
    )
)

;; Register derivative work
(define-public (register-derivative
    (content-hash (buff 32))
    (title (string-utf8 100))
    (content-type (string-ascii 20))
    (price uint)
    (original-content-id uint)
    (derivative-percentage uint))
    (let
        (
            (caller tx-sender)
            (original-content (unwrap! (map-get? content original-content-id) err-not-found))
        )
        ;; Validate derivative percentage (max 50%)
        (asserts! (<= derivative-percentage u5000) err-invalid-percentage)
        
        ;; Register the derivative content
        (let
            (
                (new-content-id (try! (register-content content-hash title content-type price)))
            )
            ;; Store derivative relationship
            (map-set derivatives new-content-id {
                original-content-id: original-content-id,
                derivative-percentage: derivative-percentage
            })
            (ok new-content-id)
        )
    )
)

;; Purchase/stream content
(define-public (purchase-content (content-id uint) (amount uint))
    (let
        (
            (caller tx-sender)
            (content-info (unwrap! (map-get? content content-id) err-not-found))
            (content-creator (get creator content-info))
        )
        ;; Validate content is active and amount matches price
        (asserts! (get is-active content-info) err-not-found)
        (asserts! (>= amount (get price content-info)) err-insufficient-balance)
        
        ;; Calculate platform fee
        (let
            (
                (fee (calculate-platform-fee amount))
                (net-amount (- amount fee))
            )
            ;; Transfer payment
            (try! (stx-transfer? amount caller (as-contract tx-sender)))
            
            ;; Distribute royalties
            (try! (distribute-royalties content-id net-amount))
            
            ;; Update content stats
            (map-set content content-id
                (merge content-info {
                    total-revenue: (+ (get total-revenue content-info) amount),
                    play-count: (+ (get play-count content-info) u1)
                })
            )
            
            (ok true)
        )
    )
)

;; Private function to distribute royalties
(define-private (distribute-royalties (content-id uint) (amount uint))
    (let
        (
            (content-info (unwrap! (map-get? content content-id) err-not-found))
            (collaboration-info (map-get? collaborations content-id))
            (derivative-info (map-get? derivatives content-id))
        )
        ;; Check if it's a derivative work
        (match derivative-info
            derivative-data
            (let
                (
                    (original-content (unwrap! (map-get? content (get original-content-id derivative-data)) err-not-found))
                    (original-creator (get creator original-content))
                    (original-amount (/ (* amount (get derivative-percentage derivative-data)) basis-points))
                    (remaining-amount (- amount original-amount))
                )
                ;; Pay original creator
                (try! (add-to-revenue-pool original-creator original-amount))
                
                ;; Distribute remaining to derivative creator(s)
                (match collaboration-info
                    collab-data
                    (distribute-to-collaborators (get collaborators collab-data) (get royalty-splits collab-data) remaining-amount)
                    (add-to-revenue-pool (get creator content-info) remaining-amount)
                )
            )
            ;; Not a derivative, check for collaboration
            (match collaboration-info
                collab-data
                (distribute-to-collaborators (get collaborators collab-data) (get royalty-splits collab-data) amount)
                (add-to-revenue-pool (get creator content-info) amount)
            )
        )
    )
)

;; Helper function to distribute to multiple collaborators
(define-private (distribute-to-collaborators 
    (collaborators (list 10 principal))
    (splits (list 10 uint))
    (amount uint))
    (let
        (
            (distribution (map distribute-single-collaborator 
                collaborators 
                splits 
                (list amount amount amount amount amount amount amount amount amount amount)))
        )
        (ok true)
    )
)

;; Helper to distribute to single collaborator
(define-private (distribute-single-collaborator 
    (collaborator principal)
    (split uint)
    (amount uint))
    (let
        (
            (collaborator-amount (/ (* amount split) basis-points))
        )
        (add-to-revenue-pool collaborator collaborator-amount)
    )
)

;; Add funds to revenue pool
(define-private (add-to-revenue-pool (creator-address principal) (amount uint))
    (let
        (
            (current-balance (default-to u0 (map-get? revenue-pool creator-address)))
            (creator-info (unwrap! (map-get? creators creator-address) err-not-found))
        )
        (map-set revenue-pool creator-address (+ current-balance amount))
        
        ;; Update creator total earnings
        (map-set creators creator-address
            (merge creator-info {
                total-earnings: (+ (get total-earnings creator-info) amount)
            })
        )
        (ok true)
    )
)

;; Withdraw earnings
(define-public (withdraw-earnings)
    (let
        (
            (caller tx-sender)
            (balance (default-to u0 (map-get? revenue-pool caller)))
        )
        (asserts! (> balance u0) err-insufficient-balance)
        
        ;; Reset balance
        (map-set revenue-pool caller u0)
        
        ;; Transfer funds
        (as-contract (stx-transfer? balance tx-sender caller))
    )
)

;; Update content price
(define-public (update-content-price (content-id uint) (new-price uint))
    (let
        (
            (caller tx-sender)
            (content-info (unwrap! (map-get? content content-id) err-not-found))
        )
        (asserts! (is-eq caller (get creator content-info)) err-unauthorized)
        
        (map-set content content-id
            (merge content-info {price: new-price})
        )
        (ok true)
    )
)

;; Deactivate content
(define-public (deactivate-content (content-id uint))
    (let
        (
            (caller tx-sender)
            (content-info (unwrap! (map-get? content content-id) err-not-found))
        )
        (asserts! (is-eq caller (get creator content-info)) err-unauthorized)
        
        (map-set content content-id
            (merge content-info {is-active: false})
        )
        (ok true)
    )
)

;; Verify creator (owner only)
(define-public (verify-creator (creator-address principal))
    (let
        (
            (creator-info (unwrap! (map-get? creators creator-address) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        
        (map-set creators creator-address
            (merge creator-info {is-verified: true})
        )
        (ok true)
    )
)
