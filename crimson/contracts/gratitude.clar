;; Crimson Gratitude Smart Contract
;; A decentralized system for tracking vital fluid contributions and honoring contributors

;; Constants
(define-constant administrator tx-sender)
(define-constant err-admin-only (err u100))
(define-constant err-record-missing (err u101))
(define-constant err-duplicate-entry (err u102))
(define-constant err-quantity-invalid (err u103))
(define-constant err-funds-lacking (err u104))
(define-constant err-access-denied (err u105))
(define-constant err-category-invalid (err u106))
(define-constant err-interval-violation (err u107))

;; Fluid category constants
(define-constant category-alpha-plus u1)
(define-constant category-alpha-minus u2)
(define-constant category-beta-plus u3)
(define-constant category-beta-minus u4)
(define-constant category-fusion-plus u5)
(define-constant category-fusion-minus u6)
(define-constant category-origin-plus u7)
(define-constant category-origin-minus u8)

;; Gratitude amounts (in microSTX)
(define-constant standard-gratitude u1000000)
(define-constant scarce-category-bonus u500000)
(define-constant minimum-contribution-gap u5184000) ;; ~60 days in blocks

;; Data Variables
(define-data-var cumulative-contributions uint u0)
(define-data-var cumulative-gratitude-dispensed uint u0)
(define-data-var protocol-suspended bool false)

;; Data Maps
(define-map contributors
    principal
    {
        fluid-category: uint,
        lifetime-contributions: uint,
        preceding-contribution-block: uint,
        accrued-gratitude: uint,
        authenticated: bool
    }
)

(define-map contributions
    uint
    {
        benefactor: principal,
        fluid-category: uint,
        contribution-timestamp: uint,
        gratitude-quantity: uint,
        facility: (string-ascii 100)
    }
)

(define-map reserve-vault
    uint
    uint
)

(define-map sanctioned-facilities
    principal
    bool
)

;; Read-only functions
(define-read-only (fetch-contributor-profile (benefactor principal))
    (ok (map-get? contributors benefactor))
)

(define-read-only (fetch-contribution-record (contribution-ref uint))
    (ok (map-get? contributions contribution-ref))
)

(define-read-only (fetch-reserve-level (fluid-category uint))
    (ok (default-to u0 (map-get? reserve-vault fluid-category)))
)

(define-read-only (fetch-cumulative-contributions)
    (ok (var-get cumulative-contributions))
)

(define-read-only (fetch-cumulative-gratitude)
    (ok (var-get cumulative-gratitude-dispensed))
)

(define-read-only (check-facility-sanctioned (facility principal))
    (ok (default-to false (map-get? sanctioned-facilities facility)))
)

(define-read-only (check-protocol-suspended)
    (ok (var-get protocol-suspended))
)

(define-read-only (compute-gratitude (fluid-category uint))
    (let ((is-scarce (or (is-eq fluid-category category-fusion-minus) (is-eq fluid-category category-origin-minus))))
        (ok (if is-scarce (+ standard-gratitude scarce-category-bonus) standard-gratitude))
    )
)

(define-read-only (eligible-to-contribute (benefactor principal))
    (match (map-get? contributors benefactor)
        contributor-profile
            (ok (>= (- block-height (get preceding-contribution-block contributor-profile)) minimum-contribution-gap))
        (ok true)
    )
)

;; Private functions
(define-private (validate-fluid-category (fluid-category uint))
    (and (>= fluid-category u1) (<= fluid-category u8))
)

(define-private (is-administrator)
    (is-eq tx-sender administrator)
)

;; Public functions
(define-public (enroll-contributor (fluid-category uint))
    (begin
        (asserts! (not (var-get protocol-suspended)) err-access-denied)
        (asserts! (validate-fluid-category fluid-category) err-category-invalid)
        (asserts! (is-none (map-get? contributors tx-sender)) err-duplicate-entry)
        (ok (map-set contributors tx-sender {
            fluid-category: fluid-category,
            lifetime-contributions: u0,
            preceding-contribution-block: u0,
            accrued-gratitude: u0,
            authenticated: false
        }))
    )
)

(define-public (log-contribution (benefactor principal) (facility (string-ascii 100)))
    (let (
        (contribution-ref (+ (var-get cumulative-contributions) u1))
        (contributor-profile (unwrap! (map-get? contributors benefactor) err-record-missing))
        (fluid-category (get fluid-category contributor-profile))
        (gratitude-amount (unwrap-panic (compute-gratitude fluid-category)))
        (current-reserve (default-to u0 (map-get? reserve-vault fluid-category)))
    )
        (asserts! (not (var-get protocol-suspended)) err-access-denied)
        (asserts! (default-to false (map-get? sanctioned-facilities tx-sender)) err-access-denied)
        (asserts! (get authenticated contributor-profile) err-access-denied)
        (asserts! (>= (- block-height (get preceding-contribution-block contributor-profile)) minimum-contribution-gap) err-interval-violation)
        
        (map-set contributions contribution-ref {
            benefactor: benefactor,
            fluid-category: fluid-category,
            contribution-timestamp: block-height,
            gratitude-quantity: gratitude-amount,
            facility: facility
        })
        
        (map-set contributors benefactor (merge contributor-profile {
            lifetime-contributions: (+ (get lifetime-contributions contributor-profile) u1),
            preceding-contribution-block: block-height,
            accrued-gratitude: (+ (get accrued-gratitude contributor-profile) gratitude-amount)
        }))
        
        (map-set reserve-vault fluid-category (+ current-reserve u1))
        (var-set cumulative-contributions contribution-ref)
        (var-set cumulative-gratitude-dispensed (+ (var-get cumulative-gratitude-dispensed) gratitude-amount))
        
        (ok contribution-ref)
    )
)

(define-public (withdraw-gratitude)
    (let (
        (contributor-profile (unwrap! (map-get? contributors tx-sender) err-record-missing))
        (gratitude-amount (get accrued-gratitude contributor-profile))
    )
        (asserts! (not (var-get protocol-suspended)) err-access-denied)
        (asserts! (> gratitude-amount u0) err-funds-lacking)
        
        (try! (as-contract (stx-transfer? gratitude-amount tx-sender tx-sender)))
        
        (map-set contributors tx-sender (merge contributor-profile {accrued-gratitude: u0}))
        (ok gratitude-amount)
    )
)

(define-public (authenticate-contributor (benefactor principal))
    (let ((contributor-profile (unwrap! (map-get? contributors benefactor) err-record-missing)))
        (asserts! (is-administrator) err-admin-only)
        (ok (map-set contributors benefactor (merge contributor-profile {authenticated: true})))
    )
)

(define-public (sanction-facility (facility principal))
    (begin
        (asserts! (is-administrator) err-admin-only)
        (ok (map-set sanctioned-facilities facility true))
    )
)

(define-public (revoke-facility-sanction (facility principal))
    (begin
        (asserts! (is-administrator) err-admin-only)
        (ok (map-set sanctioned-facilities facility false))
    )
)

(define-public (dispense-reserve-unit (fluid-category uint))
    (let ((current-reserve (default-to u0 (map-get? reserve-vault fluid-category))))
        (asserts! (default-to false (map-get? sanctioned-facilities tx-sender)) err-access-denied)
        (asserts! (> current-reserve u0) err-funds-lacking)
        (ok (map-set reserve-vault fluid-category (- current-reserve u1)))
    )
)

(define-public (toggle-protocol-suspension)
    (begin
        (asserts! (is-administrator) err-admin-only)
        (ok (var-set protocol-suspended (not (var-get protocol-suspended))))
    )
)

(define-public (modify-contributor-category (new-fluid-category uint))
    (let ((contributor-profile (unwrap! (map-get? contributors tx-sender) err-record-missing)))
        (asserts! (validate-fluid-category new-fluid-category) err-category-invalid)
        (ok (map-set contributors tx-sender (merge contributor-profile {fluid-category: new-fluid-category})))
    )
)

(define-public (provision-protocol (amount uint))
    (begin
        (asserts! (> amount u0) err-quantity-invalid)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (ok true)
    )
)