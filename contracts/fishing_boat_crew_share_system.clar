;; title: fishing_boat_crew_share_system
;; version: 1.0.0
;; summary: Smart contract for Fishing Boat Crew Share System

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-SHARE u400)
(define-constant ERR-INSUFFICIENT-FUNDS u402)

(define-data-var boat-count uint u0)
(define-data-var total-revenue uint u0)

(define-map boats
  { boat-id: uint }
  {
    owner: principal,
    name: (string-ascii 50),
    total-catch: uint,
    created-at: uint,
    active: bool
  }
)

(define-map crew-members
  { boat-id: uint, crew-id: uint }
  {
    name: (string-ascii 50),
    share-percentage: uint,
    earnings: uint,
    joined-at: uint
  }
)

(define-map boat-revenue
  { boat-id: uint }
  {
    amount: uint,
    recorded-at: uint
  }
)

(define-public (register-boat (boat-name (string-ascii 50)))
  (let ((new-boat-id (+ (var-get boat-count) u1)))
    (map-set boats
      { boat-id: new-boat-id }
      {
        owner: tx-sender,
        name: boat-name,
        total-catch: u0,
        created-at: burn-block-height,
        active: true
      }
    )
    (var-set boat-count new-boat-id)
    (ok new-boat-id)
  )
)

(define-public (add-crew-member (boat-id uint) (crew-id uint) (member-name (string-ascii 50)) (share-pct uint))
  (let ((boat (map-get? boats { boat-id: boat-id })))
    (if (is-none boat)
      (err ERR-NOT-FOUND)
      (if (not (is-eq tx-sender (get owner (unwrap! boat (err ERR-NOT-FOUND)))))
        (err ERR-UNAUTHORIZED)
        (if (or (> share-pct u100) (is-eq share-pct u0))
          (err ERR-INVALID-SHARE)
          (begin
            (map-set crew-members
              { boat-id: boat-id, crew-id: crew-id }
              {
                name: member-name,
                share-percentage: share-pct,
                earnings: u0,
                joined-at: burn-block-height
              }
            )
            (ok crew-id)
          )
        )
      )
    )
  )
)

(define-public (record-revenue (boat-id uint) (revenue-amount uint))
  (let ((boat (map-get? boats { boat-id: boat-id })))
    (if (is-none boat)
      (err ERR-NOT-FOUND)
      (if (not (is-eq tx-sender (get owner (unwrap! boat (err ERR-NOT-FOUND)))))
        (err ERR-UNAUTHORIZED)
        (begin
          (map-set boat-revenue
            { boat-id: boat-id }
            {
              amount: revenue-amount,
              recorded-at: burn-block-height
            }
          )
          (var-set total-revenue (+ (var-get total-revenue) revenue-amount))
          (ok revenue-amount)
        )
      )
    )
  )
)

(define-public (distribute-earnings (boat-id uint) (crew-id uint) (share-amount uint))
  (let (
    (crew (map-get? crew-members { boat-id: boat-id, crew-id: crew-id }))
    (boat (map-get? boats { boat-id: boat-id }))
  )
    (if (is-none crew)
      (err ERR-NOT-FOUND)
      (if (is-none boat)
        (err ERR-NOT-FOUND)
        (if (not (is-eq tx-sender (get owner (unwrap! boat (err ERR-NOT-FOUND)))))
          (err ERR-UNAUTHORIZED)
          (begin
            (map-set crew-members
              { boat-id: boat-id, crew-id: crew-id }
              (merge (unwrap! crew (err ERR-NOT-FOUND)) { earnings: (+ (get earnings (unwrap! crew (err ERR-NOT-FOUND))) share-amount) })
            )
            (ok share-amount)
          )
        )
      )
    )
  )
)

(define-read-only (get-boat-info (boat-id uint))
  (map-get? boats { boat-id: boat-id })
)

(define-read-only (get-crew-member (boat-id uint) (crew-id uint))
  (map-get? crew-members { boat-id: boat-id, crew-id: crew-id })
)

(define-read-only (get-total-revenue)
  (var-get total-revenue)
)
