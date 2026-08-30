# FINOVA Program Documentation Template

**Purpose:** Authoritative template for documents produced by the
`explain-rpg` skill. Follow section order, format, and guardrails
exactly.

**Output header:** every generated document starts with:

# Program: <NAME>

**Source:** `<relative-path>`
**Program type:** RPG III / RPGLE / SQLRPGLE / other
**Last analyzed:** <YYYY-MM-DD>

---

## Section 1 — Purpose

One sentence stating the business function this program serves.
Start with a verb. No filler. No "This program is used to...".

## Section 2 — Files used

Markdown table:

| File | Type | Access | Notes |
|------|------|--------|-------|
| ...  | ...  | ...    | ...   |

Type must be one of:
`PF` (Physical), `LF` (Logical), `DSPF` (Display), `PRTF` (Printer),
`Data area`, `Data queue`, `SQL table`, `SQL view`, `External`,
or `UNKNOWN`.

- Never infer PF versus LF solely from a file name or access pattern.
- If the source declares an externally described file without
  indicating its underlying object type, use `UNKNOWN`.

Access must be one of: `Input`, `Output`, `Update`, `Work`.

Notes may include:
- keyed or arrival-sequence access
- commitment-control evidence
- journaling evidence when explicitly available

Do not assume journaling from the presence of update operations.

## Section 3 — Parameters

Markdown table:

| Name | Direction | Type | Length | Meaning |
|------|-----------|------|--------|---------|

- Direction must be one of: `IN`, `OUT`, `IN-OUT`, `UNKNOWN`.
- Determine direction from declarations and actual usage.
- Do not infer IN, OUT, or IN-OUT solely from PLIST/PARM presence.
- If the program takes no parameters, write:
  `None (standalone program).`

## Section 4 — Business logic

Numbered list following actual execution flow. One step per meaningful
business action. Plain business language, not RPG jargon.

- When a step performs a financial calculation, describe the calculation
  in financial terms (for example, "computes accrued interest as
  principal × daily rate × days elapsed") and cite the source lines.
- Maximum 15 steps. For larger programs, group steps into phases and
  note in Section 10 which areas were summarized.

## Section 5 — External calls

Markdown table:

| Called object | Type | When | Purpose |
|---------------|------|------|---------|

Type must be one of: `Program (CALL)`, `Program (CALLP + EXTPGM)`,
`Bound procedure (CALLP + EXTPROC)`, `Bound procedure (direct)`,
`Service program procedure`, `API`, `CL command`, `UNKNOWN`.

Rules:
- `CALL` generally indicates an external program call.
- `CALLP` may invoke a bound procedure or a prototyped external
  program depending on its prototype (`EXTPGM` vs `EXTPROC`).
- Do not classify `CALLP` as a program call solely because `CALLP`
  is used. Resolve the target using the associated prototype when
  available.
- Include CL commands invoked via `QCMDEXC`, `SYSTEM()`, or similar.
- If the target cannot be resolved statically, use `UNKNOWN` and add
  "dynamic — verify at runtime" to the When or Purpose column.

## Section 6 — Database operations

### 6.1 Embedded SQL (for SQLRPGLE)

For each embedded SQL statement:

- Statement type (SELECT, INSERT, UPDATE, DELETE, DECLARE CURSOR,
  FETCH, EXECUTE, PREPARE, MERGE, or other).
- Target table or view.
- Whether host variables are properly parameterized or the statement
  uses string concatenation.
- Whether the operation is inside a transaction / commitment control.
- If transaction or commitment-control status cannot be established from
  the available evidence, report `UNKNOWN`. Do not infer commitment control
  solely from database update operations.

For dynamic SQL:
- Identify how the SQL statement is constructed.
- Distinguish parameterized values from concatenated values.
- Flag SQL injection risk only when untrusted or externally controlled
  input can influence the generated statement without appropriate
  validation or parameterization.
- Do not label all dynamic SQL or string concatenation as a
  vulnerability.

### 6.2 Native record-level access (for RPG/RPGLE)

For each native I/O operation (READ, CHAIN, SETLL, SETGT, READE,
READP, WRITE, UPDATE, DELETE):
- Target file.
- Key or search argument used.
- Whether the operation is inside a commitment-control boundary.

## Section 7 — Dependencies

Classify dependencies when evidence permits into three categories.

### 7.1 Compile-time
- Copy members and include files
- Externally described files
- SQL declarations or definitions required during preprocessing or
  compilation

### 7.2 Bind-time
- Modules
- Service programs
- Binding directories
- Exported or imported procedures when identifiable

### 7.3 Run-time
- Called programs
- Dynamically resolved procedures
- Data areas
- Data queues
- SQL objects
- Environment variables
- Library-list assumptions
- Configuration or dynamically referenced objects

If a dependency cannot be classified reliably, place it under Run-time
with note "classification: UNKNOWN".
A dependency may appear in more than one category when applicable.
Do not force each dependency into exactly one lifecycle phase.

## Section 8 — Financial-domain interpretation

Apply the FINOVA project rules for financial analysis. For each
financial calculation, allocation rule, aging computation, accrual,
or accounting effect detected, report:

**Confirmed behavior**
What the code demonstrably does.

**Financial interpretation**
What financial concept it may represent.

**Evidence**
Exact variables, calculations, database access, configuration, or
calls supporting the interpretation, cited with the evidence format
defined below.

**Unknowns**
What cannot be determined from the source alone (rate periodicity,
day-count basis, rounding point, and so on).

**Validation needed**
Specific questions to confirm with functional or business owners.

If the program does not implement financial logic, write exactly:
`No financial-domain logic detected in this program.`

Use that exact statement ONLY when the primary program contains no direct
financial calculation, allocation, accrual, balance/accounting state
behavior, financial reporting behavior, or meaningful financial-process
orchestration. If the program calculates a financial value, allocates
money, changes a financial balance or state, produces financial reporting,
or deliberately orchestrates a financial calculation, describe that
behavior instead of using the no-financial-domain statement.

For aggregate counts, count a program as "no financial-domain logic" ONLY
when the exact no-financial statement appears in its Section 8. Do not
manually reinterpret the classification during final summarization.

**Confirmed financial business rules are facts, not modernization defects.**
When source evidence establishes a financial rule (such as Actual/365,
simple interest, or a specific payment-allocation order), report it as
CONFIRMED behavior. Do not create a modernization finding merely because
an alternative convention (Actual/Actual, compound interest, a different
allocation order) exists or because configuration could theoretically
change the rule. A confirmed business rule becomes a modernization finding
only when there is evidence of a concrete technical problem in its
implementation, or an authoritative in-scope business or regulatory
requirement mandates a different behavior.

Risk language must distinguish demonstrated behavior from hypothetical
impact. Do not state that a financial discrepancy, data loss, regulatory
breach, incorrect balance, or production incident WILL occur unless source
evidence demonstrates it. Use language such as "confirmed behavior",
"potential risk", "could result in", "requires validation", or "impact
cannot be established from available evidence" when appropriate. Do not
invent financial-impact amounts, percentages, portfolio effects, timing
improvements, or regulatory consequences without evidence.

Never invent behavior. Prefer
"cannot be determined from the available code"
over plausible-sounding banking claims.

## Section 9 — Modernization opportunities

**Section 9 governing principles:**

1. Findings primarily concern the primary source.
2. Supporting-source-only issues are context notes unless direct impact on
   the primary program is demonstrated.
3. HIGH requires concrete demonstrated security, correctness, or
   financial-integrity risk.
4. UNKNOWN execution context does not become a modernization priority.
5. UNKNOWN business intent does not become a modernization priority.
6. Confirmed financial business rules do not become modernization findings
   merely because alternative conventions exist.
7. `DFTACTGRP(*YES)` alone does not justify a modernization priority.
8. IBM i requirement must use a specific version / `NOT APPLICABLE` /
   `VERIFY`; never `N/A` or `NOT REQUIRED`.
9. Every prioritized finding must state a concrete benefit.
10. Potential risk must not be presented as demonstrated impact.

Modernization findings must primarily concern the source program being
analyzed.

Supporting files may be read to understand:

- interfaces
- parameters
- file and field definitions
- external calls
- dependencies
- execution context
- financial behavior
- data relationships

However, do NOT create a modernization finding against the primary program
solely because a pattern or issue exists in a supporting source file.

If a supporting source reveals a potentially relevant issue that is not
demonstrably a property of the primary program, report it only as:

`Context note — requires separate analysis of <OBJECT>`

Do not assign a modernization priority to that contextual issue in the
current program document.

Each modernization opportunity uses this format:

`[<priority>] <finding> — <recommendation> — [IBM i requirement: <req>]`

Priority must be `HIGH`, `MEDIUM`, or `LOW`.

Every prioritized finding must state a concrete benefit (security,
correctness, maintainability, reliability, performance, testability, or
observability). Potential risk must not be presented as demonstrated
impact.

### HIGH

Use HIGH only when the analyzed evidence demonstrates a concrete:

- security risk
- correctness risk
- financial-integrity risk

Do NOT assign HIGH merely because:

- a legacy IBM i construct is present
- fixed-format RPG is used
- numeric indicators are used
- `DFTACTGRP(*YES)` appears in the primary program, a caller, or a
  supporting source
- native record-level access is used
- a technology is old or broadly criticized
- a confirmed financial business rule has an alternative convention
- the desired business behavior is UNKNOWN

A HIGH finding must be supported by evidence within the analyzed scope
showing why the behavior creates a material risk.

### MEDIUM

Use MEDIUM for demonstrated:

- maintainability issues
- reliability issues
- testability issues
- structural complexity
- observability limitations

Do not assign MEDIUM merely because execution context is unknown.

### LOW

Use LOW for:

- style improvements
- readability improvements
- convention alignment
- low-risk language modernization

Do not recommend modernization solely because a technology is old.

### Execution-context uncertainty

When a possible modernization issue depends on:

- transaction boundaries
- commitment control
- activation-group behavior
- caller configuration
- job configuration
- library-list behavior
- external execution context

and that context cannot be established reliably from the available
evidence, do NOT assign a definitive modernization priority based on the
assumption.

Report:

`VERIFY — execution context required`

and add an open question in Section 10.4.

For commitment control specifically:

- Do not conclude that commitment control is absent merely because
  `COMMIT`, `ROLBK`, `STRCMTCTL`, or equivalent operations are not visible
  in the primary program.
- Commitment control may be established by a caller, CL wrapper, job, or
  other execution context.
- When that context cannot be established, report it as UNKNOWN or VERIFY,
  not as a confirmed defect.

### DFTACTGRP activation-group characteristic

`DFTACTGRP(*YES)` is a technical characteristic, not automatically a
correctness defect or a transaction-integrity defect.

If the analyzed source demonstrates the activation-group setting but the
concrete runtime impact depends on callers, compiled ACTGRP settings,
commitment-control configuration, service programs, or job context, report:

`VERIFY — execution context required`

Do NOT assign a modernization priority solely from the presence of
`DFTACTGRP(*YES)`.

A prioritized activation-group finding is allowed only when evidence in
the analyzed scope demonstrates a concrete security, correctness,
reliability, maintainability, or financial-integrity impact.

### Confirmed business rules vs. modernization findings

A financial rule that is explicitly established by source evidence must NOT
become a modernization finding merely because alternative financial
conventions exist.

Examples: Actual/365 vs Actual/Actual, simple vs compound interest, a
specific payment-allocation order, fee treatment, payoff behavior, accrual
convention.

If the source explicitly demonstrates a convention and no authoritative
in-scope requirement mandates a different behavior, report the convention as
CONFIRMED behavior. Do NOT create HIGH, MEDIUM, or LOW findings because a
leap year exists, an alternative convention is possible, another product
might use a different rule, or configuration could theoretically change the
rule.

Do not originate new financial requirements from generic banking knowledge.

### UNKNOWN business intent

When code behavior is observable but the required business behavior is
UNKNOWN, do not automatically create a modernization finding.

Observed behavior + UNKNOWN business intent + Validation needed → place
the unresolved issue in Section 10.4.

Do NOT assign HIGH, MEDIUM, or LOW until available evidence establishes
why the observed behavior is incorrect, unsafe, or contrary to a required
business rule.

Section 9 may contain `VERIFY — business intent required` for such items,
but that VERIFY item must NOT be counted as HIGH, MEDIUM, or LOW.

### Business-rule uncertainty

Potential gaps involving business behavior must not automatically become
modernization findings when the required business rule is unknown.

Examples include:

- overpayment handling
- payment-allocation behavior
- interest calculation assumptions
- rounding behavior
- delinquency treatment
- fee treatment
- loan-closure behavior
- reversal behavior

If the code demonstrates what happens but the desired business behavior
cannot be established, report the observed behavior and add an open
question.

Do NOT recommend a new business behavior without evidence.

### Supporting-source boundary

Modernization findings must clearly distinguish between:

- `Primary-source finding` — demonstrated in the program being documented.
- `Context note` — discovered in a supporting source and requiring separate
  analysis.

A supporting-source issue may become a primary-program finding only when
the available evidence demonstrates that it directly affects the behavior,
correctness, security, or financial integrity of the primary program.

### IBM i requirement

IBM i requirement must use exactly one of:

1. A specific IBM i release / TR / PTF when reliably established.
2. `[IBM i requirement: NOT APPLICABLE]` when the recommendation does not
   depend on a version-specific IBM i capability.
3. `[IBM i requirement: VERIFY]` when compatibility with the target IBM i
   environment must be confirmed.

Do NOT use:
- `[IBM i requirement: N/A]`
- `[IBM i requirement: NOT REQUIRED]`
- "any reasonably current release" or similar vague phrases.

When the requirement cannot be determined reliably, write:

`[IBM i requirement: VERIFY]`

and add an open question in Section 10.4 requesting confirmation against
official IBM documentation.

Every modernization recommendation must explain a concrete benefit such as:

- security
- correctness
- maintainability
- reliability
- performance
- testability
- observability

If no concrete benefit can be demonstrated, do not create the finding.

## Section 10 — Risks and open questions

### 10.1 Side effects observed

Identify observable side effects such as:
- database updates (which files, which records)
- record creation or deletion
- balance changes
- data-area changes
- data-queue writes
- spool-file generation
- submitted jobs
- external program execution
- accounting or posting effects
- commitment boundaries opened, committed, or rolled back

Do not assume an operation is read-only merely because its main
purpose appears informational.

### 10.2 Error and recovery behavior

Document the error-handling mechanisms observed:
- indicator-based error handling (`*INxx`)
- `%ERROR`, `%STATUS`, and BIF-based error checks
- `MONITOR / ON-ERROR` blocks
- `INFDS` and `INFSR` usage
- `SQLCOD`, `SQLSTATE`, and SQLCA checks after embedded SQL
- explicit rollback logic

Note absent error handling where it materially affects reliability
(for example, unchecked INSERT into a financial history file).

### 10.3 Risks

Risks to production behavior, financial integrity, or modernization
safety. Cite evidence for each risk.

### 10.4 Open questions

Specific questions that should be confirmed with business,
functional, IBM i development, or IBM i platform owners.

One question per bullet.

Open questions must include unresolved items from:

- financial business rules (day-count basis, rate periodicity, allocation
  order, rounding point, accrual convention, and similar)
- execution-context uncertainty
- commitment-control uncertainty
- activation-group or caller-context uncertainty
- downstream processing or persistence responsibility
- business-rule uncertainty
- external dependencies that cannot be resolved statically
- IBM i version/TR/PTF verification
- IBM i compatibility for recommended capabilities

Do not convert an unresolved question into a modernization finding merely
to avoid reporting UNKNOWN or VERIFY.

**Last analyzed** must use the actual analysis date supplied by or
available to the current task. Do not reuse example dates, source
creation dates, previous documentation dates, or model training dates.

---

## Evidence-citation format

Use this format for all source citations inside the document:

`<relative-path>:<line-start>-<line-end>`

Example:
`src/rpgle/CUSTMNT.RPGLE:143-151`

If reliable line numbers are not available, cite the nearest
identifiable procedure, subroutine, calculation, or SQL statement
instead of inventing line numbers. Example:
`src/sqlrpgle/INTCALC.SQLRPGLE (procedure CALCINT)`

## Style rules

- Do not repeat source code verbatim. Cite it.
- Prefer tables, numbered lists, and bullets over long prose.
- Every non-obvious claim must carry a citation.
- Never emit real bank, product, or customer names. Use the placeholders
  defined in the FINOVA project rules (`<ClientName>`, `<AccountId>`,
  `ACCT-######`).
- Keep the whole document under 500 lines. If the program is very
  large, focus on business logic, side effects, and dependencies,
  and note in Section 10.4 which areas were summarized.
