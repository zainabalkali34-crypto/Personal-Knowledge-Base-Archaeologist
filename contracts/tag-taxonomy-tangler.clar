;; tag-taxonomy-tangler
;; Creates five tags that mean the same thing
;; A decentralized tagging system that embraces semantic chaos

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-tag-limit-reached (err u105))

;; Data Variables
(define-data-var tag-id-nonce uint u0)
(define-data-var total-tags uint u0)

;; Data Maps

;; Store tag information
(define-map tags
  { tag-id: uint }
  {
    name: (string-ascii 50),
    creator: principal,
    created-at: uint,
    usage-count: uint,
    is-active: bool
  }
)

;; Map tag names to IDs for lookup
(define-map tag-name-to-id
  { name: (string-ascii 50) }
  { tag-id: uint }
)

;; Store tag aliases (synonyms)
(define-map tag-aliases
  { tag-id: uint, alias: (string-ascii 50) }
  { is-alias: bool }
)

;; Map aliases back to main tag
(define-map alias-to-tag
  { alias: (string-ascii 50) }
  { tag-id: uint }
)

;; User's tag collections
(define-map user-tags
  { user: principal, tag-id: uint }
  { usage-count: uint, last-used: uint }
)

;; Track user's total tags
(define-map user-tag-count
  { user: principal }
  { count: uint }
)

;; Tag relationships (for creating tag groups)
(define-map tag-relationships
  { parent-tag: uint, child-tag: uint }
  { relationship-type: (string-ascii 20) }
)

;; Public Functions

;; Create a new tag
(define-public (create-tag (name (string-ascii 50)))
  (let
    (
      (new-tag-id (+ (var-get tag-id-nonce) u1))
      (caller tx-sender)
    )
    ;; Check if tag name already exists
    (asserts! (is-none (map-get? tag-name-to-id { name: name })) err-already-exists)
    (asserts! (> (len name) u0) err-invalid-input)
    
    ;; Create the tag
    (map-set tags
      { tag-id: new-tag-id }
      {
        name: name,
        creator: caller,
        created-at: stacks-block-height,
        usage-count: u0,
        is-active: true
      }
    )
    
    ;; Map name to ID
    (map-set tag-name-to-id
      { name: name }
      { tag-id: new-tag-id }
    )
    
    ;; Update counters
    (var-set tag-id-nonce new-tag-id)
    (var-set total-tags (+ (var-get total-tags) u1))
    
    (ok new-tag-id)
  )
)

;; Add an alias to an existing tag
(define-public (add-tag-alias (tag-id uint) (alias (string-ascii 50)))
  (let
    (
      (tag-data (unwrap! (map-get? tags { tag-id: tag-id }) err-not-found))
    )
    ;; Check if alias already exists
    (asserts! (is-none (map-get? alias-to-tag { alias: alias })) err-already-exists)
    (asserts! (> (len alias) u0) err-invalid-input)
    
    ;; Create alias mapping
    (map-set tag-aliases
      { tag-id: tag-id, alias: alias }
      { is-alias: true }
    )
    
    ;; Map alias to tag ID
    (map-set alias-to-tag
      { alias: alias }
      { tag-id: tag-id }
    )
    
    (ok true)
  )
)

;; Use a tag (increment usage count)
(define-public (use-tag (tag-id uint))
  (let
    (
      (tag-data (unwrap! (map-get? tags { tag-id: tag-id }) err-not-found))
      (caller tx-sender)
      (current-usage (get usage-count tag-data))
      (user-tag-data (default-to { usage-count: u0, last-used: u0 }
                                   (map-get? user-tags { user: caller, tag-id: tag-id })))
    )
    ;; Update tag usage count
    (map-set tags
      { tag-id: tag-id }
      (merge tag-data { usage-count: (+ current-usage u1) })
    )
    
    ;; Update user's tag usage
    (map-set user-tags
      { user: caller, tag-id: tag-id }
      {
        usage-count: (+ (get usage-count user-tag-data) u1),
        last-used: stacks-block-height
      }
    )
    
    ;; Update user's tag count if first time
    (if (is-eq (get usage-count user-tag-data) u0)
      (let
        (
          (user-count (default-to { count: u0 }
                                   (map-get? user-tag-count { user: caller })))
        )
        (map-set user-tag-count
          { user: caller }
          { count: (+ (get count user-count) u1) }
        )
      )
      true
    )
    
    (ok true)
  )
)

;; Create a relationship between two tags
(define-public (link-tags (parent-tag uint) (child-tag uint) (relationship (string-ascii 20)))
  (let
    (
      (parent-data (unwrap! (map-get? tags { tag-id: parent-tag }) err-not-found))
      (child-data (unwrap! (map-get? tags { tag-id: child-tag }) err-not-found))
    )
    (asserts! (not (is-eq parent-tag child-tag)) err-invalid-input)
    
    (map-set tag-relationships
      { parent-tag: parent-tag, child-tag: child-tag }
      { relationship-type: relationship }
    )
    
    (ok true)
  )
)

;; Deactivate a tag (soft delete)
(define-public (deactivate-tag (tag-id uint))
  (let
    (
      (tag-data (unwrap! (map-get? tags { tag-id: tag-id }) err-not-found))
      (caller tx-sender)
    )
    ;; Only creator or contract owner can deactivate
    (asserts! (or (is-eq caller (get creator tag-data))
                  (is-eq caller contract-owner))
              err-unauthorized)
    
    (map-set tags
      { tag-id: tag-id }
      (merge tag-data { is-active: false })
    )
    
    (ok true)
  )
)

;; Read-only Functions

;; Get tag by ID
(define-read-only (get-tag (tag-id uint))
  (map-get? tags { tag-id: tag-id })
)

;; Get tag ID by name
(define-read-only (get-tag-id (name (string-ascii 50)))
  (map-get? tag-name-to-id { name: name })
)

;; Check if alias exists and get main tag
(define-read-only (resolve-alias (alias (string-ascii 50)))
  (map-get? alias-to-tag { alias: alias })
)

;; Check if two tags are related
(define-read-only (get-tag-relationship (parent-tag uint) (child-tag uint))
  (map-get? tag-relationships { parent-tag: parent-tag, child-tag: child-tag })
)

;; Get user's usage of a specific tag
(define-read-only (get-user-tag-usage (user principal) (tag-id uint))
  (map-get? user-tags { user: user, tag-id: tag-id })
)

;; Get total number of tags user has used
(define-read-only (get-user-tag-count (user principal))
  (default-to { count: u0 } (map-get? user-tag-count { user: user }))
)

;; Get total tags in system
(define-read-only (get-total-tags)
  (ok (var-get total-tags))
)

;; Get current tag ID nonce
(define-read-only (get-tag-nonce)
  (ok (var-get tag-id-nonce))
)

;; Check if tag is active
(define-read-only (is-tag-active (tag-id uint))
  (match (map-get? tags { tag-id: tag-id })
    tag-data (ok (get is-active tag-data))
    err-not-found
  )
)

;; Get tag usage count
(define-read-only (get-tag-usage (tag-id uint))
  (match (map-get? tags { tag-id: tag-id })
    tag-data (ok (get usage-count tag-data))
    err-not-found
  )
)

;; title: tag-taxonomy-tangler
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

