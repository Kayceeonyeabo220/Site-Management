;; BuildGuard Compliance Smart Contract
;; A decentralized construction oversight system that ensures regulatory compliance through
;; blockchain-verified inspections, transparent violation tracking, and incentive-aligned
;; stake mechanisms. Licensed inspectors conduct auditable reviews while project owners
;; maintain real-time compliance visibility across all construction phases.

;; Primary contract administrator established at deployment
(define-constant contract-administrator tx-sender)

;; Access control and validation error codes
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-PROJECT-NOT-FOUND (err u101))
(define-constant ERR-INSPECTOR-NOT-FOUND (err u102))
(define-constant ERR-INVALID-STATUS (err u103))
(define-constant ERR-ALREADY-EXISTS (err u104))
(define-constant ERR-INVALID-PARAMETERS (err u105))
(define-constant ERR-INSUFFICIENT-STAKE (err u106))
(define-constant ERR-PROJECT-NOT-ACTIVE (err u107))
(define-constant ERR-VIOLATION-NOT-FOUND (err u108))

;; System-wide tracking counters
(define-data-var total-projects-registered uint u0)
(define-data-var total-inspections-completed uint u0)
(define-data-var total-violations-reported uint u0)
(define-data-var required-inspector-stake uint u1000000)

;; Project lifecycle status constants
(define-constant status-pending-approval u0)
(define-constant status-active u1)
(define-constant status-completed u2)
(define-constant status-suspended u3)
(define-constant status-cancelled u4)

;; Regulatory compliance status constants
(define-constant compliance-under-review u0)
(define-constant compliance-approved u1)
(define-constant compliance-rejected u2)
(define-constant compliance-needs-correction u3)

;; Inspection result classification constants
(define-constant result-pending u0)
(define-constant result-passed u1)
(define-constant result-failed u2)
(define-constant result-conditional u3)

;; Violation severity classification constants
(define-constant severity-minor u1)
(define-constant severity-moderate u2)
(define-constant severity-major u3)
(define-constant severity-critical u4)

;; Violation resolution status constants
(define-constant violation-open u0)
(define-constant violation-resolved u1)
(define-constant violation-disputed u2)

;; Comprehensive construction project registry with status and compliance tracking
(define-map construction-projects
  { project-identifier: uint }
  {
    project-owner: principal,
    project-name: (string-ascii 100),
    project-description: (string-ascii 500),
    project-location: (string-ascii 200),
    current-status: uint,
    current-compliance-status: uint,
    registration-block-height: uint,
    last-updated-block-height: uint,
    expected-completion-date: uint,
    total-inspections-performed: uint,
    successful-inspections-count: uint
  }
)

;; Licensed inspector registry with credentials and performance history
(define-map certified-inspectors
  { inspector-principal: principal }
  {
    inspector-name: (string-ascii 50),
    professional-license-number: (string-ascii 50),
    area-of-specialization: (string-ascii 100),
    currently-active: bool,
    deposited-stake-amount: uint,
    inspections-performed: uint,
    performance-reputation-score: uint,
    registration-block-height: uint
  }
)

;; Financial accountability stakes held by certified inspectors
(define-map inspector-financial-stakes
  { inspector-principal: principal }
  { deposited-tokens: uint }
)

;; Detailed inspection records with cryptographic verification
(define-map inspection-records
  { inspection-identifier: uint }
  {
    associated-project-id: uint,
    performing-inspector: principal,
    inspection-category: (string-ascii 50),
    inspection-outcome: uint,
    inspector-notes: (string-ascii 500),
    inspection-block-height: uint,
    cryptographic-verification-hash: (buff 32)
  }
)

;; Compliance violation records with severity and resolution tracking
(define-map compliance-violations
  { violation-identifier: uint }
  {
    associated-project-id: uint,
    reporting-inspector: principal,
    violation-category: (string-ascii 100),
    violation-severity-level: uint,
    violation-description: (string-ascii 500),
    current-resolution-status: uint,
    reported-block-height: uint,
    resolved-block-height: (optional uint)
  }
)

;; Delegated project management authorization records
(define-map authorized-project-managers
  { project-identifier: uint, manager-principal: principal }
  { has-authorization: bool }
)

;; Retrieves complete project information by unique identifier
(define-read-only (get-project-details (project-identifier uint))
  (map-get? construction-projects { project-identifier: project-identifier })
)

;; Retrieves inspector profile and performance metrics
(define-read-only (get-inspector-profile (inspector-principal principal))
  (map-get? certified-inspectors { inspector-principal: inspector-principal })
)

;; Retrieves detailed inspection record by identifier
(define-read-only (get-inspection-record (inspection-identifier uint))
  (map-get? inspection-records { inspection-identifier: inspection-identifier })
)

;; Retrieves violation record with resolution status
(define-read-only (get-violation-details (violation-identifier uint))
  (map-get? compliance-violations { violation-identifier: violation-identifier })
)

;; Returns system-wide count of registered projects
(define-read-only (get-total-projects)
  (var-get total-projects-registered)
)

;; Returns system-wide count of completed inspections
(define-read-only (get-total-inspections)
  (var-get total-inspections-completed)
)

;; Returns system-wide count of reported violations
(define-read-only (get-total-violations)
  (var-get total-violations-reported)
)

;; Verifies if principal has project management authorization
(define-read-only (check-project-management-authority (project-identifier uint) (user-principal principal))
  (let ((project-details (unwrap! (get-project-details project-identifier) false)))
    (or 
      (is-eq (get project-owner project-details) user-principal)
      (default-to false (get has-authorization (map-get? authorized-project-managers { project-identifier: project-identifier, manager-principal: user-principal })))
    )
  )
)

;; Validates inspector certification status and stake requirement
(define-read-only (verify-inspector-eligibility (inspector-principal principal))
  (match (get-inspector-profile inspector-principal)
    inspector-details (and 
      (get currently-active inspector-details)
      (>= (get deposited-tokens (default-to { deposited-tokens: u0 } (map-get? inspector-financial-stakes { inspector-principal: inspector-principal }))) (var-get required-inspector-stake))
    )
    false
  )
)

;; Calculates project compliance percentage based on inspection success rate
(define-read-only (calculate-project-compliance-score (project-identifier uint))
  (match (get-project-details project-identifier)
    project-details 
      (let ((total-inspections (get total-inspections-performed project-details))
            (passed-inspections (get successful-inspections-count project-details)))
        (if (is-eq total-inspections u0)
          u0
          (/ (* passed-inspections u100) total-inspections)
        )
      )
    u0
  )
)

;; Validates that string content meets length requirements
(define-private (validate-string-length (text-content (string-ascii 500)))
  (and (> (len text-content) u0) (<= (len text-content) u500))
)

;; Confirms project exists in registry
(define-private (confirm-project-exists (project-identifier uint))
  (is-some (get-project-details project-identifier))
)

;; Confirms inspector exists in registry
(define-private (confirm-inspector-exists (inspector-principal principal))
  (is-some (get-inspector-profile inspector-principal))
)

;; Confirms violation exists in records
(define-private (confirm-violation-exists (violation-identifier uint))
  (is-some (get-violation-details violation-identifier))
)

;; Registers new construction project with validation and initial compliance status
(define-public (register-construction-project (project-name (string-ascii 100)) (project-description (string-ascii 500)) (project-location (string-ascii 200)) (completion-date uint))
  (let ((new-project-id (+ (var-get total-projects-registered) u1))
        (validated-name (if (and (> (len project-name) u0) (<= (len project-name) u100)) project-name ""))
        (validated-description (if (and (>= (len project-description) u0) (<= (len project-description) u500)) project-description ""))
        (validated-location (if (and (> (len project-location) u0) (<= (len project-location) u200)) project-location "")))
    (begin
      (asserts! (> (len validated-name) u0) ERR-INVALID-PARAMETERS)
      (asserts! (> (len validated-location) u0) ERR-INVALID-PARAMETERS)
      (asserts! (> completion-date block-height) ERR-INVALID-PARAMETERS)
      
      (map-set construction-projects
        { project-identifier: new-project-id }
        {
          project-owner: tx-sender,
          project-name: validated-name,
          project-description: validated-description,
          project-location: validated-location,
          current-status: status-pending-approval,
          current-compliance-status: compliance-under-review,
          registration-block-height: block-height,
          last-updated-block-height: block-height,
          expected-completion-date: completion-date,
          total-inspections-performed: u0,
          successful-inspections-count: u0
        }
      )
      
      (var-set total-projects-registered new-project-id)
      (ok new-project-id)
    )
  )
)

;; Registers certified inspector with professional credentials and required stake deposit
(define-public (register-certified-inspector (inspector-name (string-ascii 50)) (license-number (string-ascii 50)) (specialization (string-ascii 100)))
  (let ((stake-requirement (var-get required-inspector-stake))
        (validated-name (if (and (> (len inspector-name) u0) (<= (len inspector-name) u50)) inspector-name ""))
        (validated-license (if (and (> (len license-number) u0) (<= (len license-number) u50)) license-number ""))
        (validated-specialization (if (and (>= (len specialization) u0) (<= (len specialization) u100)) specialization "")))
    (begin
      (asserts! (> (len validated-name) u0) ERR-INVALID-PARAMETERS)
      (asserts! (> (len validated-license) u0) ERR-INVALID-PARAMETERS)
      (asserts! (is-none (get-inspector-profile tx-sender)) ERR-ALREADY-EXISTS)
      
      (try! (stx-transfer? stake-requirement tx-sender (as-contract tx-sender)))
      
      (map-set certified-inspectors
        { inspector-principal: tx-sender }
        {
          inspector-name: validated-name,
          professional-license-number: validated-license,
          area-of-specialization: validated-specialization,
          currently-active: true,
          deposited-stake-amount: stake-requirement,
          inspections-performed: u0,
          performance-reputation-score: u100,
          registration-block-height: block-height
        }
      )
      
      (map-set inspector-financial-stakes
        { inspector-principal: tx-sender }
        { deposited-tokens: stake-requirement }
      )
      
      (ok true)
    )
  )
)

;; Updates project lifecycle status with proper authorization checks
(define-public (update-project-lifecycle-status (project-identifier uint) (new-status uint))
  (let ((project-details (unwrap! (get-project-details project-identifier) ERR-PROJECT-NOT-FOUND)))
    (begin
      (asserts! (confirm-project-exists project-identifier) ERR-PROJECT-NOT-FOUND)
      (asserts! (check-project-management-authority project-identifier tx-sender) ERR-UNAUTHORIZED-ACCESS)
      (asserts! (<= new-status status-cancelled) ERR-INVALID-STATUS)
      
      (map-set construction-projects
        { project-identifier: project-identifier }
        (merge project-details { 
          current-status: new-status, 
          last-updated-block-height: block-height 
        })
      )
      
      (ok true)
    )
  )
)

;; Records completed inspection with cryptographic verification and updates metrics
(define-public (record-inspection-results 
                 (project-identifier uint) 
                 (inspection-category (string-ascii 50)) 
                 (inspection-outcome uint) 
                 (inspector-notes (string-ascii 500))
                 (verification-hash (buff 32)))
  (let ((project-details (unwrap! (get-project-details project-identifier) ERR-PROJECT-NOT-FOUND))
        (new-inspection-id (+ (var-get total-inspections-completed) u1))
        (validated-category (if (and (> (len inspection-category) u0) (<= (len inspection-category) u50)) inspection-category ""))
        (validated-notes (if (and (>= (len inspector-notes) u0) (<= (len inspector-notes) u500)) inspector-notes ""))
        (validated-hash (if (is-eq (len verification-hash) u32) verification-hash 0x00000000000000000000000000000000)))
    (begin
      (asserts! (confirm-project-exists project-identifier) ERR-PROJECT-NOT-FOUND)
      (asserts! (verify-inspector-eligibility tx-sender) ERR-UNAUTHORIZED-ACCESS)
      (asserts! (is-eq (get current-status project-details) status-active) ERR-PROJECT-NOT-ACTIVE)
      (asserts! (<= inspection-outcome result-conditional) ERR-INVALID-PARAMETERS)
      (asserts! (> (len validated-category) u0) ERR-INVALID-PARAMETERS)
      
      (map-set inspection-records
        { inspection-identifier: new-inspection-id }
        {
          associated-project-id: project-identifier,
          performing-inspector: tx-sender,
          inspection-category: validated-category,
          inspection-outcome: inspection-outcome,
          inspector-notes: validated-notes,
          inspection-block-height: block-height,
          cryptographic-verification-hash: validated-hash
        }
      )
      
      (let ((updated-inspection-count (+ (get total-inspections-performed project-details) u1))
            (updated-success-count (if (or (is-eq inspection-outcome result-passed) (is-eq inspection-outcome result-conditional))
                              (+ (get successful-inspections-count project-details) u1)
                              (get successful-inspections-count project-details))))
        (map-set construction-projects
          { project-identifier: project-identifier }
          (merge project-details {
            total-inspections-performed: updated-inspection-count,
            successful-inspections-count: updated-success-count,
            last-updated-block-height: block-height
          })
        )
      )
      
      (match (get-inspector-profile tx-sender)
        inspector-details
          (map-set certified-inspectors
            { inspector-principal: tx-sender }
            (merge inspector-details {
              inspections-performed: (+ (get inspections-performed inspector-details) u1)
            })
          )
        false
      )
      
      (var-set total-inspections-completed new-inspection-id)
      (ok new-inspection-id)
    )
  )
)

;; Documents compliance violation with automatic status updates based on severity
(define-public (document-compliance-violation 
                 (project-identifier uint) 
                 (violation-category (string-ascii 100)) 
                 (severity-level uint) 
                 (violation-description (string-ascii 500)))
  (let ((project-details (unwrap! (get-project-details project-identifier) ERR-PROJECT-NOT-FOUND))
        (new-violation-id (+ (var-get total-violations-reported) u1))
        (validated-category (if (and (> (len violation-category) u0) (<= (len violation-category) u100)) violation-category ""))
        (validated-description (if (and (> (len violation-description) u0) (<= (len violation-description) u500)) violation-description "")))
    (begin
      (asserts! (confirm-project-exists project-identifier) ERR-PROJECT-NOT-FOUND)
      (asserts! (verify-inspector-eligibility tx-sender) ERR-UNAUTHORIZED-ACCESS)
      (asserts! (and (>= severity-level severity-minor) (<= severity-level severity-critical)) ERR-INVALID-PARAMETERS)
      (asserts! (> (len validated-category) u0) ERR-INVALID-PARAMETERS)
      (asserts! (> (len validated-description) u0) ERR-INVALID-PARAMETERS)
      
      (map-set compliance-violations
        { violation-identifier: new-violation-id }
        {
          associated-project-id: project-identifier,
          reporting-inspector: tx-sender,
          violation-category: validated-category,
          violation-severity-level: severity-level,
          violation-description: validated-description,
          current-resolution-status: violation-open,
          reported-block-height: block-height,
          resolved-block-height: none
        }
      )
      
      (if (>= severity-level severity-major)
        (map-set construction-projects
          { project-identifier: project-identifier }
          (merge project-details { 
            current-compliance-status: compliance-rejected,
            current-status: status-suspended,
            last-updated-block-height: block-height
          })
        )
        (map-set construction-projects
          { project-identifier: project-identifier }
          (merge project-details { 
            current-compliance-status: compliance-needs-correction,
            last-updated-block-height: block-height
          })
        )
      )
      
      (var-set total-violations-reported new-violation-id)
      (ok new-violation-id)
    )
  )
)

;; Marks violation as resolved by authorized project manager
(define-public (mark-violation-resolved (violation-identifier uint))
  (let ((violation-details (unwrap! (get-violation-details violation-identifier) ERR-VIOLATION-NOT-FOUND)))
    (begin
      (asserts! (confirm-violation-exists violation-identifier) ERR-VIOLATION-NOT-FOUND)
      (asserts! (check-project-management-authority (get associated-project-id violation-details) tx-sender) ERR-UNAUTHORIZED-ACCESS)
      (asserts! (is-eq (get current-resolution-status violation-details) violation-open) ERR-INVALID-STATUS)
      
      (map-set compliance-violations
        { violation-identifier: violation-identifier }
        (merge violation-details {
          current-resolution-status: violation-resolved,
          resolved-block-height: (some block-height)
        })
      )
      
      (ok true)
    )
  )
)

;; Grants project management authority to additional principals
(define-public (grant-management-authorization (project-identifier uint) (manager-principal principal))
  (let ((project-details (unwrap! (get-project-details project-identifier) ERR-PROJECT-NOT-FOUND))
        (validated-manager (if (not (is-eq manager-principal tx-sender)) manager-principal tx-sender)))
    (begin
      (asserts! (confirm-project-exists project-identifier) ERR-PROJECT-NOT-FOUND)
      (asserts! (is-eq (get project-owner project-details) tx-sender) ERR-UNAUTHORIZED-ACCESS)
      (asserts! (not (is-eq validated-manager tx-sender)) ERR-INVALID-PARAMETERS)
      
      (map-set authorized-project-managers
        { project-identifier: project-identifier, manager-principal: validated-manager }
        { has-authorization: true }
      )
      
      (ok true)
    )
  )
)

;; Revokes previously granted management authorization
(define-public (revoke-management-authorization (project-identifier uint) (manager-principal principal))
  (let ((project-details (unwrap! (get-project-details project-identifier) ERR-PROJECT-NOT-FOUND))
        (authorization-key { project-identifier: project-identifier, manager-principal: manager-principal }))
    (begin
      (asserts! (confirm-project-exists project-identifier) ERR-PROJECT-NOT-FOUND)
      (asserts! (is-eq (get project-owner project-details) tx-sender) ERR-UNAUTHORIZED-ACCESS)
      (asserts! (is-some (map-get? authorized-project-managers authorization-key)) ERR-UNAUTHORIZED-ACCESS)
      
      (map-delete authorized-project-managers authorization-key)
      
      (ok true)
    )
  )
)

;; Deactivates inspector certification and returns financial stake
(define-public (deactivate-inspector-certification (inspector-principal principal))
  (let ((inspector-details (unwrap! (get-inspector-profile inspector-principal) ERR-INSPECTOR-NOT-FOUND))
        (validated-principal inspector-principal))
    (begin
      (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
      (asserts! (confirm-inspector-exists validated-principal) ERR-INSPECTOR-NOT-FOUND)
      
      (map-set certified-inspectors
        { inspector-principal: validated-principal }
        (merge inspector-details { currently-active: false })
      )
      
      (let ((stake-details (unwrap! (map-get? inspector-financial-stakes { inspector-principal: validated-principal }) ERR-INSPECTOR-NOT-FOUND)))
        (try! (as-contract (stx-transfer? (get deposited-tokens stake-details) tx-sender validated-principal)))
        (map-delete inspector-financial-stakes { inspector-principal: validated-principal })
      )
      
      (ok true)
    )
  )
)

;; Updates minimum stake requirement for inspector registration
(define-public (adjust-stake-requirement (new-stake-amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (> new-stake-amount u0) ERR-INVALID-PARAMETERS)
    
    (var-set required-inspector-stake new-stake-amount)
    (ok true)
  )
)