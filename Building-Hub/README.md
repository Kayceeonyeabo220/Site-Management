# BuildGuard Compliance Platform

## Overview

BuildGuard is a decentralized construction oversight system built on the Stacks blockchain that ensures regulatory compliance through blockchain-verified inspections, transparent violation tracking, and incentive-aligned stake mechanisms. The platform enables licensed inspectors to conduct auditable reviews while project owners maintain real-time compliance visibility across all construction phases.

## Key Features

- **Decentralized Project Registry**: Immutable record of construction projects with comprehensive tracking
- **Certified Inspector Network**: Licensed professionals with staked commitments ensuring accountability
- **Blockchain-Verified Inspections**: Cryptographically secured inspection records with tamper-proof verification
- **Compliance Violation Management**: Automated tracking and resolution workflow for regulatory violations
- **Real-time Compliance Scoring**: Dynamic calculation of project compliance based on inspection history
- **Delegated Management**: Flexible authorization system for project oversight

## Contract Architecture

### Core Components

**Construction Projects**
- Unique project identification and registration
- Lifecycle status tracking (pending, active, completed, suspended, cancelled)
- Compliance status monitoring
- Inspection history and success metrics

**Certified Inspectors**
- Professional credential verification
- Required stake deposit for accountability
- Performance tracking and reputation scoring
- Specialization categorization

**Inspection Records**
- Detailed inspection documentation
- Cryptographic hash verification
- Category-based classification
- Outcome tracking (passed, failed, conditional)

**Compliance Violations**
- Severity-based classification (minor, moderate, major, critical)
- Automatic status updates based on severity
- Resolution tracking and documentation
- Inspector attribution

## Status Constants

### Project Lifecycle Status
- `status-pending-approval` (0): Awaiting initial approval
- `status-active` (1): Active construction phase
- `status-completed` (2): Project completion
- `status-suspended` (3): Temporary suspension due to violations
- `status-cancelled` (4): Project cancellation

### Compliance Status
- `compliance-under-review` (0): Initial review state
- `compliance-approved` (1): Fully compliant
- `compliance-rejected` (2): Non-compliant with major issues
- `compliance-needs-correction` (3): Minor corrections required

### Inspection Results
- `result-pending` (0): Inspection scheduled but not completed
- `result-passed` (1): Full compliance verified
- `result-failed` (2): Non-compliance identified
- `result-conditional` (3): Conditional approval with requirements

### Violation Severity
- `severity-minor` (1): Minor infractions requiring correction
- `severity-moderate` (2): Moderate issues requiring attention
- `severity-major` (3): Major violations triggering project suspension
- `severity-critical` (4): Critical safety or regulatory violations

### Violation Status
- `violation-open` (0): Active violation requiring resolution
- `violation-resolved` (1): Successfully remediated
- `violation-disputed` (2): Under dispute resolution

## Public Functions

### Project Management

**register-construction-project**
```clarity
(register-construction-project 
  (project-name (string-ascii 100)) 
  (project-description (string-ascii 500)) 
  (project-location (string-ascii 200)) 
  (completion-date uint))
```
Registers a new construction project with initial compliance status.

**update-project-lifecycle-status**
```clarity
(update-project-lifecycle-status 
  (project-identifier uint) 
  (new-status uint))
```
Updates project status. Requires project owner or authorized manager authorization.

**grant-management-authorization**
```clarity
(grant-management-authorization 
  (project-identifier uint) 
  (manager-principal principal))
```
Delegates project management authority to additional principals.

**revoke-management-authorization**
```clarity
(revoke-management-authorization 
  (project-identifier uint) 
  (manager-principal principal))
```
Removes previously granted management authorization.

### Inspector Operations

**register-certified-inspector**
```clarity
(register-certified-inspector 
  (inspector-name (string-ascii 50)) 
  (license-number (string-ascii 50)) 
  (specialization (string-ascii 100)))
```
Registers a certified inspector with required stake deposit. Requires transfer of stake amount to contract.

**record-inspection-results**
```clarity
(record-inspection-results 
  (project-identifier uint) 
  (inspection-category (string-ascii 50)) 
  (inspection-outcome uint) 
  (inspector-notes (string-ascii 500))
  (verification-hash (buff 32)))
```
Records completed inspection with cryptographic verification. Updates project metrics and inspector performance.

**document-compliance-violation**
```clarity
(document-compliance-violation 
  (project-identifier uint) 
  (violation-category (string-ascii 100)) 
  (severity-level uint) 
  (violation-description (string-ascii 500)))
```
Documents a compliance violation. Automatically updates project status based on severity level.

**mark-violation-resolved**
```clarity
(mark-violation-resolved 
  (violation-identifier uint))
```
Marks a violation as resolved. Requires project management authorization.

### Administrative Functions

**deactivate-inspector-certification**
```clarity
(deactivate-inspector-certification 
  (inspector-principal principal))
```
Deactivates inspector and returns staked tokens. Contract administrator only.

**adjust-stake-requirement**
```clarity
(adjust-stake-requirement 
  (new-stake-amount uint))
```
Updates the required stake amount for inspector registration. Contract administrator only.

## Read-Only Functions

**get-project-details**
Returns complete project information including status, compliance, and inspection metrics.

**get-inspector-profile**
Retrieves inspector credentials, performance history, and stake information.

**get-inspection-record**
Returns detailed inspection record with verification hash.

**get-violation-details**
Retrieves violation information including severity and resolution status.

**check-project-management-authority**
Verifies if a principal has management authorization for a project.

**verify-inspector-eligibility**
Validates inspector certification status and stake requirement.

**calculate-project-compliance-score**
Calculates compliance percentage based on inspection success rate.

**get-total-projects**
Returns system-wide count of registered projects.

**get-total-inspections**
Returns system-wide count of completed inspections.

**get-total-violations**
Returns system-wide count of reported violations.

## Error Codes

- `ERR-UNAUTHORIZED-ACCESS` (100): Caller lacks required authorization
- `ERR-PROJECT-NOT-FOUND` (101): Project identifier not found in registry
- `ERR-INSPECTOR-NOT-FOUND` (102): Inspector principal not registered
- `ERR-INVALID-STATUS` (103): Invalid status transition or value
- `ERR-ALREADY-EXISTS` (104): Record already exists in registry
- `ERR-INVALID-PARAMETERS` (105): Invalid function parameters provided
- `ERR-INSUFFICIENT-STAKE` (106): Inspector stake below requirement
- `ERR-PROJECT-NOT-ACTIVE` (107): Project not in active status
- `ERR-VIOLATION-NOT-FOUND` (108): Violation identifier not found

## Usage Example

### Registering a Construction Project
```clarity
(contract-call? .buildguard register-construction-project 
  "Downtown Office Complex" 
  "15-story commercial building with underground parking"
  "123 Main Street, Metropolitan City"
  u1000000)
```

### Registering as Inspector
```clarity
(contract-call? .buildguard register-certified-inspector
  "Jane Smith"
  "INS-2024-12345"
  "Structural Engineering")
```

### Recording an Inspection
```clarity
(contract-call? .buildguard record-inspection-results
  u1
  "Foundation Integrity"
  u1
  "Foundation meets all structural requirements per building code section 12.3"
  0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef)
```

### Documenting a Violation
```clarity
(contract-call? .buildguard document-compliance-violation
  u1
  "Electrical Safety"
  u3
  "Exposed wiring in common areas violates electrical code 15.2.4")
```