---
name: diagram-flow
description: Generate evidence-based Mermaid architecture and flow diagrams for legacy IBM i financial-platform code — including program call graphs, data models across DDS and SQL objects, end-to-end transaction sequences, and business processing flows — for onboarding developers and supporting modernization discussions in the FINOVA workspace.
user-invocable: true
---

# Skill: diagram-flow

Follow this workflow to produce evidence-based Mermaid diagrams for the
FINOVA financial-platform codebase.

Always respect the FINOVA project rules loaded from `.bob/rules/`.

When financial flows are diagrammed, apply the financial-analysis framework
defined in the FINOVA project rules and never invent flows, edges,
relationships, financial rules, or business behavior that the available
source evidence does not demonstrate.

<Steps>
<Step>
Identify the diagram type requested by the user or clearly implied by the
input.

Supported types:

- Call graph — program-to-program and program-to-procedure calls
- Data model — files, tables, views, keys, and access paths
- Sequence — end-to-end business transaction across programs and data stores
- Business processing flow — batch or online processing and decision flow

If the diagram type cannot be determined reliably from the request, ask the
user which type is required before generating the output.

Do not guess.
</Step>
<Step>
Determine the analysis strategy from the input scope.

For a single program or a small explicitly provided set of programs:

- Read each relevant source file end-to-end.
- Follow directly referenced source files only when required to establish
  an edge, relationship, participant, or business step.

For a folder or the whole codebase:

- First inventory the available source objects.
- Identify relationships incrementally.
- Read source files only as needed to establish diagram evidence.
- Do not load the entire source tree into context at once.
- Partition large scopes into logical or connected subsets.
- If the discovered graph would exceed 60 nodes, generate multiple
  subdiagrams rather than one monolithic diagram.

Cost-defense rule:

If the inventory reveals more than 20 program-type source files in scope,
STOP before reading the source files end-to-end and ask the user which
subset, module, transaction, or functional area should be prioritized.

Do not analyze the complete large scope automatically.
</Step>
<Step>
Determine the output path following FINOVA project conventions:

- Call graph:
  `docs/diagrams/<SCOPE>_CALL_GRAPH.md`

- Data model:
  `docs/diagrams/<SCOPE>_DATA_MODEL.md`

- Sequence diagram:
  `docs/diagrams/<TRANSACTION_NAME>_FLOW.md`

- Business processing flow:
  `docs/diagrams/<PROCESS_NAME>_PROCESS.md`

`<SCOPE>` conventions:

- Single-program scope:
  use the program name in uppercase
  (for example `CUSTMNT_CALL_GRAPH.md`).

- Whole-codebase scope:
  use `FINOVA`
  (for example `FINOVA_CALL_GRAPH.md`).

- Explicit user-provided set:
  use a short descriptive label agreed with or supplied by the user.

If a diagram file already exists for the same target, DO NOT overwrite it.

Ask the user whether to:

1. replace the existing diagram, or
2. produce a new file with a numeric suffix
   (for example `CUSTMNT_CALL_GRAPH_2.md`).

Do not choose automatically.
</Step>
<Step>
Read the relevant source files according to the scope established above.

Extract only evidence-based relationships.

Relevant evidence may include:

- `CALL`
- `CALLP`
- prototypes using `EXTPGM`
- prototypes using `EXTPROC`
- bound procedures
- embedded SQL targets
- native record-level access
- DDS definitions
- SQL DDL
- SQL views
- Logical File definitions
- Data Area references
- Data Queue references
- CL command invocations
- Copy members
- Include files
- commitment-control operations
- transaction boundaries
- externally referenced programs or procedures

Resolve `CALLP` targets using their prototypes when available.

An `EXTPROC` declaration identifies an external procedure but does NOT by
itself identify the service program that exports that procedure.

Data Areas, Data Queues, tables, views, and copy members may be collected as
dependency evidence, but they MUST NOT be represented as program-call edges.

Do NOT invent relationships that the source does not demonstrate.

Mark uncertainty explicitly using `UNKNOWN`, `INFERRED`, or `[external]`
according to the conventions in the template.
</Step>
<Step>
Produce the Mermaid diagram strictly following the diagram type,
relationship rules, node conventions, edge conventions, legend format,
evidence format, and section layout defined in:

`diagram-template.md`

The template is authoritative for visual and evidence conventions.

Do not introduce additional Mermaid diagram types or relationship semantics.
</Step>
<Step>
Verify the output before finishing.

Confirm all of the following:

- The output file exists at the correct path.
- The Mermaid code fence uses an approved diagram keyword:
  `flowchart LR`, `flowchart TD`, `sequenceDiagram`, or `classDiagram`.
- The document contains a title.
- The document contains a `## Legend` section.
- The document contains a `## Evidence` section.
- The Evidence section lists the source files actually analyzed.
- Every non-obvious node or edge has source evidence.
- Every uncertain relationship is explicitly marked.
- No invented program, procedure, file, table, relationship, or financial
  rule appears.
- No real institution name, institution-specific product identifier,
  customer name, account identifier, credential, or secret appears.
- Each Mermaid fence contains at most 60 nodes.
</Step>
<Step>
Report the result.

Include:

- output file path
- diagram type
- analysis scope
- number of source files analyzed
- number of nodes
- number of edges
- number of `UNKNOWN` references
- number of `INFERRED` relationships
- number of `[external]` references

Do NOT modify any source file.

Do NOT create files beyond the single requested diagram document.
</Step>
</Steps>

## Guardrails

- Never generate a diagram edge without source evidence.

- Never invent a program, procedure, service program, file, table, view,
  Data Area, Data Queue, or external system to fill a visual gap.

- Never state that two programs interact unless an actual invocation or
  explicit communication mechanism demonstrates the interaction.

- Never create a direct program-to-program edge solely because two programs
  access the same table, file, Data Area, Data Queue, or other shared object.

- Shared-resource access demonstrates coupling through a resource, not a
  direct program call.

- Never classify `CALLP` as a program call solely because `CALLP` is used.
  Resolve the associated prototype when available.

- Never draw a bind edge to a service program unless the available evidence
  identifies the providing service program or module.

- `EXTPROC` alone identifies an external procedure name; it does not prove
  which service program exports that procedure.

- Never claim a formal data relationship solely because two objects contain
  matching field names.

- Keyed access, `CHAIN`, SQL joins, repeated search arguments, or matching
  field names may suggest a relationship but do NOT prove referential
  integrity.

- Never assign `1:1`, `1:N`, or `N:M` cardinality unless the available
  evidence supports that cardinality.

- Mark strongly suggested but unconfirmed relationships as `INFERRED`.

- Never treat a Logical File as inheriting from a Physical File.
  A Logical File represents an access path or logical view, not an
  object-oriented subclass.

- Never include Data Areas, Data Queues, tables, views, or copy members as
  nodes in a call graph.

- Never interpret common financial patterns as confirmed business rules
  unless the source evidence demonstrates them.

- Never infer a payment waterfall, interest convention, accounting effect,
  delinquency rule, rate periodicity, or settlement behavior merely because
  the pattern is common in financial systems.

- Never expose real institution names, institution-specific product names
  or identifiers, customer names, account identifiers, credentials, or
  secrets.

- Generic financial concepts such as `consumer loan`, `mortgage`,
  `payment`, `interest`, `principal`, or `checking account` are permitted
  when useful for explaining business meaning.

- Never produce a Mermaid fence exceeding 60 nodes.
  Split large scopes into smaller diagrams and cross-reference them.

- Use only broadly supported Mermaid syntax.

- Do not use `stateDiagram`, `gitGraph`, `gantt`, `erDiagram`, or
  experimental diagram types for this project.

## Auxiliary files

- `diagram-template.md` — authoritative template for Mermaid diagram types,
  node and edge conventions, relationship rules, legends, evidence sections,
  and post-processing validation.
