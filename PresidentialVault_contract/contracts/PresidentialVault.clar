;; title: PresidentialVault
;; version: 1.0.0
;; summary: Immutable voting ledger for executive election cycles
;; description: A secure, transparent smart contract for recording presidential election votes
;;              with support for multiple election cycles and immutable vote records.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-election-not-found (err u102))
(define-constant err-election-not-active (err u103))
(define-constant err-already-voted (err u104))
(define-constant err-invalid-candidate (err u105))
(define-constant err-election-already-exists (err u106))
(define-constant err-invalid-election-period (err u107))

;; data vars
;;
(define-data-var election-counter uint u0)

;; data maps
;;

;; Election details: stores information about each election cycle
(define-map elections
    { election-id: uint }
    {
        election-name: (string-ascii 100),
        start-block: uint,
        end-block: uint,
        is-active: bool,
        created-at: uint,
        creator: principal
    }
)

;; Candidates for each election
(define-map candidates
    { election-id: uint, candidate-id: uint }
    {
        candidate-name: (string-ascii 100),
        vote-count: uint,
        registered-at: uint
    }
)

;; Track candidate count per election
(define-map candidate-counter
    { election-id: uint }
    { count: uint }
)

;; Vote records: immutable record of each vote
(define-map votes
    { election-id: uint, voter: principal }
    {
        candidate-id: uint,
        voted-at: uint,
        block-height: uint
    }
)

;; Total votes per election
(define-map election-totals
    { election-id: uint }
    { total-votes: uint }
)

;; public functions
;;

;; Create a new election cycle
(define-public (create-election (election-name (string-ascii 100)) (start-block uint) (end-block uint))
    (let
        (
            (new-election-id (+ (var-get election-counter) u1))
        )
        ;; Validate election period
        (asserts! (> end-block start-block) err-invalid-election-period)
        (asserts! (> start-block stacks-block-height) err-invalid-election-period)

        ;; Store election details
        (map-set elections
            { election-id: new-election-id }
            {
                election-name: election-name,
                start-block: start-block,
                end-block: end-block,
                is-active: true,
                created-at: stacks-block-height,
                creator: tx-sender
            }
        )

        ;; Initialize candidate counter
        (map-set candidate-counter
            { election-id: new-election-id }
            { count: u0 }
        )

        ;; Initialize election totals
        (map-set election-totals
            { election-id: new-election-id }
            { total-votes: u0 }
        )

        ;; Increment election counter
        (var-set election-counter new-election-id)

        (ok new-election-id)
    )
)

;; Register a candidate for an election
(define-public (register-candidate (election-id uint) (candidate-name (string-ascii 100)))
    (let
        (
            (election-data (unwrap! (map-get? elections { election-id: election-id }) err-election-not-found))
            (current-candidate-count (default-to { count: u0 } (map-get? candidate-counter { election-id: election-id })))
            (new-candidate-id (+ (get count current-candidate-count) u1))
        )
        ;; Verify election exists and is active
        (asserts! (get is-active election-data) err-election-not-active)

        ;; Only election creator can register candidates
        (asserts! (is-eq tx-sender (get creator election-data)) err-not-authorized)

        ;; Ensure registration happens before election starts
        (asserts! (< stacks-block-height (get start-block election-data)) err-election-not-active)

        ;; Register candidate
        (map-set candidates
            { election-id: election-id, candidate-id: new-candidate-id }
            {
                candidate-name: candidate-name,
                vote-count: u0,
                registered-at: stacks-block-height
            }
        )

        ;; Update candidate counter
        (map-set candidate-counter
            { election-id: election-id }
            { count: new-candidate-id }
        )

        (ok new-candidate-id)
    )
)

;; Cast a vote (immutable once recorded)
(define-public (cast-vote (election-id uint) (candidate-id uint))
    (let
        (
            (election-data (unwrap! (map-get? elections { election-id: election-id }) err-election-not-found))
            (candidate-data (unwrap! (map-get? candidates { election-id: election-id, candidate-id: candidate-id }) err-invalid-candidate))
        )
        ;; Verify election is active
        (asserts! (get is-active election-data) err-election-not-active)

        ;; Verify voting period
        (asserts! (>= stacks-block-height (get start-block election-data)) err-election-not-active)
        (asserts! (<= stacks-block-height (get end-block election-data)) err-election-not-active)

        ;; Verify voter hasn't already voted
        (asserts! (is-none (map-get? votes { election-id: election-id, voter: tx-sender })) err-already-voted)

        ;; Record immutable vote
        (map-set votes
            { election-id: election-id, voter: tx-sender }
            {
                candidate-id: candidate-id,
                voted-at: stacks-block-height,
                block-height: stacks-block-height
            }
        )

        ;; Update candidate vote count
        (map-set candidates
            { election-id: election-id, candidate-id: candidate-id }
            (merge candidate-data { vote-count: (+ (get vote-count candidate-data) u1) })
        )

        ;; Update election total votes
        (let
            (
                (current-totals (default-to { total-votes: u0 } (map-get? election-totals { election-id: election-id })))
            )
            (map-set election-totals
                { election-id: election-id }
                { total-votes: (+ (get total-votes current-totals) u1) }
            )
        )

        (ok true)
    )
)

;; Close an election (only by contract owner or election creator)
(define-public (close-election (election-id uint))
    (let
        (
            (election-data (unwrap! (map-get? elections { election-id: election-id }) err-election-not-found))
        )
        ;; Only contract owner or election creator can close
        (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get creator election-data))) err-not-authorized)

        ;; Update election status
        (map-set elections
            { election-id: election-id }
            (merge election-data { is-active: false })
        )

        (ok true)
    )
)

;; read only functions
;;

;; Get election details
(define-read-only (get-election (election-id uint))
    (ok (map-get? elections { election-id: election-id }))
)

;; Get candidate information
(define-read-only (get-candidate (election-id uint) (candidate-id uint))
    (ok (map-get? candidates { election-id: election-id, candidate-id: candidate-id }))
)

;; Get vote record for a specific voter
(define-read-only (get-vote (election-id uint) (voter principal))
    (ok (map-get? votes { election-id: election-id, voter: voter }))
)

;; Check if a voter has voted in an election
(define-read-only (has-voted (election-id uint) (voter principal))
    (ok (is-some (map-get? votes { election-id: election-id, voter: voter })))
)

;; Get total votes for an election
(define-read-only (get-election-totals (election-id uint))
    (ok (map-get? election-totals { election-id: election-id }))
)

;; Get total number of candidates for an election
(define-read-only (get-candidate-count (election-id uint))
    (ok (map-get? candidate-counter { election-id: election-id }))
)

;; Get current election counter
(define-read-only (get-election-counter)
    (ok (var-get election-counter))
)

;; Get contract owner
(define-read-only (get-contract-owner)
    (ok contract-owner)
)

;; Check if election is currently active for voting
(define-read-only (is-election-voting-active (election-id uint))
    (match (map-get? elections { election-id: election-id })
        election-data
            (ok (and
                (get is-active election-data)
                (>= stacks-block-height (get start-block election-data))
                (<= stacks-block-height (get end-block election-data))
            ))
        (ok false)
    )
)

;; private functions
;;
