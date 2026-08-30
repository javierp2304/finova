# FINOVA Modernization Template

**Purpose:** Authoritative template for modernization audits produced by the
`modernize-check` skill.

Follow the priority definitions, finding categories, change-type
classification, modernization-safety rules, IBM i requirement format,
regulatory-basis rules, Before/After conventions, business-impact rules,
and consolidated report layout exactly.

Examples in this template are illustrative only.

Never copy an example finding, business rule, object name, code snippet,
version requirement, regulation, or modernization recommendation into a
generated report unless the analyzed source provides evidence supporting it.

---

## Scope boundaries

A modernization audit covers only source files actually analyzed.

External programs, procedures, service programs, files, tables, views,
APIs, or systems referenced by the analyzed source but unavailable within
the supplied scope must be listed under:

`External references not audited`

Do NOT issue modernization findings against unavailable external objects.

Do not recursively expand external references unless the user explicitly
provides or requests additional source.

---

## Priority definitions

Every finding has exactly one priority.

### HIGH

A HIGH finding requires evidence of a significant issue involving one or
more of:

- security
- correctness
- financial integrity
- authorization
- auditability
- transaction integrity
- sensitive-data exposure
- production reliability with material impact

Examples may include:

- demonstrably exploitable SQL injection involving externally controlled
  input

- exposed credentials or sensitive financial data

- missing or ineffective authorization around a financially significant
  operation

- unhandled failure of a financially significant write

- multi-step monetary processing for which atomicity cannot be established
  within the analyzed scope and where partial completion could create a
  material integrity risk

- silent numeric truncation affecting monetary values

- unhandled numeric overflow affecting financial results

- demonstrably incorrect rounding affecting monetary outcomes

- missing reversal traceability for a financially significant transaction

A HIGH priority is NOT justified merely because:

- a language feature is old
- fixed-format RPG is present
- numeric indicators are present
- native I/O is used
- dynamic SQL is used
- a pattern is unpopular
- an industry article discourages a pattern

### MEDIUM

A MEDIUM finding represents a meaningful issue affecting:

- maintainability
- reliability
- testability
- observability
- structural complexity
- operational supportability
- potential performance

Examples may include:

- excessive responsibility concentration in one program
- difficult-to-test business logic
- weak but non-critical error handling
- unclear interfaces
- insufficient observability
- potential database inefficiency requiring measurement

### LOW

A LOW finding represents style, convention, readability, or low-risk
maintainability improvement.

Examples may include:

- fixed-format constructs where modern free-form syntax would improve
  readability
- numeric indicators that could be replaced with descriptive indicators
- inconsistent naming
- outdated comments
- low-risk source cleanup

---

## Change-type classification

Every finding has exactly one change type.

### Technical improvement

A change intended to improve technical quality while preserving observable
business behavior, monetary outcomes, accounting effects, transaction
semantics, and user-visible behavior.

### Business-rule change

Any change that could alter:

- business behavior
- monetary results
- interest calculation
- payment allocation
- delinquency treatment
- accounting effects
- settlement behavior
- date semantics
- rounding
- fees
- financial output
- user-visible functional behavior

### Regulatory or compliance change

A change motivated by a demonstrably applicable:

- regulation
- standard
- audit requirement
- supervisory requirement
- compliance obligation

Never combine change types implicitly.

If one recommendation contains more than one type of change, split it into
separate findings.

---

## Regulatory basis

Every finding must contain:

`**Regulatory basis:** <value>`

Allowed values:

- a specifically identified authoritative requirement
- `VERIFY`
- `NOT APPLICABLE`

Use `NOT APPLICABLE` for findings classified as:

- Technical improvement
- Business-rule change

unless an external regulatory requirement is explicitly relevant.

For Regulatory or compliance change findings:

A specific basis may be stated only when the applicable requirement is
reliably established.

Otherwise use:

`**Regulatory basis:** VERIFY`

and create an open question.

Do not state that the application is non-compliant solely from source-code
inspection unless the required compliance context is available and the
evidence supports that conclusion.

---

## Business-impact classification

Every HIGH finding must contain:

`**Business impact:**`

and explicitly evaluate whether any of the following are affected:

- monetary values
- accounting effects
- transaction boundaries
- concurrency or record locking
- audit or reversal traceability
- date behavior
- user-visible output
- authorization
- segregation of duties
- sensitive data

If none is affected, HIGH priority requires explicit justification.

---

## IBM i requirement format

Every finding must include:

`**IBM i requirement:** [IBM i requirement: <value>]`

Allowed values:

- a specific IBM i base release when reliably established
- a specific Technology Refresh when reliably established
- a specific compiler PTF when reliably established
- a specific Db2 for i PTF or Group PTF when reliably established
- `NOT APPLICABLE`
- `VERIFY`

Use:

`[IBM i requirement: NOT APPLICABLE]`

when the recommendation does not depend on a version-specific IBM i
capability.

Use:

`[IBM i requirement: VERIFY]`

when compatibility or availability must be confirmed.

Never invent:

- IBM i versions
- Technology Refresh requirements
- compiler PTFs
- Db2 PTFs
- support levels

Never use vague statements such as:

"any reasonably current IBM i release"

When `VERIFY` is used, add a corresponding item to:

`Consolidated required validations`

---

## Finding categories

Categories are guidance only.

A category must never create a finding by itself.

Every finding must originate from source evidence.

### Security and correctness

Potential evidence-based findings include:

- dynamic SQL influenced by externally controlled input without appropriate
  validation or parameterization

- exposed credentials or secrets

- ineffective authorization controls

- financially significant write operations whose failures are not
  demonstrably handled

- silent numeric truncation

- unhandled numeric overflow

- unsafe conversions

- unresolved transaction atomicity in financially significant multi-step
  processing

Do not claim commitment control is absent simply because transaction-control
statements do not appear in the analyzed program.

### Financial integrity

Potential evidence-based findings include:

- monetary calculation using binary floating-point

- demonstrably incorrect or risky rounding behavior

- loss of precision

- missing reversal traceability

- missing audit trail on a financially significant operation

- update behavior that overwrites financially significant history without
  demonstrated traceability

Do not propose changing financial behavior solely because a different
financial convention appears more common.

### Language modernization

Potential evidence-based findings include:

- fixed-format RPG where free-form syntax would provide a concrete
  maintainability benefit

- legacy operations such as `MOVE`, `MOVEL`, or `Z-ADD` where a clearer
  modern equivalent can preserve behavior

- numeric indicators whose meaning is difficult to understand

- global subroutines that could become procedures

- `PLIST` / `PARM` interfaces that could potentially be replaced with
  prototyped interfaces

A language-modernization finding must explain the concrete benefit.

### Structural modernization

Potential evidence-based findings include:

- programs with too many unrelated responsibilities

- tightly coupled business logic

- reusable logic embedded inside interactive or monolithic programs

- procedures or service-program extraction opportunities

- excessive global state

Do not invent a target architecture merely because the current program is
large.

### Database access modernization

Potential evidence-based findings include:

- native record-level access where SQL could offer a demonstrated technical
  benefit

- SQL where native access could offer a demonstrated technical benefit

- repeated database operations

- duplicated query logic

- inefficient data retrieval patterns

Never recommend SQL instead of native access, or native access instead of
SQL, based on style alone.

### Error handling and recovery

Evaluate whether failures are handled effectively.

Possible findings include:

- financially significant operation whose failure is ignored

- missing recovery behavior

- ignored return status

- SQL operation whose errors or warnings are not demonstrably handled

- rollback or recovery behavior that cannot be established

Do not require a particular mechanism such as:

- `SQLCOD`
- `SQLSTATE`
- `MONITOR`
- indicators

when equivalent reliable handling already exists.

Evaluate behavior, not preferred syntax.

### Observability

Potential evidence-based findings include:

- missing diagnostic information at significant boundaries

- inability to correlate related operations

- insufficient logging for critical failures

- lack of traceability for downstream requests

Do not recommend logging sensitive financial data.

### Testability

Potential evidence-based findings include:

- business logic inseparable from presentation or job-control behavior

- globally coupled logic

- no callable boundary around reusable calculations

- inability to isolate pure calculation logic

Do not claim code is untestable merely because automated tests are not
present.

### Performance and scalability

Potential evidence-based findings include:

- repeated database access inside high-volume loops

- avoidable repeated calls in record-processing loops

- repeated opening or initialization of expensive resources

- unnecessary full-file or full-table scans when supported by evidence

- inefficient cursor behavior

- duplicated expensive operations

- demonstrably inefficient SQL access

Do NOT claim a performance issue solely because a source pattern looks
inefficient.

When objective measurements are unavailable, state:

`Performance impact: POTENTIAL — requires measurement`

Potential performance findings should normally be MEDIUM unless evidence
demonstrates materially greater impact.

---

## Finding format

Every finding must follow this structure.

### Finding <NUMBER> — <SHORT TITLE>

**Priority:** HIGH | MEDIUM | LOW

**Change type:** Technical improvement | Business-rule change | Regulatory or compliance change

**IBM i requirement:** [IBM i requirement: <value>]

**Regulatory basis:** <specific authoritative requirement> | VERIFY | NOT APPLICABLE

**Evidence:** `<relative-path>:<line-start>-<line-end>`

Use multiple evidence citations when necessary.

If line numbers are unreliable, cite the nearest source identifier instead.

### Current behavior

Describe only what the analyzed source demonstrably does.

Do not describe hypothetical behavior as fact.

Mark unavailable information as:

`UNKNOWN`

### Concrete benefit

Explain exactly what the proposed change is expected to improve.

Valid benefit areas include:

- security
- correctness
- maintainability
- reliability
- performance
- testability
- observability
- financial integrity

Generic statements such as:

"modern code is better"

are invalid.

### Recommendation

Describe the proposed change specifically enough that a developer can
understand the intended modernization.

Do not present the recommendation as already validated.

### Before / After

Before/After snippets are REQUIRED only when the finding represents a
localized source-code transformation that can be illustrated safely.

For architectural, structural, operational, validation-oriented, or other
non-local findings, write:

`Before/After: Not applicable — <reason>`

Never invent implementation code merely to satisfy the Before/After format.

When applicable:

**Before**

```text
<minimal excerpt of current source>
```

**After**

```text
<minimal proposed modernization example>
```

The Before snippet must be drawn from the analyzed source.

The After snippet is a PROPOSED EXAMPLE.

It must not be described as:

- production-ready
- compile-tested
- bind-tested
- behaviorally verified
- deployment-ready

unless that validation actually occurred.

The After snippet must preserve observable business behavior unless the
finding is explicitly classified as a Business-rule change.

When required declarations, prototypes, copy members, object definitions,
build details, or environment configuration are unavailable, explicitly
state:

`Illustrative modernization example — requires implementation validation.`

### Modernization safety analysis

Required when the finding could affect any of:

- monetary values
- dates
- transaction boundaries
- database updates
- concurrency
- record locking
- accounting effects
- restart behavior
- recovery behavior
- downstream dependencies

Evaluate:

- current behavior
- inputs and outputs
- monetary precision
- date behavior
- transaction boundaries
- database updates
- concurrency and record-locking behavior
- accounting effects
- restart or recovery behavior
- downstream dependencies

Use:

`CONFIRMED`

when supported by evidence.

Use:

`UNKNOWN`

when not determinable.

If ANY material item is UNKNOWN:

- add a corresponding open question
- do NOT describe the modernization as proven safe

### Performance impact

Include this subsection only for performance-related findings.

Allowed values:

- `DEMONSTRATED`
- `POTENTIAL — requires measurement`

Do not estimate timing improvements without measurement evidence.

### Business impact

Required for HIGH findings.

State which areas are potentially affected:

- monetary values
- accounting effects
- transaction boundaries
- concurrency or locking
- audit or reversal traceability
- date behavior
- user-visible output
- authorization
- segregation of duties
- sensitive data

### Open questions

List questions that must be confirmed before implementation.

Possible owners include:

- business owner
- functional analyst
- IBM i developer
- IBM i platform owner
- database specialist
- security owner
- compliance owner

Do not invent answers to open questions.

---

## Consolidated report layout

Every modernization report follows this exact order.

# FINOVA Modernization Report: <SCOPE>

**Scope:** <programs or folder analyzed>

**Analyst:** IBM Bob — `modernize-check` skill

**Last generated:** <YYYY-MM-DD>

**Source files analyzed:** <count>

## 1. Executive summary

Two to five concise paragraphs covering:

- what was analyzed
- what was not analyzed
- overall evidence-based condition
- most consequential findings
- material uncertainties

Do not exaggerate risk.

Do not minimize risk.

Do not use unsupported statements such as:

- "the application is obsolete"
- "the application must be rewritten"
- "the application is insecure"
- "the application is non-compliant"

unless the evidence genuinely supports the statement.

## 2. Finding counts

### By priority

| Priority | Count |
|----------|-------|
| HIGH | ... |
| MEDIUM | ... |
| LOW | ... |

### By change type

| Change type | Count |
|-------------|-------|
| Technical improvement | ... |
| Business-rule change | ... |
| Regulatory or compliance | ... |

## 3. HIGH findings

Include all HIGH findings using the required Finding format.

If none exist, write:

`No HIGH findings supported by the analyzed evidence.`

## 4. MEDIUM findings

Include all MEDIUM findings.

If none exist, write:

`No MEDIUM findings supported by the analyzed evidence.`

## 5. LOW findings

Include all LOW findings.

If none exist, write:

`No LOW findings supported by the analyzed evidence.`

## 6. Consolidated open questions

Aggregate every open question once.

Group questions when possible by owner:

- Business / functional
- IBM i development
- IBM i platform
- Database
- Security
- Compliance

## 7. Consolidated required validations

Include every unresolved validation requirement.

Examples:

- `[IBM i requirement: VERIFY]`
- `[Regulatory basis: VERIFY]`
- UNKNOWN safety-analysis items
- transaction-scope validation
- record-locking validation
- performance measurement requirements
- external-object validation

## 8. External references not audited

List every referenced external:

- program
- procedure
- service program
- file
- table
- view
- API
- external system

whose source or definition was unavailable in the analyzed scope.

Do not make findings against those objects.

## 9. Analyzed source inventory

List every source file actually analyzed.

For each file include:

- relative path
- source type
- one-line role description when determinable

Do not invent a role when it cannot be determined.

---

## Sensitive-data rules

Never include:

- real financial-institution names
- institution-specific product names
- institution-specific product identifiers
- customer names
- full account identifiers
- payment-card credentials
- passwords
- secrets
- production hostnames
- IP addresses
- connection strings
- authentication tokens

Use project-approved placeholders when examples are necessary.

Generic domain concepts are permitted, including:

- consumer loan
- mortgage
- deposit
- account
- payment
- principal
- interest
- fee
- accrual
- settlement
- reversal
- reconciliation

---

## Size and readability rules

- Keep individual findings focused.

- A finding should normally be understandable on one screen.

- Split compound findings.

- Use the smallest source excerpt necessary in Before snippets.

- Use the smallest proposed code excerpt necessary in After snippets.

- Do not reproduce large blocks of source code.

- Prefer tables and bullet lists over long prose.

- Keep the Executive summary concise.

- For very large audits, prioritize evidence quality over the number of
  findings.

- Do not produce duplicate findings for the same underlying issue unless
  separate source locations have materially different risks or solutions.

---

## Post-processing checklist

After writing the modernization report, verify:

1. Every finding has exactly one priority.

2. Every finding has exactly one change type.

3. Every finding contains an IBM i requirement field.

4. Every finding contains a Regulatory basis field.

5. Every finding contains source evidence.

6. Every finding contains a specific Concrete benefit.

7. Every localized transformation contains Before and After snippets.

8. Every non-local transformation explicitly states why Before/After is
   not applicable.

9. No After snippet is presented as production-ready unless validation
   actually occurred.

10. Every finding affecting monetary values, dates, transactions,
    database updates, concurrency, record locking, accounting effects,
    recovery, or downstream dependencies contains Modernization safety
    analysis.

11. Every material UNKNOWN in a safety analysis appears in Consolidated
    open questions or Consolidated required validations.

12. Every HIGH finding contains Business impact.

13. No HIGH finding is based solely on a legacy or unpopular pattern.

14. No Business-rule change is implicitly labeled as a Technical
    improvement.

15. No Regulatory or compliance finding lacks a Regulatory basis.

16. No report asserts regulatory non-compliance without sufficient
    evidence.

17. No finding invents IBM i release, TR, PTF, or Db2 PTF requirements.

18. No finding claims commitment control is absent solely because
    transaction-control statements are not visible in one program.

19. No finding requires `SQLCOD` or `SQLSTATE` specifically when
    equivalent effective SQL error handling is demonstrated.

20. Every performance finding states either:
    `DEMONSTRATED`
    or
    `POTENTIAL — requires measurement`.

21. No performance improvement percentage or execution-time estimate is
    invented.

22. No finding refers to unavailable external source as though it was
    analyzed.

23. No prohibited sensitive information appears.

24. The Executive summary agrees with the finding counts.

25. Consolidated open questions include all questions raised by findings.

26. Consolidated required validations include every VERIFY and material
    UNKNOWN item.

27. External references not audited contains all unresolved external
    objects discovered during the analyzed scope.

28. Analyzed source inventory contains only files actually analyzed.

29. No placeholder such as `TODO`, `XXX`, or `FIXME` remains.

30. No source file was modified.
