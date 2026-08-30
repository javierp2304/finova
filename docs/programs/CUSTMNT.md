# Program: CUSTMNT

**Source:** `src/rpgle/CUSTMNT.RPGLE`
**Program type:** RPGLE (fixed-format ILE RPG)
**Last analyzed:** 2026-08-30

---

## Section 1 — Purpose

Maintain customer master records in CUSTPF by supporting Add, Update, Inquiry, and Delete operations through an interactive display-file interface.

---

## Section 2 — Files used

| File | Type | Access | Notes |
|------|------|--------|-------|
| CUSTPF | PF | Update | Keyed (CUSTID); UNIQUE key declared in DDS (`src/dds/CUSTPF.PF:5`). UF A E — update/add enabled, externally described |
| CUSTDF | UNKNOWN | Update | Display file (WORKSTN); CF E — externally described; no DDS source present in workspace. Record formats MAINSCN implied by EXFMT usage |

---

## Section 3 — Parameters

| Name | Direction | Type | Length | Meaning |
|------|-----------|------|--------|---------|
| WKMODE | IN | Char | 1 | Requested operation: `A`=Add, `U`=Update, `D`=Delete, `I`=Inquiry (`src/rpgle/CUSTMNT.RPGLE:20`) |
| WKCUST | IN | Packed | 7,0 | Customer ID to operate on (`src/rpgle/CUSTMNT.RPGLE:21`) |

---

## Section 4 — Business logic

1. **Display and loop:** Presents the MAINSCN screen via `EXFMT` and enters a `DOW NOT *IN03` loop — the loop continues until the user presses F3 (indicator 03). (`src/rpgle/CUSTMNT.RPGLE:24-44`)
2. **Mode dispatch:** Inspects WKMODE and routes to one of four subroutines: SR_VAL → SR_ADD (Add), SR_VAL → SR_UPD (Update), SR_DLT (Delete), or SR_INQ (Inquiry). (`src/rpgle/CUSTMNT.RPGLE:27-41`)
3. **Validation (SR_VAL):** Checks that CUSTNM is not blank and that CUSTST is `A` or `I`; sets indicator 90 and populates ERRMSG if either check fails. Validation is called for Add and Update before write operations proceed. (`src/rpgle/CUSTMNT.RPGLE:53-67`)
4. **Inquiry (SR_INQ):** Chains CUSTPF by WKCUST; sets ERRMSG if not found. (`src/rpgle/CUSTMNT.RPGLE:69-75`)
5. **Add (SR_ADD):** Checks for duplicate CUSTID before writing. Sets CUSTID from WKCUST, forces CUSTST to `A`, records creation date via `%DATE()`, then executes `WRITE CUSTREC`. (`src/rpgle/CUSTMNT.RPGLE:77-90`)
6. **Update (SR_UPD):** Chains by WKCUST to lock the record; if found, moves WKCUST into CUSTID and executes `UPDATE CUSTREC` — screen fields not changed are preserved by virtue of the externally described record still holding their values. (`src/rpgle/CUSTMNT.RPGLE:92-102`)
7. **Delete (SR_DLT):** Chains by WKCUST; prevents deletion of an active customer (CUSTST = `A`); executes `DELETE CUSTREC` only for inactive customers. (`src/rpgle/CUSTMNT.RPGLE:104-117`)
8. **Termination:** Sets `*INLR = *ON` and returns after the display loop exits. (`src/rpgle/CUSTMNT.RPGLE:46-47`)

---

## Section 5 — External calls

| Called object | Type | When | Purpose |
|---------------|------|------|---------|
| None | — | — | No external program or procedure calls are present in this source. |

---

## Section 6 — Database operations

### 6.1 Embedded SQL (for SQLRPGLE)

Not applicable — CUSTMNT is fixed-format RPGLE, not SQLRPGLE.

### 6.2 Native record-level access (for RPG/RPGLE)

| Operation | File / Format | Key / Argument | Commitment control |
|-----------|---------------|---------------|--------------------|
| EXFMT | CUSTDF / MAINSCN | — | Not applicable (display file) |
| CHAIN | CUSTPF / CUSTREC | WKCUST (indicator 01) | UNKNOWN — no COMMIT/ROLBK in this source; may be established by caller or job |
| CHAIN | CUSTPF / CUSTREC | CUSTID (indicator 90, duplicate check) | UNKNOWN |
| CHAIN | CUSTPF / CUSTREC | WKCUST (indicator 90, for update) | UNKNOWN |
| CHAIN | CUSTPF / CUSTREC | WKCUST (indicator 90, for delete) | UNKNOWN |
| WRITE | CUSTPF / CUSTREC | — | UNKNOWN |
| UPDATE | CUSTPF / CUSTREC | — | UNKNOWN |
| DELETE | CUSTPF / CUSTREC | — | UNKNOWN |

---

## Section 7 — Dependencies

### 7.1 Compile-time

- CUSTPF — externally described physical file; field definitions (CUSTID, CUSTNM, CUSTAD, CUSTPH, CUSTST, CUSTDT) resolved at compile time. (`src/dds/CUSTPF.PF`)
- CUSTDF — externally described display file; record format MAINSCN and field definitions (including CUSTNM, CUSTST used in SR_VAL) resolved at compile time. DDS source not present in workspace.

### 7.2 Bind-time

None identifiable from source — no service programs or binding directories declared.

### 7.3 Run-time

- CUSTPF — must exist in the job library list.
- CUSTDF — must exist in the job library list.
- WKMODE and WKCUST — supplied by the calling program (confirmed: MAINMENU passes `'I'` and `&CUSTID` via `CALL PGM(CUSTMNT) PARM('I' &CUSTID)` at `src/cl/MAINMENU.CLLE:30`).

---

## Section 8 — Financial-domain interpretation

No financial-domain logic detected in this program.

CUSTMNT performs customer master CRUD against CUSTPF. No monetary calculations, interest accruals, payment allocations, balance updates, or accounting effects are present in this source.

---

## Section 9 — Modernization opportunities

**Section 9 governing principles:** Findings primarily concern the primary source. Supporting-source-only issues are context notes. HIGH requires demonstrated security/correctness/financial-integrity risk. UNKNOWN execution context does not become a priority. Confirmed business rules are not findings.

`[LOW] Fixed-format RPGLE with indicator-based error handling — convert indicator *IN90 and *IN01 to named boolean variables and use structured condition testing — [IBM i requirement: NOT APPLICABLE]`
Benefit: improved readability and reduced risk of indicator collision with other programs sharing the same activation group.

`[LOW] Mixed fixed-format and free-form RPG (limited /free block) — migrate the full source to fully free-form RPG — [IBM i requirement: NOT APPLICABLE]`
Benefit: consistent style, easier maintenance, improved tooling support.

`[LOW] PLIST/PARM parameter passing — replace with a procedure prototype using EXTPGM for type-safe parameter passing — [IBM i requirement: NOT APPLICABLE]`
Benefit: compile-time type checking; eliminates silent parameter-type mismatches.

`[LOW] Commitment control status for WRITE/UPDATE/DELETE is UNKNOWN — confirm whether the calling context establishes commitment control for the CUSTPF update operations — [IBM i requirement: NOT APPLICABLE]`

`VERIFY — execution context required` — Whether commitment control wraps the CUSTPF writes depends on the caller and job configuration, which cannot be established from this source alone. See Section 10.4.

---

## Section 10 — Risks and open questions

### 10.1 Side effects observed

- `WRITE CUSTREC` — inserts a new customer record into CUSTPF. (`src/rpgle/CUSTMNT.RPGLE:89`)
- `UPDATE CUSTREC` — updates an existing customer record in CUSTPF. (`src/rpgle/CUSTMNT.RPGLE:101`)
- `DELETE CUSTREC` — removes a customer record from CUSTPF. (`src/rpgle/CUSTMNT.RPGLE:116`)
- CUSTST forced to `A` on every new Add, regardless of any screen-entered status value. (`src/rpgle/CUSTMNT.RPGLE:87`)
- CUSTDT set to `%DATE()` (system date) on Add only; not updated on subsequent changes. (`src/rpgle/CUSTMNT.RPGLE:88`)

### 10.2 Error and recovery behavior

- Indicator `*IN90` used as an error flag: set ON by SR_VAL (validation failure) and by SR_ADD/SR_UPD/SR_DLT (record not found, duplicate). Error message stored in ERRMSG; display behavior depends on CUSTDF format definition (not available). (`src/rpgle/CUSTMNT.RPGLE:54-66`)
- Indicator `*IN01` used as not-found flag in SR_INQ. (`src/rpgle/CUSTMNT.RPGLE:70-74`)
- No `MONITOR/ON-ERROR` blocks. No `%ERROR` or `%STATUS` checks on native I/O. No INFDS or INFSR declared.
- No explicit rollback logic. Recovery behavior on I/O failure is UNKNOWN.

### 10.3 Risks

- **Potential risk:** No error checking follows WRITE, UPDATE, or DELETE native I/O operations. An I/O failure (e.g., duplicate key on WRITE, record lock on UPDATE) would result in an unhandled exception whose behavior depends on the job's error-handling configuration.
- **Potential risk:** Commitment control status for CUSTPF updates is UNKNOWN. If no commitment control is in effect, a partially completed operation (e.g., Add followed by a crash before confirmation) cannot be rolled back.
- No DDS source for CUSTDF is present in the workspace; the complete set of displayable fields and screen indicators cannot be verified.

### 10.4 Open questions

- Does any calling program or CL wrapper establish commitment control before invoking CUSTMNT? If not, is that intentional for this entity type?
- What fields does CUSTDF MAINSCN expose for entry during Update mode? Are fields such as CUSTAD, CUSTPH, and CUSTST editable from the screen?
- Is CUSTST intentionally forced to `A` on every Add, or should the screen-entered status be honored?
- Is CUSTDF in scope for separate analysis? Its DDS source is not present in the workspace.
- IBM i compatibility for any recommended free-form RPG migration: `VERIFY` — confirm compiler PTF level in the target environment.
