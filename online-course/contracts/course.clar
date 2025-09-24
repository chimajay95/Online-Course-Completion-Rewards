;; Online Course Completion Rewards Smart Contract
;; Manages course enrollment, completion tracking, and reward distribution

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_COURSE_NOT_FOUND (err u101))
(define-constant ERR_ALREADY_ENROLLED (err u102))
(define-constant ERR_NOT_ENROLLED (err u103))
(define-constant ERR_ALREADY_COMPLETED (err u104))
(define-constant ERR_COURSE_INACTIVE (err u105))
(define-constant ERR_INSUFFICIENT_REWARD_POOL (err u106))
(define-constant ERR_INVALID_COMPLETION_PERCENTAGE (err u107))
(define-constant ERR_COURSE_ALREADY_EXISTS (err u108))

;; Data Variables
(define-data-var next-course-id uint u1)
(define-data-var total-reward-pool uint u0)

;; Data Maps
(define-map courses
  { course-id: uint }
  {
    title: (string-ascii 100),
    instructor: principal,
    reward-amount: uint,
    min-completion-percentage: uint,
    total-enrolled: uint,
    total-completed: uint,
    is-active: bool,
    created-at: uint
  }
)

(define-map enrollments
  { course-id: uint, student: principal }
  {
    enrolled-at: uint,
    completion-percentage: uint,
    is-completed: bool,
    reward-claimed: bool,
    completed-at: (optional uint)
  }
)

(define-map student-stats
  { student: principal }
  {
    courses-enrolled: uint,
    courses-completed: uint,
    total-rewards-earned: uint,
    level: uint
  }
)

(define-map instructor-stats
  { instructor: principal }
  {
    courses-created: uint,
    total-students: uint,
    success-rate: uint
  }
)

;; Read-only functions
(define-read-only (get-course (course-id uint))
  (map-get? courses { course-id: course-id })
)

(define-read-only (get-enrollment (course-id uint) (student principal))
  (map-get? enrollments { course-id: course-id, student: student })
)

(define-read-only (get-student-stats (student principal))
  (default-to 
    { courses-enrolled: u0, courses-completed: u0, total-rewards-earned: u0, level: u1 }
    (map-get? student-stats { student: student })
  )
)

(define-read-only (get-instructor-stats (instructor principal))
  (default-to
    { courses-created: u0, total-students: u0, success-rate: u0 }
    (map-get? instructor-stats { instructor: instructor })
  )
)

(define-read-only (get-total-reward-pool)
  (var-get total-reward-pool)
)

(define-read-only (is-student-enrolled (course-id uint) (student principal))
  (is-some (get-enrollment course-id student))
)

(define-read-only (calculate-student-level (completed-courses uint))
  (if (>= completed-courses u50) u5
    (if (>= completed-courses u20) u4
      (if (>= completed-courses u10) u3
        (if (>= completed-courses u5) u2 u1)
      )
    )
  )
)

;; Public functions
(define-public (create-course (title (string-ascii 100)) (reward-amount uint) (min-completion-percentage uint))
  (let (
    (course-id (var-get next-course-id))
    (instructor tx-sender)
  )
    (asserts! (> (len title) u0) ERR_COURSE_NOT_FOUND)
    (asserts! (and (> min-completion-percentage u0) (<= min-completion-percentage u100)) ERR_INVALID_COMPLETION_PERCENTAGE)
    (asserts! (and (> reward-amount u0) (<= reward-amount u1000000000)) ERR_INSUFFICIENT_REWARD_POOL)
    
    (map-set courses
      { course-id: course-id }
      {
        title: title,
        instructor: instructor,
        reward-amount: reward-amount,
        min-completion-percentage: min-completion-percentage,
        total-enrolled: u0,
        total-completed: u0,
        is-active: true,
        created-at: block-height
      }
    )
    
    ;; Update instructor stats
    (let ((current-stats (get-instructor-stats instructor)))
      (map-set instructor-stats
        { instructor: instructor }
        (merge current-stats { courses-created: (+ (get courses-created current-stats) u1) })
      )
    )
    
    (var-set next-course-id (+ course-id u1))
    (ok course-id)
  )
)

(define-public (enroll-in-course (course-id uint))
  (let (
    (course (unwrap! (get-course course-id) ERR_COURSE_NOT_FOUND))
    (student tx-sender)
  )
    (asserts! (get is-active course) ERR_COURSE_INACTIVE)
    (asserts! (is-none (get-enrollment course-id student)) ERR_ALREADY_ENROLLED)
    
    ;; Create enrollment record
    (map-set enrollments
      { course-id: course-id, student: student }
      {
        enrolled-at: block-height,
        completion-percentage: u0,
        is-completed: false,
        reward-claimed: false,
        completed-at: none
      }
    )
    
    ;; Update course stats
    (map-set courses
      { course-id: course-id }
      (merge course { total-enrolled: (+ (get total-enrolled course) u1) })
    )
    
    ;; Update student stats
    (let ((current-stats (get-student-stats student)))
      (map-set student-stats
        { student: student }
        (merge current-stats { courses-enrolled: (+ (get courses-enrolled current-stats) u1) })
      )
    )
    
    ;; Update instructor stats
    (let ((instructor (get instructor course)))
      (let ((instructor-current-stats (get-instructor-stats instructor)))
        (map-set instructor-stats
          { instructor: instructor }
          (merge instructor-current-stats { total-students: (+ (get total-students instructor-current-stats) u1) })
        )
      )
    )
    
    (ok true)
  )
)

(define-public (update-completion (course-id uint) (student principal) (completion-percentage uint))
  (let (
    (course (unwrap! (get-course course-id) ERR_COURSE_NOT_FOUND))
    (enrollment (unwrap! (get-enrollment course-id student) ERR_NOT_ENROLLED))
  )
    (asserts! (or (is-eq tx-sender (get instructor course)) (is-eq tx-sender CONTRACT_OWNER)) ERR_NOT_AUTHORIZED)
    (asserts! (and (>= completion-percentage u0) (<= completion-percentage u100)) ERR_INVALID_COMPLETION_PERCENTAGE)
    (asserts! (not (get is-completed enrollment)) ERR_ALREADY_COMPLETED)
    
    (let (
      (is-now-completed (>= completion-percentage (get min-completion-percentage course)))
      (updated-enrollment (merge enrollment 
        { 
          completion-percentage: completion-percentage,
          is-completed: is-now-completed,
          completed-at: (if is-now-completed (some block-height) none)
        }
      ))
    )
      ;; Update enrollment
      (map-set enrollments { course-id: course-id, student: student } updated-enrollment)
      
      ;; If course is now completed, update stats
      (if is-now-completed
        (begin
          ;; Update course completion count
          (map-set courses
            { course-id: course-id }
            (merge course { total-completed: (+ (get total-completed course) u1) })
          )
          
          ;; Update student stats and level
          (let ((current-student-stats (get-student-stats student)))
            (let ((new-completed (+ (get courses-completed current-student-stats) u1)))
              (map-set student-stats
                { student: student }
                (merge current-student-stats 
                  { 
                    courses-completed: new-completed,
                    level: (calculate-student-level new-completed)
                  }
                )
              )
            )
          )
          
          ;; Update instructor success rate
          (let ((instructor (get instructor course)))
            (let ((instructor-current-stats (get-instructor-stats instructor)))
              (let ((total-students (get total-students instructor-current-stats)))
                (if (> total-students u0)
                  (let ((current-completions (+ (get total-completed course) u1)))
                    (map-set instructor-stats
                      { instructor: instructor }
                      (merge instructor-current-stats 
                        { success-rate: (/ (* current-completions u100) total-students) }
                      )
                    )
                  )
                  false
                )
              )
            )
          )
        )
        false
      )
      
      (ok is-now-completed)
    )
  )
)

(define-public (claim-reward (course-id uint))
  (let (
    (course (unwrap! (get-course course-id) ERR_COURSE_NOT_FOUND))
    (enrollment (unwrap! (get-enrollment course-id tx-sender) ERR_NOT_ENROLLED))
    (student tx-sender)
  )
    (asserts! (get is-completed enrollment) ERR_NOT_ENROLLED)
    (asserts! (not (get reward-claimed enrollment)) ERR_ALREADY_COMPLETED)
    (asserts! (>= (var-get total-reward-pool) (get reward-amount course)) ERR_INSUFFICIENT_REWARD_POOL)
    
    ;; Update enrollment to mark reward as claimed
    (map-set enrollments
      { course-id: course-id, student: student }
      (merge enrollment { reward-claimed: true })
    )
    
    ;; Update student total rewards
    (let ((current-stats (get-student-stats student)))
      (map-set student-stats
        { student: student }
        (merge current-stats 
          { total-rewards-earned: (+ (get total-rewards-earned current-stats) (get reward-amount course)) }
        )
      )
    )
    
    ;; Deduct from reward pool
    (var-set total-reward-pool (- (var-get total-reward-pool) (get reward-amount course)))
    
    (ok (get reward-amount course))
  )
)

(define-public (add-to-reward-pool (amount uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (asserts! (and (> amount u0) (<= amount u1000000000)) ERR_INSUFFICIENT_REWARD_POOL)
    (asserts! (<= (+ (var-get total-reward-pool) amount) u999999999999) ERR_INSUFFICIENT_REWARD_POOL)
    (var-set total-reward-pool (+ (var-get total-reward-pool) amount))
    (ok (var-get total-reward-pool))
  )
)

(define-public (toggle-course-status (course-id uint))
  (let (
    (course (unwrap! (get-course course-id) ERR_COURSE_NOT_FOUND))
  )
    (asserts! (or (is-eq tx-sender (get instructor course)) (is-eq tx-sender CONTRACT_OWNER)) ERR_NOT_AUTHORIZED)
    
    (map-set courses
      { course-id: course-id }
      (merge course { is-active: (not (get is-active course)) })
    )
    
    (ok (not (get is-active course)))
  )
)