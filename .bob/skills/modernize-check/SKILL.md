---
name: modernize-check
description: Produce evidence-based modernization audits for legacy IBM i financial-platform source code — including prioritized findings, technical versus business-rule classification, modernization safety analysis, IBM i compatibility requirements, regulatory-validation controls, before/after examples when appropriate, and consolidated modernization reports — for the FINOVA workspace.
user-invocable: true
---

# Skill: modernize-check

Follow this workflow to produce evidence-based modernization audits for
IBM i source code in the FINOVA financial-platform workspace.

Supported source types include:

- RPG
- RPGLE
- SQLRPGLE
- CL
- CLLE
- DDS
- SQL definitions when supplied as part of the analyzed scope

Always respect the FINOVA project rules loaded from `.bob/rules/`.

When financial logic is analyzed, apply the financial-analysis framework
defined in the FINOVA project rules.

Never propose a change that could alter observable business behavior,
monetary results, accounting effects, transaction behavior, dates,
authorization behavior, or financial outcomes without explicitly
classifying it as a Business-rule change or Regulatory/compliance change
when applicable.

<Steps>
<Step>
Identify the modernization-audit scope.

Supported scopes:

- Single source program
- Small explicitly provided set of source programs
- A folder such as `src/rpgle/` or `src/sqlrpgle/`
- The whole `src/` tree for a consolidated audit

If the scope is unclear, ask the user before reading source files.

Do not guess.
</Step>
<Step>
Determine the analysis strategy from the input scope.

For a single program or a small explicitly provided set:

- Read each relevant source file end-to-end.
- Follow directly referenced source files only when necessary to
  substantiate a finding.
- Do not recursively analyze unrelated dependencies.

For a folder or the whole codebase:

- First inventory the available source objects.
- Analyze incrementally.
- Do not load the entire source tree into context at once.
- Partition large scopes by folder, subsystem, transaction, or functional
  area.
- Consolidate findings into a single report only after the selected scope
  has been analyzed.

Cost-defense rule:

If the inventory reveals more than 20 program-type source files in scope,
STOP before reading the program sources end-to-end and ask the user which
subset, module, transaction, or functional area should be prioritized.

Do not automatically analyze the complete large scope.
</Step>
<Step>
Determine the output path following FINOVA project conventions.

Single-program audit:

`docs/modernization/<PROGRAM_NAME>_MODERNIZATION.md`

Folder or codebase audit:

`docs/modernization/<SCOPE>_MODERNIZATION.md`

`<SCOPE>` conventions:

- Single program:
  use the program name in uppercase.

- Folder:
  use the folder name in uppercase.

- Whole codebase:
  use `FINOVA`.

- Explicit user-provided set:
  use a short descriptive label supplied by or agreed with the user.

Examples:

`docs/modernization/PAYAPPL_MODERNIZATION.md`

`docs/modernization/SQLRPGLE_MODERNIZATION.md`

`docs/modernization/FINOVA_MODERNIZATION.md`

If a modernization report already exists for the same target, DO NOT
overwrite it.

Ask the user whether to:

1. replace the existing report, or
2. create a new file with a numeric suffix.

Example:

`PAYAPPL_MODERNIZATION_2.md`

Do not choose automatically.

If `docs/modernization/` does not exist, it may be created only as part
of writing the requested modernization report.
</Step>
<Step>
Read the relevant source files according to the established scope.

Detect modernization opportunities using the categories, priority rules,
evidence requirements, safety rules, and finding format defined in:

`modernization-template.md`

The template is authoritative for:

- priority definitions
- finding categories
- change-type classification
- modernization-safety analysis
- IBM i requirement format
- regulatory-basis format
- business-impact classification
- before/after rules
- report layout
- validation rules

Do NOT invent modernization findings that the source does not demonstrate.

Every finding MUST contain evidence.

Preferred evidence format:

`<relative-path>:<line-start>-<line-end>`

If reliable line numbers are unavailable, cite the nearest identifiable:

- procedure
- subroutine
- declaration
- DDS definition
- SQL statement
- CL command
- prototype
- source block

Never invent line numbers.
</Step>
<Step>
Classify every finding as exactly one of these change types:

- Technical improvement

  A change intended to improve maintainability, reliability, security,
  performance, observability, testability, or structure without changing
  observable business behavior.

- Business-rule change

  Any proposed change that could alter observable business behavior,
  monetary results, accounting effects, financial calculations,
  transaction behavior, date behavior, allocation logic, or user-visible
  output.

- Regulatory or compliance change

  A change motivated by an applicable external regulation, standard,
  audit requirement, supervisory expectation, or compliance obligation.

Never mix change types implicitly.

If one proposed modernization contains more than one change type,
split it into separate findings.

Never describe a Business-rule change as merely a Technical improvement.
</Step>
<Step>
Apply modernization-safety analysis BEFORE recommending a change.

For every finding that could affect financial or operational behavior,
determine or explicitly mark as UNKNOWN:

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

Important transaction-control rule:

Do NOT claim that commitment control is absent merely because
`STRCMTCTL`, `COMMIT`, `ROLBK`, or equivalent operations do not appear
in the analyzed source file.

Commitment control may be established by:

- a caller
- a CL wrapper
- the execution environment
- another layer of the application

If transaction scope or atomicity cannot be established from the available
scope, mark it UNKNOWN and request validation.

Do not automatically classify absence of visible transaction-control
statements as a defect.

If any modernization-safety item cannot be established:

- mark it UNKNOWN
- add an open question
- do not claim the proposed modernization is proven safe

Never recommend a change that would silently alter:

- monetary results
- accounting effects
- rounding behavior
- transaction boundaries
- locking behavior
- date behavior
- reversal behavior
- audit history
</Step>
<Step>
Evaluate error handling based on demonstrated behavior.

Do NOT require a specific IBM i error-handling technique when equivalent
handling is already present.

For embedded SQL:

Do not require `SQLCOD` or `SQLSTATE` specifically if errors and warnings
are demonstrably handled through another reliable mechanism.

A finding may be created when:

- a financially or operationally significant SQL operation can fail, and
- no effective error-handling behavior can be established from the
  analyzed evidence.

Evaluate the outcome, not merely the syntax used to implement the handling.
</Step>
<Step>
Handle regulatory and compliance findings conservatively.

Do NOT originate a Regulatory or compliance finding solely from generic
banking knowledge.

A Regulatory or compliance finding requires at least one of:

- a regulation explicitly supplied in the analyzed material
- project documentation identifying the applicable requirement
- an authoritative requirement specifically validated for this audit scope

If the applicable regulatory framework is unknown:

- do not assert non-compliance
- use `[Regulatory basis: VERIFY]`
- add a validation question

Never state that an application is compliant or non-compliant based solely
on source-code inspection unless the requested assessment and available
evidence genuinely support that conclusion.
</Step>
<Step>
Evaluate performance findings conservatively.

Do not claim that code is slow merely because a pattern appears inefficient.

A performance finding must distinguish between:

- demonstrated performance issue
- potential performance concern requiring measurement

When runtime measurements, query plans, execution statistics, job data,
or other objective performance evidence are unavailable, state:

`Performance impact: POTENTIAL — requires measurement`

Do not fabricate performance improvements or timing estimates.
</Step>
<Step>
Produce the modernization report strictly following the section order,
finding structure, tables, and validation rules defined in:

`modernization-template.md`

The report MUST contain:

- Executive summary
- Finding counts by priority
- Finding counts by change type
- HIGH findings
- MEDIUM findings
- LOW findings
- Consolidated open questions
- Consolidated required validations
- External references not audited
- Analyzed source inventory

Do not add unrelated sections.
</Step>
<Step>
Verify the output before finishing.

Confirm all of the following:

- The output file exists at the correct path.

- Every finding has exactly one priority:
  HIGH, MEDIUM, or LOW.

- Every finding has exactly one change type:
  Technical improvement,
  Business-rule change,
  or Regulatory or compliance change.

- Every finding has evidence.

- Every finding has an IBM i requirement field.

- Every Regulatory or compliance finding has a Regulatory basis field.

- Every HIGH finding has a Business impact subsection.

- Every finding affecting monetary values, dates, transactions,
  database updates, accounting effects, concurrency, record locking,
  restart behavior, or downstream dependencies has a Modernization
  safety analysis subsection.

- Every Before/After example is either:
  a localized evidence-based transformation,
  or explicitly marked Not applicable.

- No proposed After snippet is presented as verified production-ready
  code unless it was actually validated.

- No real institution name, institution-specific product identifier,
  customer name, account identifier, credential, secret, production
  hostname, IP address, or connection string appears.

- The Executive summary accurately reflects the findings.

- No source file has been modified.
</Step>
<Step>
Report the result.

Include:

- output file path
- audit scope
- number of source files analyzed
- number of HIGH findings
- number of MEDIUM findings
- number of LOW findings
- number of Technical improvement findings
- number of Business-rule change findings
- number of Regulatory or compliance findings
- number of `[IBM i requirement: VERIFY]` findings
- number of `[Regulatory basis: VERIFY]` findings
- number of open questions
- number of UNKNOWN safety-analysis items

Do NOT modify any source file.

Do NOT create files beyond the requested modernization report and its
parent directory if required.

Do NOT automatically apply, compile, test, deploy, or execute any proposed
modernization.
</Step>
</Steps>

## Guardrails

- Never recommend modernization solely because a technology is old.

- Every finding must identify a concrete benefit:
  security, correctness, maintainability, reliability, performance,
  testability, observability, or financial integrity.

- Never recommend replacing exact decimal arithmetic with binary
  floating-point arithmetic for monetary calculations.

- Never recommend changing precision, scale, rounding, or numeric
  representation without evaluating monetary impact.

- Never recommend removing audit information, financial history,
  transaction history, or reversal traceability.

- Never recommend deleting historical financial transactions as an
  "undo". Financial correction normally requires analysis of reversal
  or corrective-movement behavior.

- Never recommend changing an update-in-place financial operation into a
  soft-delete, logical-delete, or history model without explicitly
  analyzing the business behavior and classifying any behavior change
  appropriately.

- Never recommend replacing native record-level access with embedded SQL,
  or embedded SQL with native record-level access, based on style alone.

- A data-access modernization must state a concrete expected benefit and
  cite evidence relevant to the change.

- Never claim commitment control is absent solely because transaction
  commands are not visible in one source file.

- Never claim a modernization is safe when any material safety-analysis
  item remains UNKNOWN.

- Never claim an IBM i release, Technology Refresh, compiler PTF, or Db2
  PTF requirement unless it can be determined reliably.

- When IBM i compatibility cannot be established, use:
  `[IBM i requirement: VERIFY]`

- Never use vague assumptions such as:
  "supported by any reasonably current IBM i release".

- Never label a finding HIGH solely because a pattern is legacy,
  unpopular, or criticized in the industry.

- HIGH priority requires evidence of significant:
  security risk,
  correctness risk,
  financial-integrity risk,
  authorization risk,
  auditability risk,
  or equivalent production impact.

- Never propose changing:
  payment allocation,
  interest calculations,
  delinquency logic,
  day-count conventions,
  rate periodicity,
  monetary rounding,
  accounting effects,
  settlement behavior,
  or financial dates
  without classifying the finding as a Business-rule change when the
  proposed behavior could differ.

- Never flag all dynamic SQL or all string concatenation as a security
  vulnerability.

- Distinguish externally controlled or untrusted input from internally
  controlled identifiers and values.

- Never require `SQLCOD` or `SQLSTATE` specifically when another effective
  SQL-error handling mechanism is demonstrated.

- Never claim regulatory non-compliance solely from source-code patterns.

- Never invent regulatory requirements.

- Never claim that a performance issue exists without evidence.
  When evidence is incomplete, describe it as potential and require
  measurement.

- Never expose real financial-institution names, institution-specific
  product names or identifiers, customer names, account identifiers,
  credentials, secrets, production hostnames, IP addresses, or connection
  strings.

- Generic financial concepts such as consumer loan, mortgage, deposit,
  payment, principal, interest, fee, account, settlement, reversal,
  reconciliation, and accrual are permitted.

## Auxiliary files

- `modernization-template.md` — authoritative template for priorities,
  findings, change types, IBM i requirements, regulatory basis,
  modernization safety, Before/After examples, performance findings,
  business impact, and consolidated report layout.
