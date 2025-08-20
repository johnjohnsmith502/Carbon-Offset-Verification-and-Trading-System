;; Retirement and Compliance Contract
;; Handles credit retirement and compliance reporting

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u500))
(define-constant ERR-CREDIT-NOT-FOUND (err u501))
(define-constant ERR-CREDIT-ALREADY-RETIRED (err u502))
(define-constant ERR-INVALID-INPUT (err u503))
(define-constant ERR-ORGANIZATION-NOT-FOUND (err u504))
(define-constant ERR-RETIREMENT-NOT-FOUND (err u505))
(define-constant ERR-GOAL-NOT-FOUND (err u506))
(define-constant ERR-INSUFFICIENT-CREDITS (err u507))
(define-constant ERR-INVALID-DATE (err u508))
(define-constant ERR-GOAL-ALREADY-EXISTS (err u509))
(define-constant ERR-INVALID-STATUS (err u510))

;; Retirement Reason Constants
(define-constant REASON-VOLUNTARY u0)
(define-constant REASON-COMPLIANCE u1)
(define-constant REASON-OFFSETTING u2)
(define-constant REASON-CSR u3)
(define-constant REASON-NET-ZERO u4)

;; Organization Type Constants
(define-constant ORG-TYPE-CORPORATION u0)
(define-constant ORG-TYPE-GOVERNMENT u1)
(define-constant ORG-TYPE-NGO u2)
(define-constant ORG-TYPE-INDIVIDUAL u3)

;; Goal Status Constants
(define-constant GOAL-STATUS-ACTIVE u0)
(define-constant GOAL-STATUS-ACHIEVED u1)
(define-constant GOAL-STATUS-EXPIRED u2)
(define-constant GOAL-STATUS-CANCELLED u3)

;; Data Variables
(define-data-var next-retirement-id uint u1)
(define-data-var next-organization-id uint u1)
(define-data-var next-goal-id uint u1)
(define-data-var total-retirements uint u0)
(define-data-var total-credits-retired uint u0)
(define-data-var total-organizations uint u0)

;; Data Maps
(define-map retirements
  { retirement-id: uint }
  {
    organization-id: uint,
    retiree: principal,
    credit-id: uint,
    project-id: uint,
    amount: uint,
    reason: uint,
    purpose: (string-ascii 200),
    beneficiary: (string-ascii 100),
    retirement-date: uint,
    vintage-year: uint,
    certificate-hash: (string-ascii 64),
    created-at: uint
  }
)

(define-map organizations
  { organization-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    organization-type: uint,
    registration-number: (string-ascii 50),
    country: (string-ascii 50),
    industry: (string-ascii 50),
    website: (string-ascii 100),
    contact-email: (string-ascii 100),
    verified: bool,
    registered-at: uint,
    updated-at: uint
  }
)

(define-map organization-addresses
  { owner: principal }
  { organization-id: uint }
)

(define-map sustainability-goals
  { goal-id: uint }
  {
    organization-id: uint,
    goal-name: (string-ascii 100),
    target-emissions: uint,
    target-date: uint,
    baseline-year: uint,
    baseline-emissions: uint,
    current-progress: uint,
    credits-retired: uint,
    status: uint,
    created-at: uint,
    updated-at: uint
  }
)

(define-map compliance-reports
  { organization-id: uint, reporting-year: uint }
  {
    total-emissions: uint,
    total-offsets: uint,
    net-emissions: uint,
    credits-retired: uint,
    compliance-status: bool,
    report-hash: (string-ascii 64),
    submitted-at: uint,
    verified: bool
  }
)

(define-map retirement-certificates
  { retirement-id: uint }
  {
    certificate-number: (string-ascii 50),
    issuer: (string-ascii 100),
    issue-date: uint,
    verification-url: (string-ascii 200),
    metadata-hash: (string-ascii 64)
  }
)

(define-map organization-retirement-totals
  { organization-id: uint }
  {
    total-retired: uint,
    voluntary-retired: uint,
    compliance-retired: uint,
    last-retirement: uint
  }
)

(define-map project-retirement-stats
  { project-id: uint }
  {
    total-retired: uint,
    unique-retirees: uint,
    last-retirement: uint
  }
)

;; Authorization Functions
(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (is-organization-owner (organization-id uint))
  (match (map-get? organizations { organization-id: organization-id })
    org (is-eq tx-sender (get owner org))
    false
  )
)

(define-private (has-organization (user principal))
  (is-some (map-get? organization-addresses { owner: user }))
)

;; Validation Functions
(define-private (is-valid-retirement-reason (reason uint))
  (and
    (>= reason REASON-VOLUNTARY)
    (<= reason REASON-NET-ZERO)
  )
)

(define-private (is-valid-organization-type (org-type uint))
  (and
    (>= org-type ORG-TYPE-CORPORATION)
    (<= org-type ORG-TYPE-INDIVIDUAL)
  )
)

(define-private (is-valid-goal-status (status uint))
  (and
    (>= status GOAL-STATUS-ACTIVE)
    (<= status GOAL-STATUS-CANCELLED)
  )
)

(define-private (is-future-date (date uint))
  (let
    (
      (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
    )
    (> date current-time)
  )
)

;; Helper Functions
(define-private (update-organization-totals (organization-id uint) (amount uint) (reason uint))
  (let
    (
      (current-totals (default-to
        { total-retired: u0, voluntary-retired: u0, compliance-retired: u0, last-retirement: u0 }
        (map-get? organization-retirement-totals { organization-id: organization-id })
      ))
      (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
    )
    (map-set organization-retirement-totals
      { organization-id: organization-id }
      {
        total-retired: (+ (get total-retired current-totals) amount),
        voluntary-retired: (if (is-eq reason REASON-VOLUNTARY)
          (+ (get voluntary-retired current-totals) amount)
          (get voluntary-retired current-totals)
        ),
        compliance-retired: (if (is-eq reason REASON-COMPLIANCE)
          (+ (get compliance-retired current-totals) amount)
          (get compliance-retired current-totals)
        ),
        last-retirement: current-time
      }
    )
  )
)

(define-private (update-project-retirement-stats (project-id uint) (organization-id uint))
  (let
    (
      (current-stats (default-to
        { total-retired: u0, unique-retirees: u0, last-retirement: u0 }
        (map-get? project-retirement-stats { project-id: project-id })
      ))
      (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
    )
    (map-set project-retirement-stats
      { project-id: project-id }
      {
        total-retired: (+ (get total-retired current-stats) u1),
        unique-retirees: (+ (get unique-retirees current-stats) u1), ;; Simplified - would need better tracking
        last-retirement: current-time
      }
    )
  )
)

;; Public Functions

;; Register an organization for compliance tracking
(define-public (register-organization
  (name (string-ascii 100))
  (organization-type uint)
  (registration-number (string-ascii 50))
  (country (string-ascii 50))
  (industry (string-ascii 50))
  (website (string-ascii 100))
  (contact-email (string-ascii 100))
)
  (let
    (
      (organization-id (var-get next-organization-id))
      (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
    )
    (asserts! (is-none (map-get? organization-addresses { owner: tx-sender })) ERR-ORGANIZATION-NOT-FOUND)
    (asserts! (> (len name) u0) ERR-INVALID-INPUT)
    (asserts! (is-valid-organization-type organization-type) ERR-INVALID-INPUT)
    (asserts! (> (len registration-number) u0) ERR-INVALID-INPUT)
    (asserts! (> (len country) u0) ERR-INVALID-INPUT)
    (asserts! (> (len industry) u0) ERR-INVALID-INPUT)

    (map-set organizations
      { organization-id: organization-id }
      {
        owner: tx-sender,
        name: name,
        organization-type: organization-type,
        registration-number: registration-number,
        country: country,
        industry: industry,
        website: website,
        contact-email: contact-email,
        verified: false,
        registered-at: current-time,
        updated-at: current-time
      }
    )

    (map-set organization-addresses
      { owner: tx-sender }
      { organization-id: organization-id }
    )

    (var-set next-organization-id (+ organization-id u1))
    (var-set total-organizations (+ (var-get total-organizations) u1))

    (ok organization-id)
  )
)

;; Verify an organization (admin only)
(define-public (verify-organization (organization-id uint))
  (let
    (
      (org (unwrap! (map-get? organizations { organization-id: organization-id }) ERR-ORGANIZATION-NOT-FOUND))
      (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
    )
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)

    (map-set organizations
      { organization-id: organization-id }
      (merge org {
        verified: true,
        updated-at: current-time
      })
    )

    (ok true)
  )
)

;; Retire carbon credits permanently
(define-public (retire-credits
  (credit-id uint)
  (project-id uint)
  (amount uint)
  (reason uint)
  (purpose (string-ascii 200))
  (beneficiary (string-ascii 100))
)
  (let
    (
      (retirement-id (var-get next-retirement-id))
      (organization-record (map-get? organization-addresses { owner: tx-sender }))
      (organization-id (if (is-some organization-record)
        (get organization-id (unwrap-panic organization-record))
        u0
      ))
      (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
      ;; Fixed sha256 function call - removed unwrap-panic and simplified hash generation
      (retirement-id-buff (unwrap-panic (to-consensus-buff? retirement-id)))
      (time-buff (unwrap-panic (to-consensus-buff? current-time)))
      (combined-buff (concat retirement-id-buff time-buff))
      (certificate-hash (sha256 combined-buff))
    )
    (asserts! (> credit-id u0) ERR-CREDIT-NOT-FOUND)
    (asserts! (> project-id u0) ERR-INVALID-INPUT)
    (asserts! (> amount u0) ERR-INVALID-INPUT)
    (asserts! (is-valid-retirement-reason reason) ERR-INVALID-INPUT)
    (asserts! (> (len purpose) u0) ERR-INVALID-INPUT)

    ;; In a real implementation, verify credit ownership and burn credits

    (map-set retirements
      { retirement-id: retirement-id }
      {
        organization-id: organization-id,
        retiree: tx-sender,
        credit-id: credit-id,
        project-id: project-id,
        amount: amount,
        reason: reason,
        purpose: purpose,
        beneficiary: beneficiary,
        retirement-date: current-time,
        vintage-year: u2024, ;; Would be retrieved from credit data
        certificate-hash: (bytes-to-ascii-string certificate-hash),
        created-at: current-time
      }
    )

    ;; Generate retirement certificate
    (map-set retirement-certificates
      { retirement-id: retirement-id }
      {
        certificate-number: (concat "RET-" (uint-to-ascii retirement-id)),
        issuer: "Carbon Offset Registry",
        issue-date: current-time,
        verification-url: "https://registry.example.com/verify/",
        metadata-hash: (bytes-to-ascii-string certificate-hash)
      }
    )

    ;; Update statistics
    (if (> organization-id u0)
      (update-organization-totals organization-id amount reason)
      true
    )
    (update-project-retirement-stats project-id organization-id)

    ;; Update global counters
    (var-set next-retirement-id (+ retirement-id u1))
    (var-set total-retirements (+ (var-get total-retirements) u1))
    (var-set total-credits-retired (+ (var-get total-credits-retired) amount))

    (ok retirement-id)
  )
)

;; Set sustainability goals
(define-public (set-sustainability-goal
  (goal-name (string-ascii 100))
  (target-emissions uint)
  (target-date uint)
  (baseline-year uint)
  (baseline-emissions uint)
)
  (let
    (
      (organization-record (unwrap! (map-get? organization-addresses { owner: tx-sender }) ERR-ORGANIZATION-NOT-FOUND))
      (organization-id (get organization-id organization-record))
      (goal-id (var-get next-goal-id))
      (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
    )
    (asserts! (> (len goal-name) u0) ERR-INVALID-INPUT)
    (asserts! (> target-emissions u0) ERR-INVALID-INPUT)
    (asserts! (is-future-date target-date) ERR-INVALID-DATE)
    (asserts! (> baseline-emissions u0) ERR-INVALID-INPUT)
    (asserts! (< target-emissions baseline-emissions) ERR-INVALID-INPUT)

    (map-set sustainability-goals
      { goal-id: goal-id }
      {
        organization-id: organization-id,
        goal-name: goal-name,
        target-emissions: target-emissions,
        target-date: target-date,
        baseline-year: baseline-year,
        baseline-emissions: baseline-emissions,
        current-progress: u0,
        credits-retired: u0,
        status: GOAL-STATUS-ACTIVE,
        created-at: current-time,
        updated-at: current-time
      }
    )

    (var-set next-goal-id (+ goal-id u1))

    (ok goal-id)
  )
)

;; Update goal progress
(define-public (update-goal-progress (goal-id uint) (current-emissions uint) (credits-retired uint))
  (let
    (
      (goal (unwrap! (map-get? sustainability-goals { goal-id: goal-id }) ERR-GOAL-NOT-FOUND))
      (organization-record (unwrap! (map-get? organization-addresses { owner: tx-sender }) ERR-ORGANIZATION-NOT-FOUND))
      (organization-id (get organization-id organization-record))
      (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
      (progress-percentage (if (> (get baseline-emissions goal) u0)
        (/ (* (- (get baseline-emissions goal) current-emissions) u100) (get baseline-emissions goal))
        u0
      ))
    )
    (asserts! (is-eq (get organization-id goal) organization-id) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status goal) GOAL-STATUS-ACTIVE) ERR-INVALID-STATUS)

    (map-set sustainability-goals
      { goal-id: goal-id }
      (merge goal {
        current-progress: progress-percentage,
        credits-retired: credits-retired,
        status: (if (<= current-emissions (get target-emissions goal)) GOAL-STATUS-ACHIEVED GOAL-STATUS-ACTIVE),
        updated-at: current-time
      })
    )

    (ok true)
  )
)

;; Submit compliance report
(define-public (submit-compliance-report
  (reporting-year uint)
  (total-emissions uint)
  (total-offsets uint)
  (credits-retired uint)
  (report-hash (string-ascii 64))
)
  (let
    (
      (organization-record (unwrap! (map-get? organization-addresses { owner: tx-sender }) ERR-ORGANIZATION-NOT-FOUND))
      (organization-id (get organization-id organization-record))
      (net-emissions (if (>= total-emissions total-offsets) (- total-emissions total-offsets) u0))
      (compliance-status (>= total-offsets total-emissions))
      (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
    )
    (asserts! (> reporting-year u2020) ERR-INVALID-INPUT)
    (asserts! (> total-emissions u0) ERR-INVALID-INPUT)
    (asserts! (> (len report-hash) u0) ERR-INVALID-INPUT)

    (map-set compliance-reports
      { organization-id: organization-id, reporting-year: reporting-year }
      {
        total-emissions: total-emissions,
        total-offsets: total-offsets,
        net-emissions: net-emissions,
        credits-retired: credits-retired,
        compliance-status: compliance-status,
        report-hash: report-hash,
        submitted-at: current-time,
        verified: false
      }
    )

    (ok true)
  )
)

;; Verify compliance report (admin only)
(define-public (verify-compliance-report (organization-id uint) (reporting-year uint))
  (let
    (
      (report (unwrap! (map-get? compliance-reports { organization-id: organization-id, reporting-year: reporting-year }) ERR-INVALID-INPUT))
    )
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)

    (map-set compliance-reports
      { organization-id: organization-id, reporting-year: reporting-year }
      (merge report { verified: true })
    )

    (ok true)
  )
)

;; Read-only Functions

;; Get retirement details
(define-read-only (get-retirement (retirement-id uint))
  (map-get? retirements { retirement-id: retirement-id })
)

;; Get retirement certificate
(define-read-only (get-retirement-certificate (retirement-id uint))
  (map-get? retirement-certificates { retirement-id: retirement-id })
)

;; Get organization details
(define-read-only (get-organization (organization-id uint))
  (map-get? organizations { organization-id: organization-id })
)

;; Get organization by owner
(define-read-only (get-organization-by-owner (owner principal))
  (match (map-get? organization-addresses { owner: owner })
    address-record (map-get? organizations { organization-id: (get organization-id address-record) })
    none
  )
)

;; Get sustainability goal
(define-read-only (get-sustainability-goal (goal-id uint))
  (map-get? sustainability-goals { goal-id: goal-id })
)

;; Get compliance report
(define-read-only (get-compliance-report (organization-id uint) (reporting-year uint))
  (map-get? compliance-reports { organization-id: organization-id, reporting-year: reporting-year })
)

;; Get organization retirement totals
(define-read-only (get-organization-totals (organization-id uint))
  (map-get? organization-retirement-totals { organization-id: organization-id })
)

;; Get project retirement statistics
(define-read-only (get-project-retirement-stats (project-id uint))
  (map-get? project-retirement-stats { project-id: project-id })
)

;; Get total retirements
(define-read-only (get-total-retirements)
  (var-get total-retirements)
)

;; Get total credits retired
(define-read-only (get-total-credits-retired)
  (var-get total-credits-retired)
)

;; Get total organizations
(define-read-only (get-total-organizations)
  (var-get total-organizations)
)

;; Helper function to convert bytes to ASCII string (simplified)
(define-private (bytes-to-ascii-string (input (buff 32)))
  ;; Simplified implementation - in practice would need proper conversion
  "certificate-hash-placeholder"
)

;; Helper function to convert uint to ASCII (simplified)
(define-private (uint-to-ascii (input uint))
  ;; Simplified implementation - in practice would need proper conversion
  "123456"
)

;; Get retirement reason string
(define-read-only (get-retirement-reason-string (reason uint))
  (if (is-eq reason REASON-VOLUNTARY)
    "voluntary"
    (if (is-eq reason REASON-COMPLIANCE)
      "compliance"
      (if (is-eq reason REASON-OFFSETTING)
        "offsetting"
        (if (is-eq reason REASON-CSR)
          "csr"
          (if (is-eq reason REASON-NET-ZERO)
            "net-zero"
            "unknown"
          )
        )
      )
    )
  )
)

;; Get organization type string
(define-read-only (get-organization-type-string (org-type uint))
  (if (is-eq org-type ORG-TYPE-CORPORATION)
    "corporation"
    (if (is-eq org-type ORG-TYPE-GOVERNMENT)
      "government"
      (if (is-eq org-type ORG-TYPE-NGO)
        "ngo"
        (if (is-eq org-type ORG-TYPE-INDIVIDUAL)
          "individual"
          "unknown"
        )
      )
    )
  )
)

;; Get goal status string
(define-read-only (get-goal-status-string (status uint))
  (if (is-eq status GOAL-STATUS-ACTIVE)
    "active"
    (if (is-eq status GOAL-STATUS-ACHIEVED)
      "achieved"
      (if (is-eq status GOAL-STATUS-EXPIRED)
        "expired"
        (if (is-eq status GOAL-STATUS-CANCELLED)
          "cancelled"
          "unknown"
        )
      )
    )
  )
)
