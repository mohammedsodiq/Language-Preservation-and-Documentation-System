;; Speaker Management Contract
;; Manages native speakers, learners, and their connections

;; Constants
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-SPEAKER-EXISTS (err u201))
(define-constant ERR-SPEAKER-NOT-FOUND (err u202))
(define-constant ERR-INVALID-INPUT (err u203))
(define-constant ERR-CONNECTION-EXISTS (err u204))

;; Data Variables
(define-data-var next-speaker-id uint u1)

;; Data Maps
(define-map speakers
  { speaker-id: uint }
  {
    address: principal,
    name: (string-utf8 100),
    speaker-type: uint,
    expertise-level: uint,
    languages: (list 10 uint),
    location: (string-ascii 50),
    contact-info: (string-utf8 200),
    verified: bool,
    created-at: uint
  }
)

(define-map speaker-by-address
  { address: principal }
  { speaker-id: uint }
)

(define-map speaker-connections
  { speaker-id: uint, learner-id: uint }
  {
    language-id: uint,
    connection-type: uint,
    status: uint,
    created-at: uint,
    last-interaction: uint
  }
)

(define-map speaker-ratings
  { speaker-id: uint }
  {
    total-rating: uint,
    rating-count: uint,
    average-rating: uint
  }
)

;; Public Functions

;; Register as a speaker
(define-public (register-speaker
  (name (string-utf8 100))
  (speaker-type uint)
  (expertise-level uint)
  (languages (list 10 uint))
  (location (string-ascii 50))
  (contact-info (string-utf8 200)))
  (let ((speaker-id (var-get next-speaker-id)))
    (asserts! (> (len name) u0) ERR-INVALID-INPUT)
    (asserts! (< speaker-type u3) ERR-INVALID-INPUT)
    (asserts! (< expertise-level u6) ERR-INVALID-INPUT)
    (asserts! (is-none (map-get? speaker-by-address { address: tx-sender })) ERR-SPEAKER-EXISTS)

    (map-set speakers
      { speaker-id: speaker-id }
      {
        address: tx-sender,
        name: name,
        speaker-type: speaker-type,
        expertise-level: expertise-level,
        languages: languages,
        location: location,
        contact-info: contact-info,
        verified: false,
        created-at: block-height
      }
    )

    (map-set speaker-by-address
      { address: tx-sender }
      { speaker-id: speaker-id }
    )

    (var-set next-speaker-id (+ speaker-id u1))
    (ok speaker-id)
  )
)

;; Create connection between speaker and learner
(define-public (create-connection
  (learner-id uint)
  (language-id uint)
  (connection-type uint))
  (let ((speaker-data (unwrap! (map-get? speaker-by-address { address: tx-sender }) ERR-SPEAKER-NOT-FOUND))
        (speaker-id (get speaker-id speaker-data)))
    (asserts! (< connection-type u4) ERR-INVALID-INPUT)
    (asserts! (is-none (map-get? speaker-connections { speaker-id: speaker-id, learner-id: learner-id })) ERR-CONNECTION-EXISTS)

    (map-set speaker-connections
      { speaker-id: speaker-id, learner-id: learner-id }
      {
        language-id: language-id,
        connection-type: connection-type,
        status: u1,
        created-at: block-height,
        last-interaction: block-height
      }
    )
    (ok true)
  )
)

;; Rate a speaker
(define-public (rate-speaker (speaker-id uint) (rating uint))
  (let ((current-ratings (default-to { total-rating: u0, rating-count: u0, average-rating: u0 }
                                    (map-get? speaker-ratings { speaker-id: speaker-id }))))
    (asserts! (and (>= rating u1) (<= rating u5)) ERR-INVALID-INPUT)

    (let ((new-total (+ (get total-rating current-ratings) rating))
          (new-count (+ (get rating-count current-ratings) u1)))
      (map-set speaker-ratings
        { speaker-id: speaker-id }
        {
          total-rating: new-total,
          rating-count: new-count,
          average-rating: (/ new-total new-count)
        }
      )
      (ok true)
    )
  )
)

;; Verify speaker
(define-public (verify-speaker (speaker-id uint))
  (let ((speaker-data (unwrap! (map-get? speakers { speaker-id: speaker-id }) ERR-SPEAKER-NOT-FOUND)))
    (map-set speakers
      { speaker-id: speaker-id }
      (merge speaker-data { verified: true })
    )
    (ok true)
  )
)

;; Read-only Functions

;; Get speaker by ID
(define-read-only (get-speaker (speaker-id uint))
  (map-get? speakers { speaker-id: speaker-id })
)

;; Get speaker by address
(define-read-only (get-speaker-by-address (address principal))
  (match (map-get? speaker-by-address { address: address })
    speaker-ref (map-get? speakers { speaker-id: (get speaker-id speaker-ref) })
    none
  )
)

;; Get speaker connection
(define-read-only (get-connection (speaker-id uint) (learner-id uint))
  (map-get? speaker-connections { speaker-id: speaker-id, learner-id: learner-id })
)

;; Get speaker ratings
(define-read-only (get-speaker-ratings (speaker-id uint))
  (map-get? speaker-ratings { speaker-id: speaker-id })
)
