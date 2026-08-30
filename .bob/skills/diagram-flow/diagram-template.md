# FINOVA Diagram Template

**Purpose:** Authoritative template for diagrams produced by the
`diagram-flow` skill.

Follow diagram-type selection, node shapes, labels, relationship rules,
legend conventions, evidence conventions, and post-processing validation
exactly.

Examples in this template are illustrative only.

Never copy an example object, relationship, label, business rule, or
transaction into a generated diagram unless the analyzed source provides
evidence for it.

**Output header:** every generated diagram document starts with:

# <Diagram title>

**Diagram type:** Call graph / Data model / Sequence / Business flow  
**Scope:** <programs or folder analyzed>  
**Last generated:** <YYYY-MM-DD>  
**Source files analyzed:** <count>

---

## Diagram type selection

| Purpose | Mermaid type | Direction |
|---------|--------------|-----------|
| Program-to-program call graph | `flowchart LR` | left to right |
| Program-to-procedure call graph | `flowchart LR` | left to right |
| Data model (files, tables, views, access paths) | `classDiagram` | n/a |
| End-to-end transaction | `sequenceDiagram` | n/a |
| Business processing flow | `flowchart TD` | top-down |

Use only these diagram types.

Do not use:

- `stateDiagram`
- `gitGraph`
- `gantt`
- `erDiagram`
- experimental Mermaid diagram types

---

## Scope boundaries

A diagram must represent only relationships supported by the analyzed scope.

Objects referenced by source code but unavailable in the workspace may
appear only as `[external]` or `UNKNOWN` according to the conventions below.

Do not recursively expand external references unless the user explicitly
provides or requests the additional source.

---

## Future extension

An architecture dependency graph combining:

- programs
- procedures
- tables
- views
- Physical Files
- Logical Files
- Data Areas
- Data Queues
- copy members
- external systems

is intentionally NOT implemented in this version of `diagram-flow`.

If the user requests a complete dependency graph, explain that this modality
is outside the current skill scope and suggest either:

- a Data Model for data relationships, or
- the `explain-rpg` output for detailed dependency analysis.

Do not silently approximate a dependency graph using a call graph.

---

## 1. Call graph conventions

Use:

`flowchart LR`

### Node types

Program (RPGLE / SQLRPGLE):

`PGMNAME[PGMNAME]`

CL program:

`CLNAME([CLNAME])`

Procedure:

`PROCNAME[[PROCNAME]]`

External program or procedure not available in the workspace:

`EXTNAME((external))`

Add the label:

`[external]`

Dynamic or unresolved target:

`UNKNOWN{{UNKNOWN}}`

### Edge types

Static program call:

`CALLER --> CALLEE`

Resolved prototyped external-program call:

`CALLER --> CALLEE`

Dynamic call:

`CALLER -.-> UNKNOWN`

CL invocation:

`CALLER -->|CL cmd| TARGET`

Confirmed bind relationship:

`PROGRAM ==> |binds| SERVICE`

A bind relationship may be drawn ONLY when the available source or build
evidence identifies the actual providing service program or module.

`EXTPROC` alone is insufficient evidence.

### Prohibited call-graph elements

Do NOT include these as call-graph nodes:

- tables
- SQL views
- Physical Files
- Logical Files
- Data Areas
- Data Queues
- copy members

Do NOT create program-to-program edges based solely on shared resource
access.

---

## 2. Data model conventions

Use:

`classDiagram`

The Data Model represents data objects and relationships between data
objects.

Program nodes do NOT belong in this diagram type.

### Data object types

A data object may represent:

- Physical File
- Logical File
- SQL table
- SQL view

Represent each available data object as a class.

Example syntax:

```mermaid
classDiagram
class ACCOUNT_DATA {
  +ACCOUNT_ID
  +BALANCE
}
```

The example names above are illustrative only.

### Relationship confidence

Every relationship must be treated as one of:

- `CONFIRMED`
- `INFERRED`
- `UNKNOWN`

#### CONFIRMED

Use `CONFIRMED` only when authoritative structural evidence establishes the
relationship.

Examples of strong evidence include:

- explicit SQL foreign-key constraints
- SQL DDL defining referential integrity
- DDS definitions establishing an access path over specific Physical Files
- SQL view definitions explicitly selecting from underlying objects

Do not call something a foreign-key relationship unless foreign-key evidence
actually exists.

#### INFERRED

Use `INFERRED` when source behavior strongly suggests a logical association
but formal referential-integrity evidence is absent.

Possible supporting evidence may include:

- repeated SQL joins
- repeated use of the same business key
- repeated keyed access
- consistent relationship usage across multiple source files

None of these alone proves referential integrity.

Example:

`ACCOUNT_DATA ..> PAYMENT_DATA : ACCOUNT_ID <<INFERRED>>`

#### UNKNOWN

Use `UNKNOWN` when the available source suggests that a relationship exists
but does not provide enough information to characterize it safely.

### Cardinality

Never assign:

- `1:1`
- `1:N`
- `N:M`

unless the available structural evidence supports the claimed cardinality.

A matching field name does not establish cardinality.

A SQL join does not automatically establish cardinality.

A `CHAIN` operation does not automatically establish cardinality.

### Logical File relationships

A Logical File is an access path or logical view over one or more underlying
Physical Files.

Represent:

`LOGICAL_FILE ..> PHYSICAL_FILE : access path over`

Do NOT use:

`--|>`

because Mermaid uses that notation for inheritance/generalization.

If a join Logical File is explicitly defined over multiple Physical Files,
draw one dependency edge to each proven underlying Physical File.

### SQL View relationships

When a SQL view definition explicitly identifies its underlying table or
view, represent:

`SQL_VIEW ..> BASE_TABLE : selects from`

Do not infer the contents of a SQL view when its definition is unavailable.

---

## 3. Sequence diagram conventions

Use:

`sequenceDiagram`

Sequence diagrams represent demonstrable runtime interactions.

Participants may include:

- programs
- procedures
- data stores
- external systems
- a generic human actor only when an interactive user interaction is
  demonstrated by the available source

Do not invent users or business actors merely to make the diagram easier
to understand.

### Participant examples

```mermaid
sequenceDiagram
participant ENTRY as ENTRY_PROGRAM
participant PROCESS as PROCESS_PROGRAM
participant DATA as DATA_STORE
ENTRY->>PROCESS: CALL
PROCESS->>DATA: database operation
```

These names are illustrative only.

### Interaction rules

- One interaction arrow per demonstrable runtime interaction.

- Use `-->>` for a return only when the caller demonstrably receives or uses
  returned information.

- Use `alt` only when source evidence shows conditional execution.

- Use `opt` only when source evidence shows optional execution.

- Use `loop` only when source evidence shows repetition.

- Database interactions must identify the actual operation when known:
  `SELECT`, `INSERT`, `UPDATE`, `DELETE`, native read, native update, etc.

- Do not turn compile-time or bind-time dependencies into runtime sequence
  interactions.

- Do not invent participants that do not exist in or cannot be supported by
  the analyzed source.

### Financial sequences

When the sequence represents a financial transaction, describe only the
business behavior demonstrated by source evidence.

For example, never assume that a payment applies:

fees → interest → principal

unless the code, configuration, or other analyzed evidence demonstrates
that exact allocation order.

---

## 4. Business processing flow conventions

Use:

`flowchart TD`

### Node types

Start / End:

`([Start])`

Process step:

`[Process step]`

Decision:

`{Condition?}`

Input/output operation:

`[/I/O operation/]`

Called subprocess:

`[[SUBPROCESS]]`

### Rules

- Follow actual execution order.

- Use plain business language for process labels where the meaning can be
  established reliably.

- Decision branches should use meaningful labels such as `Yes` and `No`
  only when the condition semantics are understood.

- Loop backedges must reflect actual repetition in the code.

- Financial calculations should describe observed behavior without
  inventing financial assumptions.

- Do not simplify away a branch when doing so changes the demonstrated
  business behavior.

---

## Legend section (mandatory)

Every diagram document must include:

`## Legend`

immediately after the Mermaid fence.

The legend must explain only the node shapes, edge types, and confidence
markers actually used in that diagram.

Do not paste the full template legend into every output.

When applicable, explain:

- `[external]`
- `UNKNOWN`
- `INFERRED`
- `CONFIRMED`
- static calls
- dynamic calls
- bind relationships

---

## Evidence section (mandatory)

Every diagram document must include:

`## Evidence`

The Evidence section must list the source files actually analyzed.

For each non-obvious node, edge, relationship, business step, or transaction
interaction, provide evidence using:

`<relative-path>:<line-start>-<line-end>`

Example format:

`src/rpgle/PROGRAM.RPGLE:100-115 — establishes CALL to TARGET`

If reliable line numbers are unavailable, cite the nearest identifiable
procedure, subroutine, declaration, DDS definition, or SQL statement.

Example:

`src/sqlrpgle/PROGRAM.SQLRPGLE (procedure PROCESS_PAYMENT)`

Never invent line numbers.

### Inferred relationships

List every `INFERRED` relationship separately and explain:

- what evidence suggests it
- what evidence is missing
- why it is not `CONFIRMED`

### Unknown references

List every `UNKNOWN` relationship or target and explain what could not be
resolved.

### External references

List every `[external]` program, procedure, or system that is referenced by
the analyzed code but not resolvable within the supplied workspace scope.

Do not claim anything about the internal behavior of an external object
whose source is unavailable.

---

## Financial-flow interpretation

For financial sequence or business-flow diagrams, add a short paragraph
above the Mermaid fence containing:

**Financial interpretation:** <description>

The description must distinguish:

- confirmed business behavior
- inferred meaning
- unresolved financial assumptions

If the exact financial meaning cannot be determined, say so explicitly.

Do not infer:

- rate periodicity
- day-count convention
- payment waterfall
- delinquency threshold
- settlement finality
- accounting classification
- regulatory treatment

unless source evidence supports the claim.

---

## Sensitive-data rules

Never include:

- real financial-institution names
- institution-specific product names or identifiers
- customer names
- full account identifiers
- payment-card credentials
- passwords
- secrets
- production hostnames
- IP addresses
- connection strings

Use project-approved placeholders when examples are necessary.

Generic domain terms such as:

- consumer loan
- mortgage
- deposit
- payment
- principal
- interest
- fee
- account
- settlement

are permitted.

---

## Size and readability rules

- Target fewer than 30 nodes for a normal diagram.

- Hard maximum: 60 nodes per Mermaid fence.

- If a scope exceeds the hard maximum, partition it into meaningful
  subdiagrams.

- Prefer readable object names over excessive descriptive text inside nodes.

- Preserve actual IBM i object names when they are safe to display and are
  part of the analyzed synthetic or approved project source.

- Do not create decorative nodes that add no architectural or business
  meaning.

- Keep the whole output document under 400 lines.

---

## Post-processing checklist

After writing the diagram file, verify:

1. The Mermaid fence uses one of the supported diagram types.

2. Every node used in the diagram has a complete declaration.

3. Every non-obvious edge has corresponding Evidence.

4. Every `INFERRED` relationship appears in the Evidence section.

5. Every `UNKNOWN` reference appears in the Evidence section.

6. Every `[external]` reference appears in the Evidence section.

7. The Legend section exists and describes only conventions actually used.

8. No placeholder such as `TODO`, `XXX`, or `FIXME` remains.

9. No prohibited sensitive information appears.

10. No prohibited data-resource node appears in a Call Graph.

11. No Logical File relationship uses inheritance notation.

12. No bind edge appears without evidence identifying the provider.

13. No cardinality appears without sufficient structural evidence.

14. No program node appears inside a Data Model.

15. No financial rule appears unless supported by evidence.

16. No Mermaid fence exceeds 60 nodes.
