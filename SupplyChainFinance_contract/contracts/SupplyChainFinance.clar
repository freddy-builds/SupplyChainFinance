;; title: SupplyChainFinance
;; version: 1.0.0
;; summary: Multi-signature wallet for supply chain funding
;; description: A smart contract that requires both supplier and buyer approval for fund transfers

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-SIGNED (err u101))
(define-constant ERR-INVALID-TRANSACTION (err u102))
(define-constant ERR-INSUFFICIENT-FUNDS (err u103))
(define-constant ERR-ALREADY-EXECUTED (err u104))
(define-constant ERR-NOT-ENOUGH-SIGNATURES (err u105))
(define-constant ERR-INVALID-AMOUNT (err u106))
(define-constant ERR-INVALID-RECIPIENT (err u107))

;; Data variables
(define-data-var transaction-nonce uint u0)

;; Data maps
;; Map to store authorized suppliers and buyers
(define-map suppliers principal bool)
(define-map buyers principal bool)

;; Map to store transaction details
(define-map transactions
    uint
    {
        recipient: principal,
        amount: uint,
        description: (string-ascii 256),
        supplier-signed: bool,
        buyer-signed: bool,
        executed: bool,
        created-by: principal,
        created-at: uint
    }
)

;; Map to track who signed which transaction
(define-map transaction-signatures
    {tx-id: uint, signer: principal}
    bool
)

;; Public functions

;; Initialize the contract with a supplier and buyer
(define-public (initialize (supplier principal) (buyer principal))
    (begin
        ;; Only allow initialization if no suppliers or buyers exist yet
        (asserts! (is-none (map-get? suppliers tx-sender)) ERR-NOT-AUTHORIZED)
        (asserts! (is-none (map-get? buyers tx-sender)) ERR-NOT-AUTHORIZED)

        ;; Set the supplier and buyer
        (map-set suppliers supplier true)
        (map-set buyers buyer true)
        (ok true)
    )
)

;; Add a new supplier (can only be called by existing supplier or buyer)
(define-public (add-supplier (new-supplier principal))
    (begin
        (asserts! (or (is-supplier tx-sender) (is-buyer tx-sender)) ERR-NOT-AUTHORIZED)
        (map-set suppliers new-supplier true)
        (ok true)
    )
)

;; Add a new buyer (can only be called by existing supplier or buyer)
(define-public (add-buyer (new-buyer principal))
    (begin
        (asserts! (or (is-supplier tx-sender) (is-buyer tx-sender)) ERR-NOT-AUTHORIZED)
        (map-set buyers new-buyer true)
        (ok true)
    )
)

;; Remove a supplier (can only be called by existing supplier or buyer)
(define-public (remove-supplier (supplier principal))
    (begin
        (asserts! (or (is-supplier tx-sender) (is-buyer tx-sender)) ERR-NOT-AUTHORIZED)
        (map-delete suppliers supplier)
        (ok true)
    )
)

;; Remove a buyer (can only be called by existing supplier or buyer)
(define-public (remove-buyer (buyer principal))
    (begin
        (asserts! (or (is-supplier tx-sender) (is-buyer tx-sender)) ERR-NOT-AUTHORIZED)
        (map-delete buyers buyer)
        (ok true)
    )
)

;; Deposit STX into the contract
(define-public (deposit (amount uint))
    (begin
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (ok true)
    )
)

;; Create a new transaction proposal
(define-public (propose-transaction (recipient principal) (amount uint) (description (string-ascii 256)))
    (let
        (
            (tx-id (var-get transaction-nonce))
            (is-sender-supplier (is-supplier tx-sender))
            (is-sender-buyer (is-buyer tx-sender))
        )
        ;; Only suppliers or buyers can propose transactions
        (asserts! (or is-sender-supplier is-sender-buyer) ERR-NOT-AUTHORIZED)

        ;; Validate inputs
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (not (is-eq recipient (as-contract tx-sender))) ERR-INVALID-RECIPIENT)

        ;; Create the transaction with the creator's signature
        (map-set transactions tx-id {
            recipient: recipient,
            amount: amount,
            description: description,
            supplier-signed: is-sender-supplier,
            buyer-signed: is-sender-buyer,
            executed: false,
            created-by: tx-sender,
            created-at: block-height
        })

        ;; Mark that the creator has signed
        (map-set transaction-signatures {tx-id: tx-id, signer: tx-sender} true)

        ;; Increment nonce
        (var-set transaction-nonce (+ tx-id u1))

        (ok tx-id)
    )
)

;; Sign a transaction (supplier or buyer approval)
(define-public (sign-transaction (tx-id uint))
    (let
        (
            (tx (unwrap! (map-get? transactions tx-id) ERR-INVALID-TRANSACTION))
            (is-sender-supplier (is-supplier tx-sender))
            (is-sender-buyer (is-buyer tx-sender))
            (already-signed (default-to false (map-get? transaction-signatures {tx-id: tx-id, signer: tx-sender})))
        )
        ;; Only suppliers or buyers can sign
        (asserts! (or is-sender-supplier is-sender-buyer) ERR-NOT-AUTHORIZED)

        ;; Transaction must not be executed yet
        (asserts! (not (get executed tx)) ERR-ALREADY-EXECUTED)

        ;; Signer must not have already signed
        (asserts! (not already-signed) ERR-ALREADY-SIGNED)

        ;; Update transaction with new signature
        (map-set transactions tx-id (merge tx {
            supplier-signed: (or (get supplier-signed tx) is-sender-supplier),
            buyer-signed: (or (get buyer-signed tx) is-sender-buyer)
        }))

        ;; Record the signature
        (map-set transaction-signatures {tx-id: tx-id, signer: tx-sender} true)

        (ok true)
    )
)

;; Execute a transaction after it has been signed by both supplier and buyer
(define-public (execute-transaction (tx-id uint))
    (let
        (
            (tx (unwrap! (map-get? transactions tx-id) ERR-INVALID-TRANSACTION))
        )
        ;; Transaction must not be executed yet
        (asserts! (not (get executed tx)) ERR-ALREADY-EXECUTED)

        ;; Must have both signatures
        (asserts! (get supplier-signed tx) ERR-NOT-ENOUGH-SIGNATURES)
        (asserts! (get buyer-signed tx) ERR-NOT-ENOUGH-SIGNATURES)

        ;; Execute the transfer
        (try! (as-contract (stx-transfer? (get amount tx) tx-sender (get recipient tx))))

        ;; Mark as executed
        (map-set transactions tx-id (merge tx {executed: true}))

        (ok true)
    )
)

;; Read-only functions

;; Check if an address is a supplier
(define-read-only (is-supplier (address principal))
    (default-to false (map-get? suppliers address))
)

;; Check if an address is a buyer
(define-read-only (is-buyer (address principal))
    (default-to false (map-get? buyers address))
)

;; Get transaction details
(define-read-only (get-transaction (tx-id uint))
    (map-get? transactions tx-id)
)

;; Get current transaction nonce
(define-read-only (get-transaction-nonce)
    (ok (var-get transaction-nonce))
)

;; Check if a specific user has signed a transaction
(define-read-only (has-signed (tx-id uint) (signer principal))
    (default-to false (map-get? transaction-signatures {tx-id: tx-id, signer: signer}))
)

;; Get contract balance
(define-read-only (get-balance)
    (ok (stx-get-balance (as-contract tx-sender)))
)
