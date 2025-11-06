;; dispatch-coordinator
;; EMS coordination platform optimizing ambulance routing, hospital capacity matching,
;; and emergency response times

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INCIDENT-NOT-FOUND (err u101))
(define-constant ERR-AMBULANCE-NOT-FOUND (err u102))
(define-constant ERR-HOSPITAL-NOT-FOUND (err u103))
(define-constant ERR-INVALID-STATUS (err u104))
(define-constant ERR-AMBULANCE-UNAVAILABLE (err u105))
(define-constant ERR-HOSPITAL-ON-DIVERSION (err u106))
(define-constant ERR-ALREADY-DISPATCHED (err u107))
(define-constant ERR-INVALID-PRIORITY (err u108))
(define-constant ERR-INVALID-LOCATION (err u109))

;; Priority levels
(define-constant PRIORITY-CRITICAL "critical")
(define-constant PRIORITY-URGENT "urgent")
(define-constant PRIORITY-ROUTINE "routine")

;; Incident status
(define-constant STATUS-REPORTED "reported")
(define-constant STATUS-DISPATCHED "dispatched")
(define-constant STATUS-EN-ROUTE "en-route")
(define-constant STATUS-ON-SCENE "on-scene")
(define-constant STATUS-TRANSPORTING "transporting")
(define-constant STATUS-ARRIVED "arrived")
(define-constant STATUS-COMPLETED "completed")
(define-constant STATUS-CANCELLED "cancelled")

;; Ambulance status
(define-constant AMBULANCE-AVAILABLE "available")
(define-constant AMBULANCE-DISPATCHED "dispatched")
(define-constant AMBULANCE-ON-SCENE "on-scene")
(define-constant AMBULANCE-TRANSPORTING "transporting")
(define-constant AMBULANCE-OUT-OF-SERVICE "out-of-service")

;; Data Variables
(define-data-var incident-id-counter uint u0)
(define-data-var ambulance-id-counter uint u0)
(define-data-var hospital-id-counter uint u0)
(define-data-var dispatch-id-counter uint u0)

;; Data Maps

;; Incidents map
(define-map incidents
  uint
  {
    location-x: uint,
    location-y: uint,
    priority: (string-ascii 20),
    incident-type: (string-ascii 50),
    reported-by: principal,
    reported-time: uint,
    status: (string-ascii 20),
    assigned-ambulance: (optional uint),
    assigned-hospital: (optional uint),
    response-time: (optional uint),
    transport-time: (optional uint),
    notes: (string-ascii 500)
  }
)

;; Ambulances map
(define-map ambulances
  uint
  {
    unit-number: (string-ascii 20),
    location-x: uint,
    location-y: uint,
    status: (string-ascii 20),
    capabilities: (string-ascii 100),
    current-incident: (optional uint),
    total-incidents: uint,
    registered-by: principal,
    is-active: bool
  }
)

;; Hospitals map
(define-map hospitals
  uint
  {
    name: (string-ascii 100),
    location-x: uint,
    location-y: uint,
    available-beds: uint,
    trauma-level: uint,
    on-diversion: bool,
    specialties: (string-ascii 200),
    total-patients: uint,
    registered-by: principal,
    is-active: bool
  }
)

;; Dispatches map - logs dispatch decisions
(define-map dispatches
  uint
  {
    incident-id: uint,
    ambulance-id: uint,
    hospital-id: (optional uint),
    dispatch-time: uint,
    dispatcher: principal,
    estimated-arrival: uint,
    actual-arrival: (optional uint),
    decision-factors: (string-ascii 200)
  }
)

;; Dispatchers map
(define-map dispatchers principal bool)

;; Hospital administrators map
(define-map hospital-admins principal bool)

;; Read-only functions

(define-read-only (get-incident (incident-id uint))
  (map-get? incidents incident-id)
)

(define-read-only (get-ambulance (ambulance-id uint))
  (map-get? ambulances ambulance-id)
)

(define-read-only (get-hospital (hospital-id uint))
  (map-get? hospitals hospital-id)
)

(define-read-only (get-dispatch (dispatch-id uint))
  (map-get? dispatches dispatch-id)
)

(define-read-only (get-incident-counter)
  (var-get incident-id-counter)
)

(define-read-only (get-ambulance-counter)
  (var-get ambulance-id-counter)
)

(define-read-only (get-hospital-counter)
  (var-get hospital-id-counter)
)

(define-read-only (get-dispatch-counter)
  (var-get dispatch-id-counter)
)

(define-read-only (is-dispatcher (dispatcher principal))
  (default-to false (map-get? dispatchers dispatcher))
)

(define-read-only (is-hospital-admin (admin principal))
  (default-to false (map-get? hospital-admins admin))
)

;; Private functions

(define-private (is-valid-priority (priority (string-ascii 20)))
  (or
    (is-eq priority PRIORITY-CRITICAL)
    (is-eq priority PRIORITY-URGENT)
    (is-eq priority PRIORITY-ROUTINE)
  )
)

(define-private (calculate-distance (x1 uint) (y1 uint) (x2 uint) (y2 uint))
  (let
    (
      (dx (if (> x1 x2) (- x1 x2) (- x2 x1)))
      (dy (if (> y1 y2) (- y1 y2) (- y2 y1)))
    )
    (+ dx dy)
  )
)

;; Public functions

;; Initialize contract owner as dispatcher and admin
(begin
  (map-set dispatchers CONTRACT-OWNER true)
  (map-set hospital-admins CONTRACT-OWNER true)
)

;; Register ambulance
(define-public (register-ambulance
    (unit-number (string-ascii 20))
    (location-x uint)
    (location-y uint)
    (capabilities (string-ascii 100))
  )
  (let
    (
      (new-ambulance-id (+ (var-get ambulance-id-counter) u1))
      (caller tx-sender)
    )
    ;; Validate caller is dispatcher
    (asserts! (is-dispatcher caller) ERR-NOT-AUTHORIZED)
    ;; Validate location
    (asserts! (and (> location-x u0) (> location-y u0)) ERR-INVALID-LOCATION)
    
    ;; Register ambulance
    (map-set ambulances new-ambulance-id
      {
        unit-number: unit-number,
        location-x: location-x,
        location-y: location-y,
        status: AMBULANCE-AVAILABLE,
        capabilities: capabilities,
        current-incident: none,
        total-incidents: u0,
        registered-by: caller,
        is-active: true
      }
    )
    
    (var-set ambulance-id-counter new-ambulance-id)
    (ok new-ambulance-id)
  )
)

;; Register hospital
(define-public (register-hospital
    (name (string-ascii 100))
    (location-x uint)
    (location-y uint)
    (available-beds uint)
    (trauma-level uint)
    (specialties (string-ascii 200))
  )
  (let
    (
      (new-hospital-id (+ (var-get hospital-id-counter) u1))
      (caller tx-sender)
    )
    ;; Validate caller is hospital admin
    (asserts! (is-hospital-admin caller) ERR-NOT-AUTHORIZED)
    ;; Validate location
    (asserts! (and (> location-x u0) (> location-y u0)) ERR-INVALID-LOCATION)
    
    ;; Register hospital
    (map-set hospitals new-hospital-id
      {
        name: name,
        location-x: location-x,
        location-y: location-y,
        available-beds: available-beds,
        trauma-level: trauma-level,
        on-diversion: false,
        specialties: specialties,
        total-patients: u0,
        registered-by: caller,
        is-active: true
      }
    )
    
    (var-set hospital-id-counter new-hospital-id)
    (ok new-hospital-id)
  )
)

;; Create incident
(define-public (create-incident
    (location-x uint)
    (location-y uint)
    (priority (string-ascii 20))
    (incident-type (string-ascii 50))
    (notes (string-ascii 500))
  )
  (let
    (
      (new-incident-id (+ (var-get incident-id-counter) u1))
      (caller tx-sender)
    )
    ;; Validate caller is dispatcher
    (asserts! (is-dispatcher caller) ERR-NOT-AUTHORIZED)
    ;; Validate priority
    (asserts! (is-valid-priority priority) ERR-INVALID-PRIORITY)
    ;; Validate location
    (asserts! (and (> location-x u0) (> location-y u0)) ERR-INVALID-LOCATION)
    
    ;; Create incident
    (map-set incidents new-incident-id
      {
        location-x: location-x,
        location-y: location-y,
        priority: priority,
        incident-type: incident-type,
        reported-by: caller,
        reported-time: block-height,
        status: STATUS-REPORTED,
        assigned-ambulance: none,
        assigned-hospital: none,
        response-time: none,
        transport-time: none,
        notes: notes
      }
    )
    
    (var-set incident-id-counter new-incident-id)
    (ok new-incident-id)
  )
)

;; Dispatch ambulance to incident
(define-public (dispatch-ambulance
    (incident-id uint)
    (ambulance-id uint)
    (hospital-id uint)
    (estimated-arrival uint)
  )
  (let
    (
      (new-dispatch-id (+ (var-get dispatch-id-counter) u1))
      (incident (unwrap! (map-get? incidents incident-id) ERR-INCIDENT-NOT-FOUND))
      (ambulance (unwrap! (map-get? ambulances ambulance-id) ERR-AMBULANCE-NOT-FOUND))
      (hospital (unwrap! (map-get? hospitals hospital-id) ERR-HOSPITAL-NOT-FOUND))
      (caller tx-sender)
      (distance (calculate-distance
        (get location-x incident)
        (get location-y incident)
        (get location-x ambulance)
        (get location-y ambulance)
      ))
    )
    ;; Validate caller is dispatcher
    (asserts! (is-dispatcher caller) ERR-NOT-AUTHORIZED)
    ;; Validate incident not already dispatched
    (asserts! (is-none (get assigned-ambulance incident)) ERR-ALREADY-DISPATCHED)
    ;; Validate ambulance is available
    (asserts! (is-eq (get status ambulance) AMBULANCE-AVAILABLE) ERR-AMBULANCE-UNAVAILABLE)
    ;; Validate hospital not on diversion
    (asserts! (not (get on-diversion hospital)) ERR-HOSPITAL-ON-DIVERSION)
    ;; Validate hospital has beds
    (asserts! (> (get available-beds hospital) u0) ERR-HOSPITAL-ON-DIVERSION)
    
    ;; Update incident
    (map-set incidents incident-id
      (merge incident {
        status: STATUS-DISPATCHED,
        assigned-ambulance: (some ambulance-id),
        assigned-hospital: (some hospital-id)
      })
    )
    
    ;; Update ambulance
    (map-set ambulances ambulance-id
      (merge ambulance {
        status: AMBULANCE-DISPATCHED,
        current-incident: (some incident-id),
        total-incidents: (+ (get total-incidents ambulance) u1)
      })
    )
    
    ;; Record dispatch
    (map-set dispatches new-dispatch-id
      {
        incident-id: incident-id,
        ambulance-id: ambulance-id,
        hospital-id: (some hospital-id),
        dispatch-time: block-height,
        dispatcher: caller,
        estimated-arrival: estimated-arrival,
        actual-arrival: none,
        decision-factors: "distance-based"
      }
    )
    
    (var-set dispatch-id-counter new-dispatch-id)
    (ok new-dispatch-id)
  )
)

;; Update incident status
(define-public (update-incident-status
    (incident-id uint)
    (new-status (string-ascii 20))
  )
  (let
    (
      (incident (unwrap! (map-get? incidents incident-id) ERR-INCIDENT-NOT-FOUND))
      (caller tx-sender)
    )
    ;; Validate caller is dispatcher
    (asserts! (is-dispatcher caller) ERR-NOT-AUTHORIZED)
    
    ;; Update incident status
    (map-set incidents incident-id
      (merge incident {status: new-status})
    )
    
    ;; If completed, update ambulance status
    (if (is-eq new-status STATUS-COMPLETED)
      (match (get assigned-ambulance incident)
        ambulance-id
          (let
            (
              (ambulance (unwrap! (map-get? ambulances ambulance-id) ERR-AMBULANCE-NOT-FOUND))
            )
            (map-set ambulances ambulance-id
              (merge ambulance {
                status: AMBULANCE-AVAILABLE,
                current-incident: none
              })
            )
            (ok true)
          )
        (ok true)
      )
      (ok true)
    )
  )
)

;; Update ambulance location
(define-public (update-ambulance-location
    (ambulance-id uint)
    (location-x uint)
    (location-y uint)
  )
  (let
    (
      (ambulance (unwrap! (map-get? ambulances ambulance-id) ERR-AMBULANCE-NOT-FOUND))
      (caller tx-sender)
    )
    ;; Validate caller is dispatcher
    (asserts! (is-dispatcher caller) ERR-NOT-AUTHORIZED)
    ;; Validate location
    (asserts! (and (> location-x u0) (> location-y u0)) ERR-INVALID-LOCATION)
    
    ;; Update ambulance location
    (map-set ambulances ambulance-id
      (merge ambulance {
        location-x: location-x,
        location-y: location-y
      })
    )
    (ok true)
  )
)

;; Update hospital capacity
(define-public (update-hospital-capacity
    (hospital-id uint)
    (available-beds uint)
    (on-diversion bool)
  )
  (let
    (
      (hospital (unwrap! (map-get? hospitals hospital-id) ERR-HOSPITAL-NOT-FOUND))
      (caller tx-sender)
    )
    ;; Validate caller is hospital admin
    (asserts! (is-hospital-admin caller) ERR-NOT-AUTHORIZED)
    
    ;; Update hospital capacity
    (map-set hospitals hospital-id
      (merge hospital {
        available-beds: available-beds,
        on-diversion: on-diversion
      })
    )
    (ok true)
  )
)

;; Record patient arrival at hospital
(define-public (record-hospital-arrival
    (incident-id uint)
    (arrival-time uint)
  )
  (let
    (
      (incident (unwrap! (map-get? incidents incident-id) ERR-INCIDENT-NOT-FOUND))
      (caller tx-sender)
      (transport-time (- arrival-time (get reported-time incident)))
    )
    ;; Validate caller is dispatcher
    (asserts! (is-dispatcher caller) ERR-NOT-AUTHORIZED)
    
    ;; Update incident with arrival
    (map-set incidents incident-id
      (merge incident {
        status: STATUS-ARRIVED,
        transport-time: (some transport-time)
      })
    )
    
    ;; Update hospital patient count
    (match (get assigned-hospital incident)
      hospital-id
        (let
          (
            (hospital (unwrap! (map-get? hospitals hospital-id) ERR-HOSPITAL-NOT-FOUND))
          )
          (map-set hospitals hospital-id
            (merge hospital {
              total-patients: (+ (get total-patients hospital) u1),
              available-beds: (if (> (get available-beds hospital) u0)
                (- (get available-beds hospital) u1)
                u0
              )
            })
          )
          (ok true)
        )
      (ok true)
    )
  )
)

;; Add dispatcher
(define-public (add-dispatcher (dispatcher principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (map-set dispatchers dispatcher true)
    (ok true)
  )
)

;; Remove dispatcher
(define-public (remove-dispatcher (dispatcher principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (map-set dispatchers dispatcher false)
    (ok true)
  )
)

;; Add hospital admin
(define-public (add-hospital-admin (admin principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (map-set hospital-admins admin true)
    (ok true)
  )
)

;; Remove hospital admin
(define-public (remove-hospital-admin (admin principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (map-set hospital-admins admin false)
    (ok true)
  )
)

