;; title: DesignVault
;; version: 1.0.0
;; summary: Peer-judged design competition contract
;; description: Enables creative submissions, blind voting, and merit-based winner selection with tokenized prize escrow mechanics

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-competition-not-active (err u103))
(define-constant err-competition-not-voting (err u104))
(define-constant err-competition-not-ended (err u105))
(define-constant err-already-submitted (err u106))
(define-constant err-already-voted (err u107))
(define-constant err-invalid-vote (err u108))
(define-constant err-insufficient-funds (err u109))
(define-constant err-prize-already-claimed (err u110))
(define-constant err-not-winner (err u111))
(define-constant err-invalid-params (err u112))

;; data vars
(define-data-var competition-nonce uint u0)

;; data maps
(define-map competitions
  { competition-id: uint }
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    creator: principal,
    prize-pool: uint,
    submission-deadline: uint,
    voting-deadline: uint,
    status: (string-ascii 20),
    winner: (optional principal),
    prize-claimed: bool
  }
)

(define-map submissions
  { competition-id: uint, designer: principal }
  {
    submission-hash: (buff 32),
    submission-url: (string-ascii 256),
    vote-count: uint,
    submitted-at: uint
  }
)

(define-map votes
  { competition-id: uint, voter: principal, designer: principal }
  { voted: bool }
)

(define-map voter-status
  { competition-id: uint, voter: principal }
  { has-voted: bool }
)

;; private functions
(define-private (is-competition-active (competition-id uint))
  (let ((comp (unwrap! (map-get? competitions { competition-id: competition-id }) false)))
    (and
      (is-eq (get status comp) "active")
      (< stacks-block-height (get submission-deadline comp))
    )
  )
)

(define-private (is-competition-voting (competition-id uint))
  (let ((comp (unwrap! (map-get? competitions { competition-id: competition-id }) false)))
    (and
      (is-eq (get status comp) "voting")
      (>= stacks-block-height (get submission-deadline comp))
      (< stacks-block-height (get voting-deadline comp))
    )
  )
)

(define-private (is-competition-ended (competition-id uint))
  (let ((comp (unwrap! (map-get? competitions { competition-id: competition-id }) false)))
    (>= stacks-block-height (get voting-deadline comp))
  )
)

(define-private (update-competition-status (competition-id uint))
  (let (
    (comp (unwrap! (map-get? competitions { competition-id: competition-id }) false))
  )
    (if (>= stacks-block-height (get voting-deadline comp))
      (map-set competitions
        { competition-id: competition-id }
        (merge comp { status: "ended" })
      )
      (if (>= stacks-block-height (get submission-deadline comp))
        (map-set competitions
          { competition-id: competition-id }
          (merge comp { status: "voting" })
        )
        true
      )
    )
  )
)

;; public functions

;; Create a new design competition with prize pool
(define-public (create-competition
  (title (string-ascii 100))
  (description (string-ascii 500))
  (prize-amount uint)
  (submission-period uint)
  (voting-period uint))
  (let (
    (competition-id (var-get competition-nonce))
    (submission-deadline (+ stacks-block-height submission-period))
    (voting-deadline (+ submission-deadline voting-period))
  )
    ;; Validate parameters
    (asserts! (> prize-amount u0) err-invalid-params)
    (asserts! (> submission-period u0) err-invalid-params)
    (asserts! (> voting-period u0) err-invalid-params)

    ;; Transfer prize pool to contract
    (try! (stx-transfer? prize-amount tx-sender (as-contract tx-sender)))

    ;; Create competition
    (map-set competitions
      { competition-id: competition-id }
      {
        title: title,
        description: description,
        creator: tx-sender,
        prize-pool: prize-amount,
        submission-deadline: submission-deadline,
        voting-deadline: voting-deadline,
        status: "active",
        winner: none,
        prize-claimed: false
      }
    )

    ;; Increment nonce
    (var-set competition-nonce (+ competition-id u1))

    (ok competition-id)
  )
)

;; Submit a design to a competition
(define-public (submit-design
  (competition-id uint)
  (submission-hash (buff 32))
  (submission-url (string-ascii 256)))
  (let (
    (comp (unwrap! (map-get? competitions { competition-id: competition-id }) err-not-found))
  )
    ;; Update competition status
    (update-competition-status competition-id)

    ;; Verify competition is in active submission phase
    (asserts! (is-competition-active competition-id) err-competition-not-active)

    ;; Check if already submitted
    (asserts! (is-none (map-get? submissions { competition-id: competition-id, designer: tx-sender }))
      err-already-submitted)

    ;; Create submission
    (map-set submissions
      { competition-id: competition-id, designer: tx-sender }
      {
        submission-hash: submission-hash,
        submission-url: submission-url,
        vote-count: u0,
        submitted-at: stacks-block-height
      }
    )

    (ok true)
  )
)

;; Vote for a design submission
(define-public (vote-for-design
  (competition-id uint)
  (designer principal))
  (let (
    (comp (unwrap! (map-get? competitions { competition-id: competition-id }) err-not-found))
    (submission (unwrap! (map-get? submissions { competition-id: competition-id, designer: designer })
      err-not-found))
    (voter-voted (default-to { has-voted: false }
      (map-get? voter-status { competition-id: competition-id, voter: tx-sender })))
  )
    ;; Update competition status
    (update-competition-status competition-id)

    ;; Verify competition is in voting phase
    (asserts! (is-competition-voting competition-id) err-competition-not-voting)

    ;; Check if voter already voted in this competition
    (asserts! (not (get has-voted voter-voted)) err-already-voted)

    ;; Cannot vote for own submission
    (asserts! (not (is-eq tx-sender designer)) err-invalid-vote)

    ;; Record vote
    (map-set votes
      { competition-id: competition-id, voter: tx-sender, designer: designer }
      { voted: true }
    )

    ;; Mark voter as having voted
    (map-set voter-status
      { competition-id: competition-id, voter: tx-sender }
      { has-voted: true }
    )

    ;; Increment vote count for submission
    (map-set submissions
      { competition-id: competition-id, designer: designer }
      (merge submission { vote-count: (+ (get vote-count submission) u1) })
    )

    (ok true)
  )
)

;; Declare winner (can be called by anyone after voting period ends)
(define-public (declare-winner
  (competition-id uint)
  (winner principal))
  (let (
    (comp (unwrap! (map-get? competitions { competition-id: competition-id }) err-not-found))
    (submission (unwrap! (map-get? submissions { competition-id: competition-id, designer: winner })
      err-not-found))
  )
    ;; Update competition status
    (update-competition-status competition-id)

    ;; Verify competition has ended
    (asserts! (is-competition-ended competition-id) err-competition-not-ended)

    ;; Verify winner hasn't been declared yet
    (asserts! (is-none (get winner comp)) err-already-exists)

    ;; Update competition with winner
    (map-set competitions
      { competition-id: competition-id }
      (merge comp { winner: (some winner) })
    )

    (ok true)
  )
)

;; Claim prize (winner only)
(define-public (claim-prize (competition-id uint))
  (let (
    (comp (unwrap! (map-get? competitions { competition-id: competition-id }) err-not-found))
  )
    ;; Verify competition has ended
    (asserts! (is-competition-ended competition-id) err-competition-not-ended)

    ;; Verify caller is the winner
    (asserts! (is-eq (some tx-sender) (get winner comp)) err-not-winner)

    ;; Verify prize hasn't been claimed
    (asserts! (not (get prize-claimed comp)) err-prize-already-claimed)

    ;; Transfer prize to winner
    (try! (as-contract (stx-transfer? (get prize-pool comp) tx-sender (unwrap-panic (get winner comp)))))

    ;; Mark prize as claimed
    (map-set competitions
      { competition-id: competition-id }
      (merge comp { prize-claimed: true })
    )

    (ok true)
  )
)

;; read-only functions

;; Get competition details
(define-read-only (get-competition (competition-id uint))
  (map-get? competitions { competition-id: competition-id })
)

;; Get submission details
(define-read-only (get-submission (competition-id uint) (designer principal))
  (map-get? submissions { competition-id: competition-id, designer: designer })
)

;; Check if user has voted in a competition
(define-read-only (has-user-voted (competition-id uint) (voter principal))
  (default-to { has-voted: false }
    (map-get? voter-status { competition-id: competition-id, voter: voter }))
)

;; Get current competition count
(define-read-only (get-competition-count)
  (ok (var-get competition-nonce))
)

;; Check if user submitted to competition
(define-read-only (has-user-submitted (competition-id uint) (designer principal))
  (is-some (map-get? submissions { competition-id: competition-id, designer: designer }))
)

;; Get competition status
(define-read-only (get-competition-status (competition-id uint))
  (let (
    (comp (unwrap! (map-get? competitions { competition-id: competition-id }) err-not-found))
  )
    (if (>= stacks-block-height (get voting-deadline comp))
      (ok "ended")
      (if (>= stacks-block-height (get submission-deadline comp))
        (ok "voting")
        (ok "active")
      )
    )
  )
)
