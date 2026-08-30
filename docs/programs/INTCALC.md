# Program: INTCALC

**Source:** `src/sqlrpgle/INTCALC.SQLRPGLE`
**Program type:** SQLRPGLE (fixed-format ILE RPG with embedded SQL and /free block)
**Last analyzed:** 2026-08-30

---

## Section 1 — Purpose

Calculate accrued interest for a specified loan as of a given calculation date, returning the total outstanding interest including any previously stored interest due.

---

## Section 2 — Files used

| File | Type | Access | Notes |
|------|------|--------|-------|
| LOANPF | SQL table | Input | Read via embedded SQL SELECT; fields BALANC, INTRAT, INTDUE, ACCRDT, STATUS. No native I/O operations. (`src/sqlrpgle/INTCALC.SQLRPGLE:45-49`) |

---

## Section 3 — Parameters

| Name | Direction | Type | Length | Meaning |
|------|-----------|------|--------|---------|
| LOANID | IN | Packed | 10,0 | Loan identifier for which interest is calculated (`src/sqlrpgle/INTCALC.SQLRPGLE:13,33`) |
| CALCDATE | IN | Char | 10 | Calculation date in ISO format YYYY-MM-DD (`src/sqlrpgle/INTCALC.SQLRPGLE:14,34`) |
| ACCRUED | OUT | Packed | 15,2 | Computed total accrued interest returned to caller (`src/sqlrpgle/INTCALC.SQLRPGLE:15,35`) |

Direction established from declarations and usage: LOANID and CALCDATE are read-only inputs used in SQL host variables and date conversion; ACCRUED is set by this program and returned to the caller. (`src/sqlrpgle/INTCALC.SQLRPGLE:38,53,60,93`)

---

## Section 4 — Business logic

1. **Initialize output:** Sets ACCRUED = 0 before any processing. (`src/sqlrpgle/INTCALC.SQLRPGLE:38`)
2. **Load loan data:** Executes a parameterized SQL SELECT against LOANPF to retrieve BALANC, INTRAT, INTDUE, ACCRDT, and STATUS for the given loan. If SQLCODE ≠ 0 (loan not found or SQL error), sets ACCRUED = 0 and returns. (`src/sqlrpgle/INTCALC.SQLRPGLE:44-56`)
3. **Active-loan check:** If the loan's STATUS ≠ `A` (not active), returns the stored INTDUE value as ACCRUED without adding new accrual. (`src/sqlrpgle/INTCALC.SQLRPGLE:58-63`)
4. **Convert calculation date:** Converts the CALCDATE character string to a date value via `SET :WKCALCDT = DATE(:HV_CALCDT)`. If SQLCODE ≠ 0, returns the stored INTDUE as ACCRUED. (`src/sqlrpgle/INTCALC.SQLRPGLE:65-73`)
5. **Compute elapsed days:** Calculates WKDAYS = `DAYS(WKCALCDT) - DAYS(WKACCRDT)` using Db2 for i DAYS scalar. If SQLCODE ≠ 0 or result < 0, WKDAYS is set to 0. (`src/sqlrpgle/INTCALC.SQLRPGLE:75-81`)
6. **Compute new interest:** If WKDAYS > 0, WKBALANC > 0, and WKINTRAT > 0: `WKNEWINT = WKBALANC × (WKINTRAT / 365) × WKDAYS`. Otherwise WKNEWINT = 0. (`src/sqlrpgle/INTCALC.SQLRPGLE:83-90`)
7. **Return total outstanding interest:** Sets `ACCRUED = WKINTDUE + WKNEWINT` — the sum of prior outstanding interest and newly computed interest for the elapsed period. (`src/sqlrpgle/INTCALC.SQLRPGLE:92-93`)
8. **Termination:** Sets `*INLR = *ON`. (`src/sqlrpgle/INTCALC.SQLRPGLE:95`)

---

## Section 5 — External calls

| Called object | Type | When | Purpose |
|---------------|------|------|---------|
| None | — | — | No external program or procedure calls are present in this source. |

---

## Section 6 — Database operations

### 6.1 Embedded SQL (for SQLRPGLE)

| Statement | Target | Parameterization | Commitment control |
|-----------|--------|------------------|--------------------|
| SELECT … INTO | LOANPF | Fully parameterized host variable `:HV_LOANID` | UNKNOWN — no COMMIT/ROLBK in this source; commitment control may be established by the caller |
| SET :WKCALCDT = DATE(:HV_CALCDT) | — (scalar assignment) | Host variable `:HV_CALCDT` | Not applicable |
| SET :WKDAYS = DAYS(…) - DAYS(…) | — (scalar computation) | Host variables `:WKCALCDT`, `:WKACCRDT` | Not applicable |

All SQL operations use properly declared host variables. No dynamic SQL and no string concatenation are present. No SQL injection risk.

SQLCODE is checked after the SELECT and after both SET statements. (`src/sqlrpgle/INTCALC.SQLRPGLE:51, 69, 79`)

### 6.2 Native record-level access (for RPG/RPGLE)

Not applicable — all database access is via embedded SQL.

---

## Section 7 — Dependencies

### 7.1 Compile-time

- LOANPF — SQL table accessed by name in embedded SQL; field definitions (BALANC, INTRAT, INTDUE, ACCRDT, STATUS) must match at compile time. (`src/dds/LOANPF.PF`)
- SQL precompiler — SQLRPGLE source requires the ILE RPG compiler with embedded SQL preprocessing.

### 7.2 Bind-time

None identifiable from source — no service programs or binding directories declared.

### 7.3 Run-time

- LOANPF — must exist and be accessible in the job library list at runtime.
- SQL runtime environment — SQLRPGLE program requires the Db2 for i SQL runtime.

---

## Section 8 — Financial-domain interpretation

**Confirmed behavior**

The interest calculation at `src/sqlrpgle/INTCALC.SQLRPGLE:87` is:

```
WKNEWINT = WKBALANC × (WKINTRAT / 365) × WKDAYS
```

The comment immediately above this line reads: *"Interest calculation: simple interest, daily accrual, Actual/365"* (`src/sqlrpgle/INTCALC.SQLRPGLE:83-84`). The source also confirms: *"Rate stored as decimal fraction: 0.1200 = 12.00%"* (`src/sqlrpgle/INTCALC.SQLRPGLE:85`).

The returned value is `ACCRUED = WKINTDUE + WKNEWINT` — the sum of any previously stored interest due and the newly accrued amount for the elapsed period. (`src/sqlrpgle/INTCALC.SQLRPGLE:93`)

**Financial interpretation**

This program implements **simple interest** accrual using a **daily rate** derived by dividing the stored annual rate by 365. The number of elapsed days is computed as the actual difference between CALCDATE and the last accrual date (ACCRDT) using `DAYS()` — confirming an **Actual/365** day-count basis.

The annual rate WKINTRAT is stored as a decimal fraction (e.g., 0.1200 for 12.00%) as confirmed by both the in-source comment and the LOANPF DDS column heading comment. (`src/dds/LOANPF.PF:13-14`)

This is a confirmed business rule for the FINOVA synthetic application. It is reported as CONFIRMED, not as a modernization defect.

**Evidence**

- `src/sqlrpgle/INTCALC.SQLRPGLE:3-4` — header comment explicitly states "simple interest, daily accrual, Actual/365"
- `src/sqlrpgle/INTCALC.SQLRPGLE:83-85` — inline comment repeats the formula and rate representation
- `src/sqlrpgle/INTCALC.SQLRPGLE:87` — `WKNEWINT = WKBALANC * (WKINTRAT / 365) * WKDAYS`
- `src/sqlrpgle/INTCALC.SQLRPGLE:75-77` — `WKDAYS = DAYS(WKCALCDT) - DAYS(WKACCRDT)` (actual elapsed days)
- `src/dds/LOANPF.PF:13` — INTRAT defined as Packed(7,4); comment: "Stored as decimal fraction"
- `src/sqlrpgle/INTCALC.SQLRPGLE:19` — WKINTRAT declared S 7P 4

**Unknowns**

- Rounding: the arithmetic produces a result that is stored in WKNEWINT (Packed 15,2) and then accumulated into ACCRUED (Packed 15,2). The rounding behavior when intermediate calculation results are truncated to two decimal places depends on the IBM i packed-decimal arithmetic rules. The point of rounding and the direction (truncation vs. round-half-up) cannot be determined from the source alone.
- Whether the ACCRDT date used as the accrual start date is updated atomically with each calculation is controlled by callers (LOANMST, PAYAPPL, BATCHINT), not by INTCALC itself.
- Leap-year treatment: the divisor is fixed at 365. In a leap year with 366 days, the Actual/365 convention still uses 365. Whether this is the required contractual convention or a simplification is UNKNOWN from the application source alone.

**Validation needed**

- Is Actual/365 the contractually required day-count convention for all loan products in this application?
- What is the required rounding behavior for fractional cent amounts in WKNEWINT?
- Is the fixed divisor of 365 correct for all products, or should leap-year handling use 366 in some circumstances?

---

## Section 9 — Modernization opportunities

**Section 9 governing principles:** Findings primarily concern the primary source. Confirmed financial business rules are facts, not modernization defects. UNKNOWN business intent does not become a priority.

`[LOW] Fixed-format RPGLE mixed with /free block — migrate entire source to fully free-form RPGLE — [IBM i requirement: NOT APPLICABLE]`
Benefit: consistent style, improved tooling, easier maintenance.

`[LOW] PLIST/PARM parameter passing — replace with a procedure prototype using EXTPGM for type-safe parameter declarations — [IBM i requirement: NOT APPLICABLE]`
Benefit: compile-time type checking for all callers of INTCALC.

`[LOW] Indicator-based program termination (*INLR = *ON at multiple return points) — consolidate to a single exit point — [IBM i requirement: NOT APPLICABLE]`
Benefit: clearer control flow; easier to add consistent post-processing or logging.

`VERIFY — execution context required` — Commitment control context for the SELECT against LOANPF is UNKNOWN. INTCALC performs a read-only SELECT, so this is low risk for data integrity within this program, but the overall transaction boundary is determined by the caller. See Section 10.4.

**Note on Actual/365 and rounding:** The Actual/365 convention and simple-interest formula are CONFIRMED business rules for this application. They are not modernization findings. The unknown rounding behavior is placed in Section 10.4 as a validation question, not a prioritized finding.

---

## Section 10 — Risks and open questions

### 10.1 Side effects observed

- No database writes, updates, or deletes. INTCALC is a read-only calculation program.
- No spool files, data-queue writes, or submitted jobs.
- The returned ACCRUED value is the sole output.

### 10.2 Error and recovery behavior

- SQLCODE checked after SELECT, after date conversion, and after DAYS computation. (`src/sqlrpgle/INTCALC.SQLRPGLE:51, 69, 79`)
- On any SQL error: ACCRUED is set to WKINTDUE (preserving the stored value) or to 0 (on initial SELECT failure), then the program returns. No exception is surfaced to the caller.
- If WKDAYS < 0 (CALCDATE before ACCRDT): WKDAYS is set to 0, preventing negative interest. (`src/sqlrpgle/INTCALC.SQLRPGLE:79-81`)
- No `MONITOR/ON-ERROR` blocks. No native I/O error handling needed (no native I/O present).

### 10.3 Risks

- **Potential risk:** Rounding of intermediate packed-decimal arithmetic is system-determined. If WKBALANC × (WKINTRAT / 365) × WKDAYS produces a value with more than two decimal places, the truncation/rounding behavior could result in systematic small under- or over-accrual depending on the IBM i arithmetic rules in effect. The magnitude of any such discrepancy cannot be established without knowing the specific balances and rates in use.
- **Potential risk:** ACCRDT (the accrual start date) is read from LOANPF but is not updated by INTCALC. If INTCALC is called multiple times for the same loan on the same day without the caller updating ACCRDT, the same days-elapsed value will be returned each time. The caller is responsible for updating ACCRDT after using the returned ACCRUED value.

### 10.4 Open questions

- What is the required rounding convention for WKNEWINT when the result is not an exact two-decimal value? (`UNKNOWN`)
- Is Actual/365 the contractually required day-count basis for all loan products, or does it vary by product type? (`VERIFY — business intent required`)
- Should leap years use a divisor of 366, or is the fixed 365 divisor correct for all products? (`VERIFY — business intent required`)
- Is the caller (LOANMST, PAYAPPL, or BATCHINT) responsible for updating ACCRDT in LOANPF after receiving the ACCRUED value? If not, who holds that responsibility?
- IBM i compatibility for free-form RPG and prototype changes: `VERIFY` — confirm compiler PTF level in target environment.
