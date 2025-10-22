;; Contract: water-rights-market
;;
;; Description: This contract establishes a fungible token representing water rights,
;; allowing a governing water authority to issue credits to stakeholders like farms
;; or industrial users. The core feature is the ability for users to report their
;; water consumption, which in turn burns their token balance. This creates a
;; transparent, auditable, and enforceable system for managing water quotas and
;; facilitates a potential secondary market for these rights.

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Constants, Variables, and Errors
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INSUFFICIENT_BALANCE (err u101))
(define-constant ERR_ZERO_AMOUNT_NOT_ALLOWED (err u102))
(define-constant ERR_INVALID_RECIPIENT (err u103))

;; --- Fungible Token Definition ---
;; Each token represents one cubic meter of water allocation.
(define-fungible-token water-credits)

;; --- Data Variables ---
(define-data-var water-authority principal CONTRACT_OWNER)
(define-data-var usage-log-nonce uint u0)

;; --- Data Maps ---
;; Logs every instance of water usage for auditing purposes.
(define-map usage-logs uint {
  user: principal,
  volume-cubic-meters: uint,
  notes: (string-utf8 256)
})

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Administrative Functions
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; @desc Sets the governing water authority.
;; @param new-authority: The principal of the new authority.
;; @returns (response bool uint)
(define-public (set-water-authority (new-authority principal))
  (begin
    (asserts! (is-eq tx-sender (var-get water-authority)) ERR_UNAUTHORIZED)
    (asserts! (not (is-eq new-authority CONTRACT_OWNER)) ERR_INVALID_RECIPIENT)
    (var-set water-authority new-authority)
    (ok true)
  )
)

;; @desc Issues new water credits to a specified user.
;; This function can only be called by the water authority.
;; @param amount: The number of credits to issue.
;; @param recipient: The principal to receive the credits.
;; @returns (response bool uint)
(define-public (issue-water-credits (amount uint) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender (var-get water-authority)) ERR_UNAUTHORIZED)
    (asserts! (> amount u0) ERR_ZERO_AMOUNT_NOT_ALLOWED)
    (ft-mint? water-credits amount recipient)
  )
)

;; @desc Revokes and burns water credits from a specified user.
;; Can be used for regulatory clawbacks or corrections.
;; @param amount: The number of credits to revoke.
;; @param target-user: The principal from whom to revoke credits.
;; @returns (response bool uint)
(define-public (revoke-water-credits (amount uint) (target-user principal))
  (begin
    (asserts! (is-eq tx-sender (var-get water-authority)) ERR_UNAUTHORIZED)
    (asserts! (> amount u0) ERR_ZERO_AMOUNT_NOT_ALLOWED)
    (ft-burn? water-credits amount target-user)
  )
)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Core Usage and Transfer Functions
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; @desc Allows a credit holder to log their water usage.
;; This is the primary function for users. It atomically burns the specified
;; amount of their water credits and creates an immutable log entry.
;; @param volume-used: The volume of water used, in cubic meters.
;; @param usage-notes: A memo for the transaction, e.g., "Q3 Irrigation".
;; @returns (response uint uint) The new usage log ID.
(define-public (log-water-usage (volume-used uint) (usage-notes (string-utf8 256)))
  (let ((log-id (+ (var-get usage-log-nonce) u1)))
    ;; --- Validation ---
    (asserts! (> volume-used u0) ERR_ZERO_AMOUNT_NOT_ALLOWED)

    ;; --- Burn tokens first ---
    (try! (ft-burn? water-credits volume-used tx-sender))

    ;; --- Create log entry ---
    (map-set usage-logs log-id {
      user: tx-sender,
      volume-cubic-meters: volume-used,
      notes: usage-notes
    })

    ;; --- Update nonce ---
    (var-set usage-log-nonce log-id)
    (ok log-id)
  )
)

;; @desc Standard fungible token transfer function.
;; Allows for the trading of water credits on a secondary market.
;; @param amount: The number of credits to transfer.
;; @param sender: The current owner.
;; @param recipient: The new owner.
;; @param memo: An optional memo for the transfer.
;; @returns (response bool uint)
(define-public (transfer-credits (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
  (begin
    (asserts! (is-eq tx-sender sender) ERR_UNAUTHORIZED)
    (asserts! (> amount u0) ERR_ZERO_AMOUNT_NOT_ALLOWED)
    (asserts! (not (is-eq sender recipient)) ERR_INVALID_RECIPIENT)
    (ft-transfer? water-credits amount sender recipient)
  )
)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; Read-Only Functions
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; @desc Gets the total supply of water credits in circulation.
;; @returns (response uint uint)
(define-read-only (get-total-supply)
  (ok (ft-get-supply water-credits))
)

;; @desc Gets the water credit balance of a specific principal.
;; @param who: The principal to query.
;; @returns (response uint uint)
(define-read-only (get-balance (who principal))
  (ok (ft-get-balance water-credits who))
)

;; @desc Gets the details of a specific usage log entry.
;; @param log-id: The ID of the log entry.
;; @returns (response (optional {user: principal, volume-cubic-meters: uint, notes: (string-utf8 256)}) uint)
(define-read-only (get-usage-log (log-id uint))
  (ok (map-get? usage-logs log-id))
)

;; @desc Gets the current water authority.
;; @returns (response principal uint)
(define-read-only (get-water-authority)
  (ok (var-get water-authority))
)

;; @desc Gets the current usage log nonce (total number of logs).
;; @returns (response uint uint)
(define-read-only (get-usage-log-count)
  (ok (var-get usage-log-nonce))
)

;; @desc Gets the token name (SIP-010 trait).
;; @returns (response (string-ascii 32) uint)
(define-read-only (get-name)
  (ok "Water Credits")
)

;; @desc Gets the token symbol (SIP-010 trait).
;; @returns (response (string-ascii 10) uint)
(define-read-only (get-symbol)
  (ok "WTR")
)

;; @desc Gets the token decimals (SIP-010 trait).
;; @returns (response uint uint)
(define-read-only (get-decimals)
  (ok u6)
)

;; @desc Gets the token URI for metadata (SIP-010 trait).
;; @returns (response (optional (string-utf8 256)) uint)
(define-read-only (get-token-uri)
  (ok (some u"ipfs://bafkreih24.../metadata.json"))
)