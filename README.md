# FINOVA — Financial Innovation

> IBM Bob configured as a specialist for IBM i legacy financial-platform modernization.

FINOVA is a proof of concept that turns IBM Bob into a specialized analyst for legacy IBM i financial applications. It combines a custom IBM i analyst mode, project-level guardrails, and reusable skills to analyze RPG, RPGLE, SQLRPGLE, CL/CLLE, DDS, and Db2 for i workloads. From source code, FINOVA can produce structured program documentation, architecture and process diagrams, and evidence-based modernization assessments. Every analysis is designed to distinguish confirmed behavior from assumptions, unknowns, and items that still require validation.

---

## What is FINOVA

Many financial applications running on IBM i are mission-critical systems that have evolved over decades. Their business logic may be distributed across RPG programs, CL orchestration, DDS-defined files, embedded SQL, batch processing, and operational conventions that are difficult for a new developer to understand quickly.

FINOVA addresses that challenge through a workspace-level IBM Bob configuration that acts as an **IBM i financial-platform analyst**. Instead of treating legacy source only as code to rewrite, FINOVA first reconstructs what the application does, identifies dependencies and financial behavior, documents uncertainty, and then evaluates modernization opportunities.

FINOVA is built around three reusable Bob skills:

| Skill | Purpose |
|---|---|
| `explain-rpg` | Generates structured, evidence-based documentation for individual programs |
| `diagram-flow` | Generates Mermaid call-flow, data-model, sequence, and business-process diagrams |
| `modernize-check` | Produces prioritized modernization assessments with explicit evidence and validation requirements |

---

## Why it matters

- **Faster knowledge transfer** — developers can begin with structured documentation of programs, dependencies, financial rules, side effects, and unresolved questions instead of relying exclusively on tribal knowledge.
- **Evidence-based modernization** — findings are tied back to source evidence and separated into confirmed behavior, potential risk, `UNKNOWN`, and `VERIFY` rather than relying on generic modernization advice.
- **Financial behavior is treated as a first-class concern** — payment allocation, interest accrual, monetary precision, transaction boundaries, reversals, auditability, and other financial behaviors are explicitly guarded.
- **Legacy source can be explored without changing it** — the analysis pipeline is read-oriented and generates Markdown artifacts under `docs/` without automatically modifying the application source.
- **Unknowns remain visible** — FINOVA is deliberately designed not to invent business intent when the source alone cannot establish it.

---

## How it works

1. Point Bob at an IBM i program or a controlled group of source files.
2. The workspace loads the `IBM i Legacy Analyst` custom mode together with the FINOVA project rules.
3. Invoke a specialized skill such as `/explain-rpg`, `/diagram-flow`, or `/modernize-check`, or describe the task in natural language.
4. Bob analyzes the primary source and, when necessary, reads related programs, CL wrappers, DDS definitions, and other supporting files as evidence. Independent analysis may use isolated or parallel execution when supported by the runtime.
5. FINOVA writes structured Markdown artifacts under `docs/`, including documentation, Mermaid diagrams, and modernization reports.

**Every non-obvious conclusion is expected to be supported by source evidence. Unknown behavior stays unknown rather than being invented.**

---

## Project structure

```text
FINOVA/
├── .bob/
│   ├── custom_modes.yaml             # Custom mode: IBM i Legacy Analyst
│   │
│   ├── rules/
│   │   └── project-rules.md          # IBM i + financial-domain guardrails
│   │
│   └── skills/
│       ├── explain-rpg/
│       │   ├── SKILL.md
│       │   └── program-doc-template.md
│       │
│       ├── diagram-flow/
│       │   ├── SKILL.md
│       │   └── diagram-template.md
│       │
│       └── modernize-check/
│           ├── SKILL.md
│           └── modernization-template.md
│
├── src/
│   ├── rpgle/                        # RPGLE application programs
│   ├── sqlrpgle/                     # SQLRPGLE financial programs
│   ├── cl/                           # CLLE orchestration programs
│   └── dds/                          # Synthetic PF/LF definitions
│
├── docs/
│   ├── programs/                     # Per-program documentation
│   ├── diagrams/                     # Architecture and process diagrams
│   └── modernization/                # Modernization assessments
│
└── bob_sessions/                     # Bob task summaries / execution evidence
```

The source code under `src/` is a completely synthetic loan-platform workload created specifically to demonstrate the FINOVA analysis pipeline.

---

## Bob configuration

FINOVA combines three layers of IBM Bob configuration.

### Custom mode — `IBM i Legacy Analyst`

The custom mode defines Bob's role as a senior IBM i application analyst familiar with:

- RPG and RPGLE
- SQLRPGLE
- CL and CLLE
- DDS
- Db2 for i
- IBM i application dependencies
- Financial-platform concepts

The mode directs Bob to prioritize source evidence, preserve financial behavior, and explicitly identify uncertainty instead of filling gaps with assumptions.

### Project rules

FINOVA's project-level guardrails are stored in:

```text
.bob/rules/project-rules.md
```

They cover both IBM i engineering and financial-domain concerns, including:

- monetary precision
- interest and accrual logic
- rate interpretation
- payment allocation
- transaction and commitment-control boundaries
- reversals and recovery
- auditability
- accounting effects
- credit-risk considerations
- data quality
- segregation of duties
- modernization safety

The core principle is:

> Facts before inference. Unknowns remain explicit. Modernization must not unintentionally change financial behavior.

### Skills

Each FINOVA skill contains a dedicated `SKILL.md` workflow together with an auxiliary template.

The three skills are reusable and intentionally separated by responsibility:

- `explain-rpg` answers: **What does this program do?**
- `diagram-flow` answers: **How do the programs, data, and business processes connect?**
- `modernize-check` answers: **What should be investigated or modernized, and why?**

This separation helps prevent documentation, architecture analysis, and modernization recommendations from being mixed into a single uncontrolled prompt.

---

## Sample outputs

### Program documentation

[`docs/programs/INDEX.md`](docs/programs/INDEX.md)

The program documentation set contains structured analysis of the FINOVA program sources, including purpose, files, parameters, business logic, external calls, database operations, dependencies, financial interpretation, modernization candidates, risks, and open questions.

### Architecture and process diagrams

- [`docs/diagrams/FINOVA_CALL_GRAPH.md`](docs/diagrams/FINOVA_CALL_GRAPH.md)
- [`docs/diagrams/FINOVA_DATA_MODEL.md`](docs/diagrams/FINOVA_DATA_MODEL.md)
- [`docs/diagrams/PAYMENT_FLOW.md`](docs/diagrams/PAYMENT_FLOW.md)

The diagrams are generated as Mermaid so they can be reviewed directly as text and rendered by compatible Markdown viewers.

### Modernization assessment

[`docs/modernization/FINOVA_MODERNIZATION.md`](docs/modernization/FINOVA_MODERNIZATION.md)

The modernization report separates prioritized findings from unresolved execution context, business-rule questions, and items that require validation.

### Bob execution evidence

[`bob_sessions/`](bob_sessions/)

This directory contains selected Bob task summaries demonstrating how the configuration and skills were applied during development of the proof of concept.

---

## Try it yourself

1. Open this repository in an IBM Bob environment that supports workspace custom modes, rules, and skills.
2. Confirm that the workspace custom mode `IBM i Legacy Analyst` is available.
3. Confirm that the following FINOVA skills are loaded:
   - `explain-rpg`
   - `diagram-flow`
   - `modernize-check`
4. Open a new Bob task.
5. Try one of the following requests:

```text
/explain-rpg @src/sqlrpgle/PAYAPPL.SQLRPGLE
```

```text
/diagram-flow
```

Then choose the desired scope and diagram type.

```text
/modernize-check @src/rpgle/LOANMST.RPGLE
```

You can also describe the same tasks in natural language and allow Bob to select the appropriate workflow.

---

## Judged criteria alignment

| Criterion | How FINOVA addresses it |
|---|---|
| **Completeness and feasibility** | FINOVA demonstrates an end-to-end prototype composed of a custom Bob mode, project rules, three reusable skills, a synthetic IBM i financial codebase, generated documentation, diagrams, and modernization artifacts. |
| **Creativity and innovation** | FINOVA combines legacy IBM i source analysis with financial-domain reasoning guardrails. It treats RPG, SQLRPGLE, CL, DDS, financial calculations, transaction context, and modernization safety as parts of the same analysis problem. |
| **Design and usability** | Developers interact with FINOVA through reusable Bob skills or natural-language requests. Outputs are structured Markdown, use consistent templates, contain source evidence, and use Mermaid for diagrams. |
| **Effectiveness and efficiency** | FINOVA reduces repetitive manual discovery work by automatically reconstructing program behavior, dependencies, financial rules, risks, and unresolved questions while keeping source code unchanged during analysis. |

A key design goal is not simply to produce more AI-generated text, but to produce **reviewable engineering artifacts whose claims can be traced back to the source**.

---

## License and disclaimers

The FINOVA source code under `src/` is entirely synthetic and fictional. It contains no real bank or financial-institution names, customer information, production source code, credentials, API keys, connection strings, or other confidential data.

Artifacts under `docs/` are generated through IBM Bob as part of the FINOVA proof-of-concept workflow for the IBM TechXchange 2026 Pre-conference Dev Day Hackathon.

FINOVA modernization findings are engineering observations based on the available source and supporting evidence. They are **not compliance certifications, legal opinions, accounting opinions, or regulatory approvals**. Any business, regulatory, security, or IBM i platform requirement marked `UNKNOWN` or `VERIFY` must be validated with the appropriate authoritative source before implementation.

The repository is intended to demonstrate a safe approach to understanding and planning modernization of legacy IBM i financial applications while preserving existing business behavior.

**Prepared by Javier Pupiales, IBM i Systems Developer, for the IBM TechXchange 2026 Pre-conference Dev Day Hackathon.**