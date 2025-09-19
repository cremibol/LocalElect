
;; title: LocalElect
;; version: 1.0.0
;; summary: A transparent voting system for mayoral campaigns and municipal referendum processes
;; description: This contract enables secure, transparent voting for local elections and referendums

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_ELECTION_NOT_FOUND (err u101))
(define-constant ERR_ELECTION_NOT_ACTIVE (err u102))
(define-constant ERR_ALREADY_VOTED (err u103))
(define-constant ERR_INVALID_CANDIDATE (err u104))
(define-constant ERR_ELECTION_ENDED (err u105))
(define-constant ERR_ELECTION_NOT_ENDED (err u106))

;; data vars
(define-data-var election-counter uint u0)

;; data maps
;; Election structure
(define-map elections
  { election-id: uint }
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    election-type: (string-ascii 20), ;; "mayoral" or "referendum"
    start-block: uint,
    end-block: uint,
    is-active: bool,
    total-votes: uint,
    creator: principal
  }
)

;; Candidates for mayoral elections
(define-map candidates
  { election-id: uint, candidate-id: uint }
  {
    name: (string-ascii 50),
    description: (string-ascii 200),
    vote-count: uint
  }
)

;; Referendum options (Yes/No)
(define-map referendum-votes
  { election-id: uint }
  {
    yes-votes: uint,
    no-votes: uint
  }
)

;; Track voters to prevent double voting
(define-map voters
  { election-id: uint, voter: principal }
  { has-voted: bool, vote-choice: uint }
)

;; Track candidate count per election
(define-map election-candidate-count
  { election-id: uint }
  { count: uint }
)

;; public functions

;; Create a new mayoral election
(define-public (create-mayoral-election (title (string-ascii 100)) (description (string-ascii 500)) (duration-blocks uint))
  (let
    (
      (new-election-id (+ (var-get election-counter) u1))
      (start-block block-height)
      (end-block (+ block-height duration-blocks))
    )
    (begin
      ;; Create election
      (map-set elections
        { election-id: new-election-id }
        {
          title: title,
          description: description,
          election-type: "mayoral",
          start-block: start-block,
          end-block: end-block,
          is-active: true,
          total-votes: u0,
          creator: tx-sender
        }
      )
      ;; Initialize candidate count
      (map-set election-candidate-count
        { election-id: new-election-id }
        { count: u0 }
      )
      ;; Update counter
      (var-set election-counter new-election-id)
      (ok new-election-id)
    )
  )
)

;; Create a new referendum
(define-public (create-referendum (title (string-ascii 100)) (description (string-ascii 500)) (duration-blocks uint))
  (let
    (
      (new-election-id (+ (var-get election-counter) u1))
      (start-block block-height)
      (end-block (+ block-height duration-blocks))
    )
    (begin
      ;; Create election
      (map-set elections
        { election-id: new-election-id }
        {
          title: title,
          description: description,
          election-type: "referendum",
          start-block: start-block,
          end-block: end-block,
          is-active: true,
          total-votes: u0,
          creator: tx-sender
        }
      )
      ;; Initialize referendum votes
      (map-set referendum-votes
        { election-id: new-election-id }
        { yes-votes: u0, no-votes: u0 }
      )
      ;; Update counter
      (var-set election-counter new-election-id)
      (ok new-election-id)
    )
  )
)

;; Add candidate to mayoral election
(define-public (add-candidate (election-id uint) (name (string-ascii 50)) (description (string-ascii 200)))
  (let
    (
      (election (unwrap! (map-get? elections { election-id: election-id }) ERR_ELECTION_NOT_FOUND))
      (current-count (default-to { count: u0 } (map-get? election-candidate-count { election-id: election-id })))
      (new-candidate-id (+ (get count current-count) u1))
    )
    (begin
      ;; Verify election exists and is mayoral
      (asserts! (is-eq (get election-type election) "mayoral") ERR_UNAUTHORIZED)
      ;; Verify election is still active
      (asserts! (get is-active election) ERR_ELECTION_NOT_ACTIVE)
      ;; Verify election hasn't ended
      (asserts! (< block-height (get end-block election)) ERR_ELECTION_ENDED)
      ;; Add candidate
      (map-set candidates
        { election-id: election-id, candidate-id: new-candidate-id }
        {
          name: name,
          description: description,
          vote-count: u0
        }
      )
      ;; Update candidate count
      (map-set election-candidate-count
        { election-id: election-id }
        { count: new-candidate-id }
      )
      (ok new-candidate-id)
    )
  )
)

;; Vote for a candidate in mayoral election
(define-public (vote-candidate (election-id uint) (candidate-id uint))
  (let
    (
      (election (unwrap! (map-get? elections { election-id: election-id }) ERR_ELECTION_NOT_FOUND))
      (candidate (unwrap! (map-get? candidates { election-id: election-id, candidate-id: candidate-id }) ERR_INVALID_CANDIDATE))
      (voter-record (map-get? voters { election-id: election-id, voter: tx-sender }))
    )
    (begin
      ;; Verify election is active and ongoing
      (asserts! (get is-active election) ERR_ELECTION_NOT_ACTIVE)
      (asserts! (>= block-height (get start-block election)) ERR_ELECTION_NOT_ACTIVE)
      (asserts! (< block-height (get end-block election)) ERR_ELECTION_ENDED)
      ;; Verify voter hasn't voted yet
      (asserts! (is-none voter-record) ERR_ALREADY_VOTED)
      ;; Verify it's a mayoral election
      (asserts! (is-eq (get election-type election) "mayoral") ERR_UNAUTHORIZED)

      ;; Record vote
      (map-set voters
        { election-id: election-id, voter: tx-sender }
        { has-voted: true, vote-choice: candidate-id }
      )
      ;; Update candidate vote count
      (map-set candidates
        { election-id: election-id, candidate-id: candidate-id }
        {
          name: (get name candidate),
          description: (get description candidate),
          vote-count: (+ (get vote-count candidate) u1)
        }
      )
      ;; Update total votes
      (map-set elections
        { election-id: election-id }
        (merge election { total-votes: (+ (get total-votes election) u1) })
      )
      (ok true)
    )
  )
)

;; Vote on referendum (true for yes, false for no)
(define-public (vote-referendum (election-id uint) (vote-yes bool))
  (let
    (
      (election (unwrap! (map-get? elections { election-id: election-id }) ERR_ELECTION_NOT_FOUND))
      (referendum (unwrap! (map-get? referendum-votes { election-id: election-id }) ERR_ELECTION_NOT_FOUND))
      (voter-record (map-get? voters { election-id: election-id, voter: tx-sender }))
    )
    (begin
      ;; Verify election is active and ongoing
      (asserts! (get is-active election) ERR_ELECTION_NOT_ACTIVE)
      (asserts! (>= block-height (get start-block election)) ERR_ELECTION_NOT_ACTIVE)
      (asserts! (< block-height (get end-block election)) ERR_ELECTION_ENDED)
      ;; Verify voter hasn't voted yet
      (asserts! (is-none voter-record) ERR_ALREADY_VOTED)
      ;; Verify it's a referendum
      (asserts! (is-eq (get election-type election) "referendum") ERR_UNAUTHORIZED)

      ;; Record vote
      (map-set voters
        { election-id: election-id, voter: tx-sender }
        { has-voted: true, vote-choice: (if vote-yes u1 u0) }
      )
      ;; Update referendum votes
      (if vote-yes
        (map-set referendum-votes
          { election-id: election-id }
          {
            yes-votes: (+ (get yes-votes referendum) u1),
            no-votes: (get no-votes referendum)
          }
        )
        (map-set referendum-votes
          { election-id: election-id }
          {
            yes-votes: (get yes-votes referendum),
            no-votes: (+ (get no-votes referendum) u1)
          }
        )
      )
      ;; Update total votes
      (map-set elections
        { election-id: election-id }
        (merge election { total-votes: (+ (get total-votes election) u1) })
      )
      (ok true)
    )
  )
)

;; End an election (only creator can end)
(define-public (end-election (election-id uint))
  (let
    (
      (election (unwrap! (map-get? elections { election-id: election-id }) ERR_ELECTION_NOT_FOUND))
    )
    (begin
      ;; Verify caller is the creator or election time has passed
      (asserts! (or (is-eq tx-sender (get creator election))
                    (>= block-height (get end-block election))) ERR_UNAUTHORIZED)
      ;; Verify election is still active
      (asserts! (get is-active election) ERR_ELECTION_NOT_ACTIVE)

      ;; End election
      (map-set elections
        { election-id: election-id }
        (merge election { is-active: false })
      )
      (ok true)
    )
  )
)

;; read only functions

;; Get election details
(define-read-only (get-election (election-id uint))
  (map-get? elections { election-id: election-id })
)

;; Get candidate details
(define-read-only (get-candidate (election-id uint) (candidate-id uint))
  (map-get? candidates { election-id: election-id, candidate-id: candidate-id })
)

;; Get referendum results
(define-read-only (get-referendum-results (election-id uint))
  (map-get? referendum-votes { election-id: election-id })
)

;; Check if user has voted
(define-read-only (has-voted (election-id uint) (voter principal))
  (is-some (map-get? voters { election-id: election-id, voter: voter }))
)

;; Get voter's choice
(define-read-only (get-vote-choice (election-id uint) (voter principal))
  (map-get? voters { election-id: election-id, voter: voter })
)

;; Get current election count
(define-read-only (get-election-count)
  (var-get election-counter)
)

;; Get candidate count for election
(define-read-only (get-candidate-count (election-id uint))
  (map-get? election-candidate-count { election-id: election-id })
)

;; Check if election is active and ongoing
(define-read-only (is-election-ongoing (election-id uint))
  (match (map-get? elections { election-id: election-id })
    election (and
               (get is-active election)
               (>= block-height (get start-block election))
               (< block-height (get end-block election)))
    false
  )
)

;; Get election results summary
(define-read-only (get-election-results (election-id uint))
  (map-get? elections { election-id: election-id })
)
