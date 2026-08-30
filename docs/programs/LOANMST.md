# Program: LOANMST

**Source:** `src/rpgle/LOANMST.RPGLE`
**Program type:** RPGLE (fixed-format ILE RPG with mixed /free blocks)
**Last analyzed:** 2026-08-30

---

## Section 1 — Purpose

Maintain loan master records in LOANPF by supporting Add, Update, and Inquiry operations, invoking INTCALC to calculate accrued interest as part of both Add and Update processing.

---

## Section 2 — Files used

| File | Type | Access | Notes |
|------|------|--------|-------|
| LOANPF | PF | Update | Keyed (LOANID); UF A E — update/add enabled, externally described. Field definitions from `src/dds/LOANPF.PF` |
| CUSTPF | PF | Input | Keyed (CUSTID); IF E — input-only, externally described. Used to validate customer existence before loan Add |

---

## Section 3 — Parameters

| Name | Direction | Type | Length | Meaning |
|------|-----------|------|--------|---------|
| LOANID | IN | Packed | 10,0 | Loan ID to operate on (`src/rpgle/LOANMST.RPGLE:12`) |
| ACTION | IN | Char | 1 | Requested operation: `A`=Add, `U`=Update, `I`=Inquiry (`src/rpgle/LOANMST.RPGLE:13`) |

---

## Section 4 — Business logic

1. **Parameter receipt:** LOANID and ACTION received via `*ENTRY PLIST`. (`src/rpgle/LOANMST.RPGLE:11-13`)
2. **Action dispatch:** A SELECT/WHEN/OTHER construct routes to SR_ADD, SR_UPD, or SR_INQ based on ACTION value. An unrecognized ACTION sets `*IN90`. (`src/rpgle/LOANMST.RPGLE:23-32`)
3. **Inquiry (SR_INQ):** Chains LOANPF by LOANID; sets `*IN90` if not found. (`src/rpgle/LOANMST.RPGLE:37-44`)
4. **Add (SR_ADD):**
   - Validates that the customer identified by CUSTID exists in CUSTPF; returns if not found. (`src/rpgle/LOANMST.RPGLE:48-54`)
   - Checks for duplicate LOANID; sets `*IN90` and returns if already exists. (`src/rpgle/LOANMST.RPGLE:57-61`)
   - Initializes loan fields: STATUS=`A`, BALANC=PRINAM, FEEDUE=0, INTDUE=0, ORIGDT=`%DATE()`, ACCRDT=`%DATE()`. (`src/rpgle/LOANMST.RPGLE:64-69`)
   - Builds ISO calculation date string from today's date using `%CHAR(Today:*ISO)`. (`src/rpgle/LOANMST.RPGLE:73-74`)
   - Writes the new loan record (`WRITE LOANREC`). (`src/rpgle/LOANMST.RPGLE:77`)
   - Calls INTCALC (`CALL 'INTCALC'`) passing LOANID, CALCDT, and ACCRUED to compute initial interest. (`src/rpgle/LOANMST.RPGLE:80-83`)
   - If ACCRUED > 0: sets INTDUE = ACCRUED, refreshes ACCRDT = `%DATE()`, updates LOANREC. (`src/rpgle/LOANMST.RPGLE:85-89`)
5. **Update (SR_UPD):**
   - Chains LOANPF by LOANID; sets `*IN90` and returns if not found. (`src/rpgle/LOANMST.RPGLE:94-99`)
   - Builds ISO calculation date string. (`src/rpgle/LOANMST.RPGLE:101-104`)
   - Calls INTCALC unconditionally to recalculate accrued interest. (`src/rpgle/LOANMST.RPGLE:107-110`)
   - Overwrites INTDUE with the value returned by INTCALC (`EVAL INTDUE = ACCRUED`). (`src/rpgle/LOANMST.RPGLE:112`)
   - Updates ACCRDT to `%DATE()`. (`src/rpgle/LOANMST.RPGLE:113`)
   - Executes `UPDATE LOANREC`. (`src/rpgle/LOANMST.RPGLE:116`)
6. **Termination:** Sets `*INLR = *ON` and returns. (`src/rpgle/LOANMST.RPGLE:34-35`)

---

## Section 5 — External calls

| Called object | Type | When | Purpose |
|---------------|------|------|---------|
| INTCALC | Program (CALL) | SR_ADD: after initial WRITE, when loan is being added | Compute initial accrued interest for the new loan record (`src/rpgle/LOANMST.RPGLE:80`) |
| INTCALC | Program (CALL) | SR_UPD: before UPDATE of LOANREC | Recalculate accrued interest before updating loan balance (`src/rpgle/LOANMST.RPGLE:107`) |

Note: INTCALC is called via the fixed-format `CALL` opcode (not `CALLP`), which is an external program call. No prototype is present in this source. Parameter layout: LOANID (Packed 10,0), CALCDT (Char 10, ISO format), ACCRUED (Packed 15,2). (`src/rpgle/LOANMST.RPGLE:80-83, 107-110`)

---

## Section 6 — Database operations

### 6.1 Embedded SQL (for SQLRPGLE)

Not applicable — LOANMST is fixed-format RPGLE, not SQLRPGLE.

### 6.2 Native record-level access (for RPG/RPGLE)

| Operation | File / Record | Key / Argument | Commitment control |
|-----------|---------------|---------------|--------------------|
| CHAIN | CUSTPF / CUSTREC | WKCUST (indicator 90) | UNKNOWN |
| CHAIN | LOANPF / LOANREC | LOANID (indicator 01, not-found check) | UNKNOWN |
| CHAIN | LOANPF / LOANREC | LOANID (indicator 01, update lock) | UNKNOWN |
| WRITE | LOANPF / LOANREC | — | UNKNOWN |
| UPDATE | LOANPF / LOANREC | — (record locked by prior CHAIN) | UNKNOWN |

Commitment control: no `COMMIT`, `ROLBK`, or `STRCMTCTL` is visible in this source. Whether commitment control is established by a caller or job description is UNKNOWN. See Section 10.4.

---

## Section 7 — Dependencies

### 7.1 Compile-time

- LOANPF — externally described physical file; fields LOANID, CUSTID, PRINAM, INTRAT, TERM, ORIGDT, ACCRDT, STATUS, BALANC, FEEDUE, INTDUE resolved at compile time. (`src/dds/LOANPF.PF`)
- CUSTPF — externally described physical file; field CUSTID used for customer existence check. (`src/dds/CUSTPF.PF`)

### 7.2 Bind-time

None identifiable from source — no service programs or binding directories declared. CALL 'INTCALC' is a dynamic program call resolved at run time, not a bound call.

### 7.3 Run-time

- INTCALC — external program, called dynamically. Must exist in the job library list. (`src/sqlrpgle/INTCALC.SQLRPGLE`)
- LOANPF — must exist in the job library list.
- CUSTPF — must exist in the job library list.

---

## Section 8 — Financial-domain interpretation

**Confirmed behavior**
SR_ADD: upon adding a new loan, calls INTCALC to obtain an initial accrued-interest value; if ACCRUED > 0, sets INTDUE = ACCRUED and updates the loan record. (`src/rpgle/LOANMST.RPGLE:85-89`)

SR_UPD: upon updating an existing loan, calls INTCALC unconditionally; overwrites INTDUE with the returned ACCRUED value and updates the loan record. (`src/rpgle/LOANMST.RPGLE:107-116`)

**Financial interpretation**
LOANMST orchestrates interest calculation by delegating to INTCALC. The INTDUE field in LOANPF represents the outstanding interest due on the loan. The program refreshes this balance on both Add and Update operations.

**Evidence**
- INTDUE field in LOANPF defined as Packed(15,2) — monetary precision. (`src/dds/LOANPF.PF:24`)
- ACCRUED local variable declared as Packed(15,2). (`src/rpgle/LOANMST.RPGLE:17`)
- `EVAL INTDUE = ACCRUED` in SR_ADD and SR_UPD. (`src/rpgle/LOANMST.RPGLE:86, 112`)

**Unknowns**
- SR_UPD unconditionally overwrites INTDUE with the INTCALC result, even when ACCRUED = 0. The intended business behavior when the recalculated interest is zero is not established by this source. This may be correct (zero means all interest is settled) or may unintentionally clear a previously posted interest balance. UNKNOWN business intent — see Section 10.4.
- The calculation method (simple interest, Actual/365, daily accrual) is confirmed in INTCALC, not in this program.
- Commitment control boundaries are UNKNOWN — whether the WRITE + CALL + UPDATE in SR_ADD constitutes an atomic unit of work cannot be established from this source.

**Validation needed**
- Is the unconditional INTDUE overwrite in SR_UPD the intended behavior, particularly when ACCRUED = 0?
- Should SR_ADD's WRITE and subsequent conditional UPDATE be wrapped in a single unit of work?

---

## Section 9 — Modernization opportunities

**Section 9 governing principles:** Findings primarily concern the primary source. Supporting-source-only issues are context notes. HIGH requires demonstrated security/correctness/financial-integrity risk. UNKNOWN execution context does not become a priority. UNKNOWN business intent does not become a priority.

`[LOW] Fixed-format RPGLE with mixed /free blocks — migrate entire source to fully free-form RPG — [IBM i requirement: NOT APPLICABLE]`
Benefit: consistent style, improved tooling, easier maintenance.

`[LOW] PLIST/PARM and CALL opcode — replace with prototyped EXTPGM call to INTCALC for type-safe parameter passing — [IBM i requirement: NOT APPLICABLE]`
Benefit: compile-time type checking; eliminates potential parameter mismatch between LOANMST and INTCALC.

`[LOW] Indicator-based error signaling (*IN90, *IN01) — replace with named boolean variables — [IBM i requirement: NOT APPLICABLE]`
Benefit: readability; eliminates indicator collision risk.

`VERIFY — business intent required` — The unconditional `EVAL INTDUE = ACCRUED` in SR_UPD (line 112) overwrites the outstanding interest balance regardless of the ACCRUED value. This is an observed behavioral characteristic whose financial correctness depends on undocumented business rules. Not assigned a priority until business intent is established. See Section 10.4.

`VERIFY — execution context required` — Commitment control status for the WRITE/UPDATE sequence in SR_ADD and the UPDATE in SR_UPD is UNKNOWN. This cannot be resolved from this source alone. See Section 10.4.

---

## Section 10 — Risks and open questions

### 10.1 Side effects observed

- `WRITE LOANREC` — inserts a new loan record into LOANPF. (`src/rpgle/LOANMST.RPGLE:77`)
- `UPDATE LOANREC` (SR_ADD) — updates the newly written loan record when ACCRUED > 0. (`src/rpgle/LOANMST.RPGLE:88`)
- `UPDATE LOANREC` (SR_UPD) — updates INTDUE and ACCRDT in an existing loan record unconditionally. (`src/rpgle/LOANMST.RPGLE:116`)
- External call to INTCALC — side effects within INTCALC itself (reads LOANPF via SQL) are outside this program's direct control.

### 10.2 Error and recovery behavior

- Indicator `*IN90` used for error conditions (customer not found, duplicate loan, loan not found for update). (`src/rpgle/LOANMST.RPGLE:42, 59, 97`)
- Indicator `*IN01` used for record-not-found on CHAIN. (`src/rpgle/LOANMST.RPGLE:38-43`)
- No `MONITOR/ON-ERROR` or `%ERROR` checks. No INFDS or INFSR declared.
- No error check on the CALL to INTCALC — if INTCALC terminates abnormally the CALL will surface an unhandled exception.
- No rollback logic; recovery behavior on failure during SR_ADD (after WRITE but before UPDATE) is UNKNOWN.

### 10.3 Risks

- **Potential risk:** In SR_ADD, the new loan record is written before INTCALC is called. If INTCALC fails or the subsequent UPDATE fails, LOANPF could contain a record with INTDUE=0 that should have a non-zero value. Whether a caller provides commit/rollback protection is UNKNOWN.
- **Potential risk:** Unconditional `EVAL INTDUE = ACCRUED` in SR_UPD: if ACCRUED is returned as 0 (e.g., no elapsed days, inactive loan path, or INTCALC error path), INTDUE is cleared. Impact on downstream financial processing is UNKNOWN.
- No error handling around CALL 'INTCALC' — an INTCALC failure will propagate as an unhandled exception to LOANMST's caller.

### 10.4 Open questions

- Is the unconditional `EVAL INTDUE = ACCRUED` in SR_UPD the intended behavior when ACCRUED = 0? Could it unintentionally clear a valid outstanding interest balance?
- Does a caller or job description establish commitment control before invoking LOANMST, such that the WRITE + INTCALC + conditional UPDATE in SR_ADD form an atomic unit of work?
- Should there be error handling around the CALL to INTCALC in both SR_ADD and SR_UPD?
- LOANPF comment notes no referential integrity between LOANPF.CUSTID and CUSTPF.CUSTID (`src/dds/LOANPF.PF:4-6`). Is this intentional? What prevents orphaned loan records?
- IBM i compatibility for free-form RPG migration and prototype replacement: `VERIFY` — confirm compiler PTF level in target environment.
