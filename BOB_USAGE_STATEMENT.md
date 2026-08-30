# FINOVA — How IBM Bob Was Used

## How IBM Bob Was Used

IBM Bob was the core tool at every step of building FINOVA. Every artifact in this repository — the custom mode, the project rules, the three skills, the seven program documents, the three architecture diagrams, the modernization report, and this statement — was produced through Bob, using its Agent mode, `IBM i Legacy Analyst` mode, parallel subagents, workspace rules, and reusable skills.

---

## Specific Uses

### Custom Mode

The `IBM i Legacy Analyst` mode is defined at `.bob/modes/ibmi-legacy-analyst.yaml` (also registered in `.bob/custom_modes.yaml`). It gives Bob the role of a senior IBM i developer and software architect with expertise in RPG III, RPG IV, ILE RPG, fully-free RPG, SQLRPGLE, CL, CLLE, DDS, and Db2 for i. The mode's `customInstructions` specify how to structure program analysis documents, how to produce dependency chains, which Mermaid diagram types to prefer for which relationships, and how to separate modernization recommendations by risk tier. Every task opened in this workspace automatically inherits that role and those instructions.

### Project Rules

The project rules file at `.bob/rules/project-rules.md` contains 30 numbered rules that load automatically into every task's context. The first section covers FINOVA project conventions: IBM i object naming (uppercase, 10-character maximum), physical-file and logical-file suffixes, monetary packed-decimal precision (15,2), interest-rate precision (7,4), and output paths for documentation and diagrams.

The remaining 30 rules cover financial-domain guardrails: the fundamental rule against inventing financial behavior (Rule 1); monetary precision and rounding (Rule 3); balance distinctions (Rule 4); loan lifecycle coverage (Rule 5); interest-rate periodicity and encoding (Rule 6); day-count conventions (Rule 7); amortization identification (Rule 8); payment waterfall documentation (Rule 9); delinquency thresholds (Rule 10); IFRS 9 awareness (Rule 12); accounting and general-ledger traceability (Rule 13); reversal integrity (Rule 14); date-field disambiguation (Rule 15); ISO 20022 message-family awareness (Rule 19); PCI DSS data sensitivity (Rule 21); audit-trail preservation (Rule 26); segregation-of-duties recognition (Rule 27); and modernization safety (Rule 29). These rules prevent Bob from filling gaps in the source evidence with plausible but unconfirmed banking assumptions.

### Skills

**`explain-rpg`** is located at `.bob/skills/explain-rpg/`, and consists of `SKILL.md` (the structured workflow) and `program-doc-template.md` (the output template). The skill directs Bob to read each program end-to-end, identify sections, declarations, subroutines, procedures, and embedded SQL blocks, apply the Rule 30 financial-analysis framework to any financial logic encountered, and write a structured Markdown document to `docs/programs/<PROGRAM_NAME>.md`. The seven program documents indexed at `docs/programs/INDEX.md` — covering BATCHINT, CUSTMNT, INTCALC, LOANMST, MAINMENU, PAYAPPL, and STMTGEN — were each produced by invoking this skill.

**`diagram-flow`** is located at `.bob/skills/diagram-flow/`, and consists of `SKILL.md` and `diagram-template.md`. The skill supports four diagram types: call graph, data model, end-to-end sequence, and business processing flow. It constrains Bob to draw only edges and relationships that the source evidence demonstrates. The three diagrams in `docs/diagrams/` — `FINOVA_CALL_GRAPH.md`, `FINOVA_DATA_MODEL.md`, and `PAYMENT_FLOW.md` — were produced by invoking this skill with different scope and type arguments.

**`modernize-check`** is located at `.bob/skills/modernize-check/`, and consists of `SKILL.md` and `modernization-template.md`. The skill structures findings into HIGH, MEDIUM, and LOW tiers, requires source citations for every finding, mandates IBM i version requirements where relevant, and explicitly classifies each finding as a technical change or a business-rule change. The consolidated audit at `docs/modernization/FINOVA_MODERNIZATION.md` — covering all 7 programs, with 2 HIGH, 5 MEDIUM, and 4 LOW findings — was produced by invoking this skill.

### Parallel Subagents

Per-program documentation and the three architecture diagrams were produced using Bob's parallel subagent capability. Each program and each diagram was assigned to a separate subagent running in an isolated context. This prevented context pollution between programs, kept each analysis focused on its own source evidence, and made the documentation pipeline significantly faster than sequential analysis would have been.

### Agent Mode

Agent mode was used for file-creation tasks: writing skill files, writing rules, writing templates, generating the README, and creating this statement. The `IBM i Legacy Analyst` mode was used for all domain-specific source-analysis tasks: reading RPG and CL programs, interpreting DDS definitions, tracing call graphs, and producing financial-behavior descriptions.

### `@` File Mentions and Slash Commands

`@` file mentions were used throughout to give Bob targeted context without loading the entire workspace at once. For example, `@src/sqlrpgle/PAYAPPL.SQLRPGLE` was passed to the `explain-rpg` and `modernize-check` skills so Bob read precisely the relevant source. Slash commands — `/explain-rpg`, `/diagram-flow`, `/modernize-check` — were used to invoke each skill's structured workflow without requiring the user to repeat instructions manually.

### Bob Task Summaries

Each significant task's summary was captured as a screenshot and stored in `bob_sessions/` as evidence of Bob usage during the development of this proof of concept.

---

## Optional watsonx Integration

IBM watsonx.ai and watsonx Orchestrate were not used in this submission. FINOVA runs entirely on IBM Bob 2.0.
