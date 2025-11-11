;; zettelkasten-time-traveler
;; Links 2021 brain to present you with minimal judgment
;; A blockchain-based note linking system for connecting thoughts across time

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-invalid-input (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-note-limit-reached (err u205))
(define-constant err-link-exists (err u206))

;; Data Variables
(define-data-var note-id-nonce uint u0)
(define-data-var link-id-nonce uint u0)
(define-data-var total-notes uint u0)
(define-data-var total-links uint u0)

;; Data Maps

;; Store note information
(define-map notes
  { note-id: uint }
  {
    title: (string-utf8 200),
    content: (string-utf8 2000),
    author: principal,
    created-at: uint,
    updated-at: uint,
    is-public: bool,
    link-count: uint
  }
)

;; Store note metadata
(define-map note-metadata
  { note-id: uint }
  {
    tags: (list 10 (string-ascii 50)),
    keywords: (list 20 (string-ascii 30)),
    context: (string-utf8 500)
  }
)

;; Store links between notes
(define-map note-links
  { link-id: uint }
  {
    source-note: uint,
    target-note: uint,
    link-type: (string-ascii 30),
    created-by: principal,
    created-at: uint,
    description: (string-utf8 300)
  }
)

;; Map to check if link exists between two notes
(define-map link-exists
  { source: uint, target: uint }
  { link-id: uint }
)

;; User's note collection
(define-map user-notes
  { user: principal, note-id: uint }
  { is-owner: bool }
)

;; Track user's note count
(define-map user-note-count
  { user: principal }
  { count: uint }
)

;; Store note connections (outgoing links)
(define-map note-outgoing-links
  { note-id: uint, link-index: uint }
  { link-id: uint }
)

;; Store note backlinks (incoming links)
(define-map note-incoming-links
  { note-id: uint, link-index: uint }
  { link-id: uint }
)

;; Track number of outgoing links per note
(define-map note-outgoing-count
  { note-id: uint }
  { count: uint }
)

;; Track number of incoming links per note
(define-map note-incoming-count
  { note-id: uint }
  { count: uint }
)

;; Public Functions

;; Create a new note
(define-public (create-note (title (string-utf8 200)) (content (string-utf8 2000)) (is-public bool))
  (let
    (
      (new-note-id (+ (var-get note-id-nonce) u1))
      (caller tx-sender)
    )
    (asserts! (> (len title) u0) err-invalid-input)
    (asserts! (> (len content) u0) err-invalid-input)
    
    ;; Create the note
    (map-set notes
      { note-id: new-note-id }
      {
        title: title,
        content: content,
        author: caller,
        created-at: stacks-block-height,
        updated-at: stacks-block-height,
        is-public: is-public,
        link-count: u0
      }
    )
    
    ;; Initialize metadata
    (map-set note-metadata
      { note-id: new-note-id }
      {
        tags: (list),
        keywords: (list),
        context: u""
      }
    )
    
    ;; Mark user as owner
    (map-set user-notes
      { user: caller, note-id: new-note-id }
      { is-owner: true }
    )
    
    ;; Update user note count
    (let
      (
        (user-count (default-to { count: u0 }
                                 (map-get? user-note-count { user: caller })))
      )
      (map-set user-note-count
        { user: caller }
        { count: (+ (get count user-count) u1) }
      )
    )
    
    ;; Initialize link counts
    (map-set note-outgoing-count { note-id: new-note-id } { count: u0 })
    (map-set note-incoming-count { note-id: new-note-id } { count: u0 })
    
    ;; Update counters
    (var-set note-id-nonce new-note-id)
    (var-set total-notes (+ (var-get total-notes) u1))
    
    (ok new-note-id)
  )
)

;; Update note metadata
(define-public (update-note-metadata 
                (note-id uint) 
                (tags (list 10 (string-ascii 50)))
                (keywords (list 20 (string-ascii 30)))
                (context (string-utf8 500)))
  (let
    (
      (note-data (unwrap! (map-get? notes { note-id: note-id }) err-not-found))
      (caller tx-sender)
    )
    ;; Only author can update metadata
    (asserts! (is-eq caller (get author note-data)) err-unauthorized)
    
    (map-set note-metadata
      { note-id: note-id }
      {
        tags: tags,
        keywords: keywords,
        context: context
      }
    )
    
    ;; Update the updated-at timestamp
    (map-set notes
      { note-id: note-id }
      (merge note-data { updated-at: stacks-block-height })
    )
    
    (ok true)
  )
)

;; Create a link between two notes
(define-public (link-notes 
                (source-note uint) 
                (target-note uint) 
                (link-type (string-ascii 30))
                (description (string-utf8 300)))
  (let
    (
      (source-data (unwrap! (map-get? notes { note-id: source-note }) err-not-found))
      (target-data (unwrap! (map-get? notes { note-id: target-note }) err-not-found))
      (caller tx-sender)
      (new-link-id (+ (var-get link-id-nonce) u1))
      (source-outgoing (default-to { count: u0 } 
                                    (map-get? note-outgoing-count { note-id: source-note })))
      (target-incoming (default-to { count: u0 } 
                                    (map-get? note-incoming-count { note-id: target-note })))
    )
    (asserts! (not (is-eq source-note target-note)) err-invalid-input)
    (asserts! (is-none (map-get? link-exists { source: source-note, target: target-note })) 
              err-link-exists)
    
    ;; Create the link
    (map-set note-links
      { link-id: new-link-id }
      {
        source-note: source-note,
        target-note: target-note,
        link-type: link-type,
        created-by: caller,
        created-at: stacks-block-height,
        description: description
      }
    )
    
    ;; Mark link existence
    (map-set link-exists
      { source: source-note, target: target-note }
      { link-id: new-link-id }
    )
    
    ;; Add to outgoing links of source
    (map-set note-outgoing-links
      { note-id: source-note, link-index: (get count source-outgoing) }
      { link-id: new-link-id }
    )
    (map-set note-outgoing-count
      { note-id: source-note }
      { count: (+ (get count source-outgoing) u1) }
    )
    
    ;; Add to incoming links of target
    (map-set note-incoming-links
      { note-id: target-note, link-index: (get count target-incoming) }
      { link-id: new-link-id }
    )
    (map-set note-incoming-count
      { note-id: target-note }
      { count: (+ (get count target-incoming) u1) }
    )
    
    ;; Update link counts in notes
    (map-set notes
      { note-id: source-note }
      (merge source-data { link-count: (+ (get link-count source-data) u1) })
    )
    (map-set notes
      { note-id: target-note }
      (merge target-data { link-count: (+ (get link-count target-data) u1) })
    )
    
    ;; Update counters
    (var-set link-id-nonce new-link-id)
    (var-set total-links (+ (var-get total-links) u1))
    
    (ok new-link-id)
  )
)

;; Toggle note visibility
(define-public (toggle-note-visibility (note-id uint))
  (let
    (
      (note-data (unwrap! (map-get? notes { note-id: note-id }) err-not-found))
      (caller tx-sender)
    )
    ;; Only author can toggle visibility
    (asserts! (is-eq caller (get author note-data)) err-unauthorized)
    
    (map-set notes
      { note-id: note-id }
      (merge note-data { is-public: (not (get is-public note-data)) })
    )
    
    (ok true)
  )
)

;; Read-only Functions

;; Get note by ID
(define-read-only (get-note (note-id uint))
  (map-get? notes { note-id: note-id })
)

;; Get note metadata
(define-read-only (get-note-metadata (note-id uint))
  (map-get? note-metadata { note-id: note-id })
)

;; Get link by ID
(define-read-only (get-link (link-id uint))
  (map-get? note-links { link-id: link-id })
)

;; Check if link exists between notes
(define-read-only (check-link-exists (source uint) (target uint))
  (map-get? link-exists { source: source, target: target })
)

;; Get user's note count
(define-read-only (get-user-note-count (user principal))
  (default-to { count: u0 } (map-get? user-note-count { user: user }))
)

;; Check if user owns note
(define-read-only (is-note-owner (user principal) (note-id uint))
  (match (map-get? user-notes { user: user, note-id: note-id })
    ownership (get is-owner ownership)
    false
  )
)

;; Get outgoing link count for note
(define-read-only (get-outgoing-link-count (note-id uint))
  (default-to { count: u0 } (map-get? note-outgoing-count { note-id: note-id }))
)

;; Get incoming link count for note
(define-read-only (get-incoming-link-count (note-id uint))
  (default-to { count: u0 } (map-get? note-incoming-count { note-id: note-id }))
)

;; Get specific outgoing link
(define-read-only (get-outgoing-link (note-id uint) (link-index uint))
  (map-get? note-outgoing-links { note-id: note-id, link-index: link-index })
)

;; Get specific incoming link
(define-read-only (get-incoming-link (note-id uint) (link-index uint))
  (map-get? note-incoming-links { note-id: note-id, link-index: link-index })
)

;; Get total notes in system
(define-read-only (get-total-notes)
  (ok (var-get total-notes))
)

;; Get total links in system
(define-read-only (get-total-links)
  (ok (var-get total-links))
)

;; Get current note nonce
(define-read-only (get-note-nonce)
  (ok (var-get note-id-nonce))
)

;; Get current link nonce
(define-read-only (get-link-nonce)
  (ok (var-get link-id-nonce))
)

;; title: zettelkasten-time-traveler
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

