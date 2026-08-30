---
name: explain-rpg
description: Analyze and document legacy IBM i RPG, RPGLE, or SQLRPGLE source programs — producing structured Markdown that covers files, parameters, business logic, external calls, database operations, dependencies, financial interpretation, side effects, modernization opportunities, and risks — for onboarding developers to unfamiliar FINOVA loan-platform code.
---

# Skill: explain-rpg

Follow this workflow to produce evidence-based documentation of a single
IBM i program source file (RPG, RPGLE, or SQLRPGLE) for the FINOVA
project.

Always respect the FINOVA project rules loaded from `.bob/rules/`.
When financial logic is analyzed, apply the analysis framework defined
in Section 30 of the project rules.

<Steps>
<Step>
Identify the input program source file. Confirm its type (RPG, RPGLE,
SQLRPGLE, RPG III) from its content and its file extension. Do not
proceed if the input is not a program source file.
</Step>
<Step>
Determine the output path:
`docs/programs/<PROGRAM_NAME>.md`
where `<PROGRAM_NAME>` is the base filename in uppercase without
extension (for example CUSTMNT for CUSTMNT.RPGLE).
</Step>
<Step>
Read the program end-to-end before writing anything. Identify sections,
declarations, subroutines, procedures, and embedded SQL blocks. Do NOT
invent behavior. If evidence is missing for a decision, mark that
element as UNKNOWN.
</Step>
<Step>
Produce the output document strictly following the structure, tables,
and rules defined in the auxiliary template file located at
`program-doc-template.md`. The template is authoritative for section
order, format, and evidence-citation conventions.
</Step>
<Step>
Apply the FINOVA financial-analysis framework to any calculation,
allocation, accrual, aging, or accounting logic detected. For each
financial element, report Confirmed behavior, Financial interpretation,
Evidence, Unknowns, and Validation needed.
</Step>
<Step>
Verify the output before finishing:
- The file exists at the correct path.
- The document contains all ten required sections in the order defined
  by the template.
- No section is empty; sections without applicable content contain an
  explicit "Not applicable — <reason>" line.
- No real institution names, institution-specific product names or identifiers,
customer names, or account identifiers
- Every non-obvious claim carries a source citation in the format
  `<relative-path>:<line-start>-<line-end>` when line numbers are
  reliable, or a nearest-identifier reference otherwise.
</Step>
<Step>
Report the result: file path, total line count, and section count.
Do NOT modify the source program. Do NOT create files beyond the single
output document and its parent directory if it does not exist.
</Step>
</Steps>

## Guardrails

- Never claim behavior that the source code does not demonstrate.
- Never infer IBM i version, Technology Refresh, or PTF requirements
  unless they can be determined reliably; otherwise mark them as VERIFY.
- Never label CALLP as a program call without checking the associated
  prototype (`EXTPGM` vs `EXTPROC`).
- Never infer whether a file is a physical file or a logical file
  solely from its name; use UNKNOWN when the source does not tell you.
- Never assume journaling or commitment control from the presence of
  update operations alone.
- Never flag all string concatenation in SQL as a vulnerability;
  distinguish untrusted input from internally controlled identifiers.
- Never expose real customer, account, product, or bank names. Use
  the placeholders defined in the FINOVA project rules.
- Modernization findings must primarily concern the source program being
  analyzed. Issues found only in supporting sources must be reported as
  context notes requiring separate analysis unless evidence demonstrates
  that they directly affect the primary program.

- Never convert UNKNOWN execution context, commitment-control state,
  activation-group behavior, or business-rule intent into a confirmed
  modernization finding.

- Supporting evidence may clarify the primary program but must not silently
  expand the modernization-audit scope.

### Final reasoning guardrails

- **Confirmed financial rules are facts, not modernization defects.**
  When source evidence establishes a financial rule (Actual/365, simple
  interest, a payment-allocation order, fee treatment, payoff behavior,
  accrual convention), report it as CONFIRMED behavior. Do not create a
  finding merely because an alternative convention exists or configuration
  could theoretically change it.

- **Unknown desired business behavior stays UNKNOWN/VERIFY.**
  When code behavior is observable but the required business behavior is
  UNKNOWN, place the item in Section 10.4 rather than assigning
  HIGH/MEDIUM/LOW. A `VERIFY — business intent required` note in Section 9
  is not counted as a prioritized finding.

- **`DFTACTGRP(*YES)` alone is not sufficient for a prioritized finding.**
  It is a technical characteristic. Report `VERIFY — execution context
  required` when concrete runtime impact cannot be established from
  available evidence.

- **Supporting evidence must not silently expand audit scope.**
  An issue found only in a supporting source file must remain a context
  note unless it demonstrably affects the primary program's behavior,
  correctness, security, or financial integrity.

- **Potential impact must not be presented as demonstrated impact.**
  Use language such as "potential risk", "could result in", "requires
  validation", or "impact cannot be established from available evidence".
  Do not invent financial amounts, percentages, or regulatory consequences
  without evidence.

- **Use `NOT APPLICABLE` rather than `N/A` for IBM i-independent findings.**
  IBM i requirement must be one of: a specific release/TR/PTF, `NOT
  APPLICABLE`, or `VERIFY`. Never use `N/A` or `NOT REQUIRED`.

- **`Last analyzed` must use the actual task/run date.**
  Do not reuse example dates, source creation dates, previous
  documentation dates, or model training dates. For the upcoming FINOVA
  final regeneration the expected date is 2026-08-30.

## Auxiliary files

- `program-doc-template.md` — authoritative template for the ten-section
  output document, tables, evidence-citation format, and section-by-section
  guardrails.
