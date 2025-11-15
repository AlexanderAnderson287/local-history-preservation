;; Historical Archive Manager
;; Manages local history collection, digitization, oral histories, and educational programs

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-invalid-input (err u105))

;; Data Variables
(define-data-var archive-counter uint u0)
(define-data-var oral-history-counter uint u0)
(define-data-var event-counter uint u0)
(define-data-var story-counter uint u0)

;; Data Maps
;; Historical Archives
(define-map historical-archives
    uint
    {
        title: (string-ascii 200),
        description: (string-utf8 500),
        item-type: (string-ascii 50),
        original-date: uint,
        contributor: principal,
        digitization-status: (string-ascii 20),
        location: (string-ascii 100),
        curator: principal,
        verified: bool,
        created-at: uint
    }
)

;; Oral Histories
(define-map oral-histories
    uint
    {
        title: (string-ascii 200),
        interviewee: (string-ascii 100),
        interviewer: principal,
        interview-date: uint,
        duration-minutes: uint,
        transcription-status: (string-ascii 20),
        recording-url: (string-ascii 200),
        transcription-url: (string-ascii 200),
        topics: (string-ascii 200),
        verified: bool,
        created-at: uint
    }
)

;; Community Stories
(define-map community-stories
    uint
    {
        title: (string-ascii 200),
        author: principal,
        content: (string-utf8 1000),
        story-date: uint,
        category: (string-ascii 50),
        tags: (string-ascii 200),
        featured: bool,
        likes: uint,
        created-at: uint
    }
)

;; Educational Events
(define-map educational-events
    uint
    {
        title: (string-ascii 200),
        organizer: principal,
        event-type: (string-ascii 50),
        event-date: uint,
        location: (string-ascii 100),
        capacity: uint,
        attendees: uint,
        status: (string-ascii 20),
        description: (string-utf8 500),
        created-at: uint
    }
)

;; Digitization Queue
(define-map digitization-queue
    uint
    {
        archive-id: uint,
        priority: uint,
        assigned-to: (optional principal),
        started-at: (optional uint),
        completed-at: (optional uint)
    }
)

;; Curator Registry
(define-map curators principal bool)

;; Archive Contributors
(define-map contributor-stats
    principal
    {
        archives-submitted: uint,
        stories-shared: uint,
        events-organized: uint,
        reputation-score: uint
    }
)

;; Event Attendees
(define-map event-registrations
    { event-id: uint, attendee: principal }
    { registered-at: uint, attended: bool }
)

;; Story Likes
(define-map story-likes
    { story-id: uint, user: principal }
    bool
)

;; Public Functions

;; Archive Management Functions
(define-public (submit-historical-archive 
    (title (string-ascii 200))
    (description (string-utf8 500))
    (item-type (string-ascii 50))
    (original-date uint)
    (location (string-ascii 100)))
    (let
        ((archive-id (+ (var-get archive-counter) u1)))
        (asserts! (> (len title) u0) err-invalid-input)
        (map-set historical-archives archive-id {
            title: title,
            description: description,
            item-type: item-type,
            original-date: original-date,
            contributor: tx-sender,
            digitization-status: "pending",
            location: location,
            curator: contract-owner,
            verified: false,
            created-at: stacks-block-height
        })
        (var-set archive-counter archive-id)
        (update-contributor-archives tx-sender)
        (ok archive-id)
    )
)

(define-public (update-digitization-status (archive-id uint) (new-status (string-ascii 20)))
    (let
        ((archive (unwrap! (map-get? historical-archives archive-id) err-not-found)))
        (asserts! (is-curator tx-sender) err-unauthorized)
        (map-set historical-archives archive-id 
            (merge archive { digitization-status: new-status }))
        (ok true)
    )
)

(define-public (verify-archive (archive-id uint))
    (let
        ((archive (unwrap! (map-get? historical-archives archive-id) err-not-found)))
        (asserts! (is-curator tx-sender) err-unauthorized)
        (map-set historical-archives archive-id 
            (merge archive { verified: true, curator: tx-sender }))
        (ok true)
    )
)

;; Oral History Functions
(define-public (record-oral-history
    (title (string-ascii 200))
    (interviewee (string-ascii 100))
    (interview-date uint)
    (duration-minutes uint)
    (recording-url (string-ascii 200))
    (topics (string-ascii 200)))
    (let
        ((history-id (+ (var-get oral-history-counter) u1)))
        (asserts! (> (len title) u0) err-invalid-input)
        (map-set oral-histories history-id {
            title: title,
            interviewee: interviewee,
            interviewer: tx-sender,
            interview-date: interview-date,
            duration-minutes: duration-minutes,
            transcription-status: "pending",
            recording-url: recording-url,
            transcription-url: "",
            topics: topics,
            verified: false,
            created-at: stacks-block-height
        })
        (var-set oral-history-counter history-id)
        (ok history-id)
    )
)

(define-public (update-transcription 
    (history-id uint) 
    (transcription-url (string-ascii 200))
    (status (string-ascii 20)))
    (let
        ((history (unwrap! (map-get? oral-histories history-id) err-not-found)))
        (asserts! (is-curator tx-sender) err-unauthorized)
        (map-set oral-histories history-id 
            (merge history { 
                transcription-url: transcription-url,
                transcription-status: status 
            }))
        (ok true)
    )
)

(define-public (verify-oral-history (history-id uint))
    (let
        ((history (unwrap! (map-get? oral-histories history-id) err-not-found)))
        (asserts! (is-curator tx-sender) err-unauthorized)
        (map-set oral-histories history-id 
            (merge history { verified: true }))
        (ok true)
    )
)

;; Community Story Functions
(define-public (share-community-story
    (title (string-ascii 200))
    (content (string-utf8 1000))
    (story-date uint)
    (category (string-ascii 50))
    (tags (string-ascii 200)))
    (let
        ((story-id (+ (var-get story-counter) u1)))
        (asserts! (> (len title) u0) err-invalid-input)
        (map-set community-stories story-id {
            title: title,
            author: tx-sender,
            content: content,
            story-date: story-date,
            category: category,
            tags: tags,
            featured: false,
            likes: u0,
            created-at: stacks-block-height
        })
        (var-set story-counter story-id)
        (update-contributor-stories tx-sender)
        (ok story-id)
    )
)

(define-public (like-story (story-id uint))
    (let
        ((story (unwrap! (map-get? community-stories story-id) err-not-found))
         (already-liked (default-to false (map-get? story-likes { story-id: story-id, user: tx-sender }))))
        (asserts! (not already-liked) err-already-exists)
        (map-set story-likes { story-id: story-id, user: tx-sender } true)
        (map-set community-stories story-id 
            (merge story { likes: (+ (get likes story) u1) }))
        (ok true)
    )
)

(define-public (feature-story (story-id uint))
    (let
        ((story (unwrap! (map-get? community-stories story-id) err-not-found)))
        (asserts! (is-curator tx-sender) err-unauthorized)
        (map-set community-stories story-id 
            (merge story { featured: true }))
        (ok true)
    )
)

;; Educational Event Functions
(define-public (create-educational-event
    (title (string-ascii 200))
    (event-type (string-ascii 50))
    (event-date uint)
    (location (string-ascii 100))
    (capacity uint)
    (description (string-utf8 500)))
    (let
        ((event-id (+ (var-get event-counter) u1)))
        (asserts! (> (len title) u0) err-invalid-input)
        (map-set educational-events event-id {
            title: title,
            organizer: tx-sender,
            event-type: event-type,
            event-date: event-date,
            location: location,
            capacity: capacity,
            attendees: u0,
            status: "scheduled",
            description: description,
            created-at: stacks-block-height
        })
        (var-set event-counter event-id)
        (update-contributor-events tx-sender)
        (ok event-id)
    )
)

(define-public (register-for-event (event-id uint))
    (let
        ((event (unwrap! (map-get? educational-events event-id) err-not-found))
         (already-registered (is-some (map-get? event-registrations { event-id: event-id, attendee: tx-sender }))))
        (asserts! (not already-registered) err-already-exists)
        (asserts! (< (get attendees event) (get capacity event)) err-invalid-status)
        (map-set event-registrations 
            { event-id: event-id, attendee: tx-sender }
            { registered-at: stacks-block-height, attended: false })
        (map-set educational-events event-id 
            (merge event { attendees: (+ (get attendees event) u1) }))
        (ok true)
    )
)

(define-public (mark-attendance (event-id uint) (attendee principal))
    (let
        ((event (unwrap! (map-get? educational-events event-id) err-not-found))
         (registration (unwrap! (map-get? event-registrations { event-id: event-id, attendee: attendee }) err-not-found)))
        (asserts! (is-eq tx-sender (get organizer event)) err-unauthorized)
        (map-set event-registrations 
            { event-id: event-id, attendee: attendee }
            (merge registration { attended: true }))
        (ok true)
    )
)

(define-public (update-event-status (event-id uint) (new-status (string-ascii 20)))
    (let
        ((event (unwrap! (map-get? educational-events event-id) err-not-found)))
        (asserts! (is-eq tx-sender (get organizer event)) err-unauthorized)
        (map-set educational-events event-id 
            (merge event { status: new-status }))
        (ok true)
    )
)

;; Curator Management
(define-public (add-curator (curator principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set curators curator true)
        (ok true)
    )
)

(define-public (remove-curator (curator principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set curators curator false)
        (ok true)
    )
)

;; Read-Only Functions
(define-read-only (get-archive (archive-id uint))
    (map-get? historical-archives archive-id)
)

(define-read-only (get-oral-history (history-id uint))
    (map-get? oral-histories history-id)
)

(define-read-only (get-community-story (story-id uint))
    (map-get? community-stories story-id)
)

(define-read-only (get-educational-event (event-id uint))
    (map-get? educational-events event-id)
)

(define-read-only (get-contributor-stats (contributor principal))
    (default-to 
        { archives-submitted: u0, stories-shared: u0, events-organized: u0, reputation-score: u0 }
        (map-get? contributor-stats contributor))
)

(define-read-only (is-curator (user principal))
    (default-to false (map-get? curators user))
)

(define-read-only (get-archive-count)
    (var-get archive-counter)
)

(define-read-only (get-oral-history-count)
    (var-get oral-history-counter)
)

(define-read-only (get-story-count)
    (var-get story-counter)
)

(define-read-only (get-event-count)
    (var-get event-counter)
)

(define-read-only (has-liked-story (story-id uint) (user principal))
    (default-to false (map-get? story-likes { story-id: story-id, user: user }))
)

(define-read-only (get-event-registration (event-id uint) (attendee principal))
    (map-get? event-registrations { event-id: event-id, attendee: attendee })
)

;; Private Functions
(define-private (update-contributor-archives (contributor principal))
    (let
        ((stats (get-contributor-stats contributor)))
        (map-set contributor-stats contributor 
            (merge stats { 
                archives-submitted: (+ (get archives-submitted stats) u1),
                reputation-score: (+ (get reputation-score stats) u10)
            }))
    )
)

(define-private (update-contributor-stories (contributor principal))
    (let
        ((stats (get-contributor-stats contributor)))
        (map-set contributor-stats contributor 
            (merge stats { 
                stories-shared: (+ (get stories-shared stats) u1),
                reputation-score: (+ (get reputation-score stats) u5)
            }))
    )
)

(define-private (update-contributor-events (contributor principal))
    (let
        ((stats (get-contributor-stats contributor)))
        (map-set contributor-stats contributor 
            (merge stats { 
                events-organized: (+ (get events-organized stats) u1),
                reputation-score: (+ (get reputation-score stats) u15)
            }))
    )
)

;; Initialize contract owner as curator
(map-set curators contract-owner true)

