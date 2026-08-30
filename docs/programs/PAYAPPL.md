# Program: PAYAPPL

**Source:** `src/sqlrpgle/PAYAPPL.SQLRPGLE`
**Program type:** SQLRPGLE (fixed-format ILE RPG with embedded SQL and /free block)
**Last analyzed:** 2026-08-30

---

## Section 1 — Purpose

Apply a payment to a loan by allocating the payment amount across outstanding fees, accrued interest, and principal in that order, updating the loan record, writing a payment-history record, and setting the loan status to paid-off when the principal balance reaches zero.

---

## Section 2 — Files used

| File | Type | Access | Notes |
|------|------|--------|-------|
| LOANPF | SQL table | Update | Read via SELECT; updated via UPDATE (balance, fees, interest, accrual date, and optionally status). (`src/sqlrpgle/PAYAPPL.SQLRPGLE:62-66, 123-129, 147-150`) |
| PAYMTPF | SQL table | Output | Written via INSERT (payment history record). No referential integrity constraint defined in DDS. (`src/sqlrpgle/PAYAPPL.SQLRPGLE:139-143; src/dds/PAYMTPF.PF:3-6`) |

---

## Section 3 — Parameters

| Name | Direction | Type | Length | Meaning |
|------|-----------|------|--------|---------|
| PAYID | IN | Packed | 10,0 | Payment identifier supplied by caller (`src/sqlrpgle/PAYAPPL.SQLRPGLE:18,49`) |
| LOANID | IN | Packed | 10,0 | Loan to which the payment is applied (`src/sqlrpgle/PAYAPPL.SQLRPGLE:19,50`) |
| PAYAMT | IN | Packed | 15,2 | Total payment amount (`src/sqlrpgle/PAYAPPL.SQLRPGLE:20,51`) |
| PAYDT | IN | Char | 10 | Payment date in ISO format YYYY-MM-DD (`src/sqlrpgle/PAYAPPL.SQLRPGLE:21,52`) |
| RETCD | OUT | Char | 1 | Return code: `0`=success, `E`=error, `S`=status prevents payment (`src/sqlrpgle/PAYAPPL.SQLRPGLE:22,53`) |

---

## Section 4 — Business logic

1. **Initialize:** Sets RETCD = `0` and initializes SQL host variables HV_LOANID, HV_PAYID, HV_PAYDT. (`src/sqlrpgle/PAYAPPL.SQLRPGLE:56-59`)
2. **Read loan:** Executes parameterized SELECT against LOANPF to retrieve BALANC, FEEDUE, INTDUE, STATUS into work variables. If SQLCODE ≠ 0, sets RETCD = `E` and returns. (`src/sqlrpgle/PAYAPPL.SQLRPGLE:62-72`)
3. **Active-loan check:** If WKSTATUS ≠ `A`, sets RETCD = `S` and returns. (`src/sqlrpgle/PAYAPPL.SQLRPGLE:74-78`)
4. **Refresh accrued interest:** Calls INTCALC via prototyped EXTPGM call, passing LOANID, PAYDT, and ACCRUED. Overwrites WKINTDUE with the returned ACCRUED value. (`src/sqlrpgle/PAYAPPL.SQLRPGLE:81-84`)
5. **Payment waterfall — Step 1 (Fees):** Allocates REMAIN to WKFEEDUE; FEEAM receives the allocated amount; REMAIN and WKFEEDUE are updated. If REMAIN < WKFEEDUE, partial fee payment is made. (`src/sqlrpgle/PAYAPPL.SQLRPGLE:89-100`)
6. **Payment waterfall — Step 2 (Interest):** Allocates remaining payment to WKINTDUE; INTAM receives the allocated amount. If REMAIN < WKINTDUE, partial interest payment is made. (`src/sqlrpgle/PAYAPPL.SQLRPGLE:102-111`)
7. **Payment waterfall — Step 3 (Principal):** Allocates remaining payment to WKBALANC, capped at the current balance — payment cannot exceed the outstanding principal. PRIAM receives the allocated amount. (`src/sqlrpgle/PAYAPPL.SQLRPGLE:113-120`)
8. **Update loan record:** Executes parameterized SQL UPDATE on LOANPF setting BALANC, FEEDUE, INTDUE, and ACCRDT to the new values. If SQLCODE ≠ 0, issues ROLLBACK, sets RETCD = `E`, and returns. (`src/sqlrpgle/PAYAPPL.SQLRPGLE:123-136`)
9. **Write payment history:** Executes SQL INSERT into PAYMTPF with PAYID, LOANID, PAYDT, PAYAMT, FEEAM, INTAM, PRIAM. **No SQLCODE check follows this INSERT.** (`src/sqlrpgle/PAYAPPL.SQLRPGLE:139-143`)
10. **Payoff check:** If WKBALANC = 0 after allocation, executes SQL UPDATE on LOANPF to set STATUS = `P`. If that UPDATE fails (SQLCODE ≠ 0), issues ROLLBACK, sets RETCD = `E`, and returns. (`src/sqlrpgle/PAYAPPL.SQLRPGLE:146-157`)
11. **Commit:** Issues `EXEC SQL COMMIT` to finalize the unit of work. Sets RETCD = `0`. (`src/sqlrpgle/PAYAPPL.SQLRPGLE:160-162`)
12. **Termination:** Sets `*INLR = *ON`. (`src/sqlrpgle/PAYAPPL.SQLRPGLE:163`)

---

## Section 5 — External calls

| Called object | Type | When | Purpose |
|---------------|------|------|---------|
| INTCALC | Program (CALLP + EXTPGM) | After loan is confirmed active, before waterfall | Obtain current total accrued interest to use as WKINTDUE in the payment waterfall (`src/sqlrpgle/PAYAPPL.SQLRPGLE:43-46, 81`) |

The prototype for INTCALC is declared at `src/sqlrpgle/PAYAPPL.SQLRPGLE:43-46` with `EXTPGM('INTCALC')`. The `CALLP` at line 81 is therefore a prototyped external program call, not a bound procedure call. Parameters: LOANID (Packed 10,0 CONST), PAYDT as CALCDATE (Char 10 CONST), ACCRUED (Packed 15,2 output).

---

## Section 6 — Database operations

### 6.1 Embedded SQL (for SQLRPGLE)

| Statement | Target | Parameterization | Commitment control |
|-----------|--------|------------------|--------------------|
| SELECT … INTO | LOANPF | Fully parameterized (`:HV_LOANID`) | Within the unit of work (EXEC SQL COMMIT at line 160) |
| UPDATE | LOANPF (balance, fees, interest, accrual date) | Fully parameterized | Within the unit of work |
| INSERT | PAYMTPF | Fully parameterized | Within the unit of work; **SQLCODE unchecked after this INSERT** |
| UPDATE | LOANPF (STATUS = 'P') | Fully parameterized | Within the unit of work |
| ROLLBACK | — | — | Issued on UPDATE failure (lines 132, 153) |
| COMMIT | — | — | Issued on success (line 160) |

All SQL statements use properly declared host variables. No dynamic SQL and no string concatenation. No SQL injection risk.

**Unchecked INSERT:** The INSERT into PAYMTPF at lines 139–143 is not followed by a SQLCODE check. A failure of this INSERT (e.g., duplicate PAYID, constraint violation, storage error) would not be detected before the program proceeds to the payoff check and COMMIT. The loan balance update (line 123-136) has already succeeded and been neither committed nor rolled back at this point. The payment amount would be applied to the loan but the history record would silently not be written. Risk analysis: see Section 10.3.

### 6.2 Native record-level access (for RPG/RPGLE)

Not applicable — all database access is via embedded SQL.

---

## Section 7 — Dependencies

### 7.1 Compile-time

- LOANPF — SQL table; field definitions (BALANC, FEEDUE, INTDUE, STATUS, ACCRDT) used as SQL column names. (`src/dds/LOANPF.PF`)
- PAYMTPF — SQL table; column names (PAYID, LOANID, PAYDT, PAYAMT, FEEAM, INTAM, PRIAM) used in INSERT. (`src/dds/PAYMTPF.PF`)
- INTCALC prototype (`EXTPGM`) — resolved at bind time or program call time.

### 7.2 Bind-time

None identifiable — no service programs or binding directories declared beyond the INTCALC EXTPGM prototype.

### 7.3 Run-time

- INTCALC — external program; must exist in the job library list. (`src/sqlrpgle/INTCALC.SQLRPGLE`)
- LOANPF — must exist in the job library list.
- PAYMTPF — must exist in the job library list.
- SQL runtime environment — required for embedded SQL execution.
- Commitment control must be active or established by PAYAPPL itself: the program issues both ROLLBACK and COMMIT, implying it manages its own unit of work. Whether the job's commitment-control setting or a caller establishes the initial boundary is UNKNOWN.
- PAYID — supplied by the caller (MAINMENU passes `&PAYID` at `src/cl/MAINMENU.CLLE:54`). PAYMTPF has a UNIQUE key on PAYID; the caller must supply a unique value. (`src/dds/PAYMTPF.PF:8`)

---

## Section 8 — Financial-domain interpretation

**Confirmed behavior**

1. **Payment waterfall (fees → accrued interest → principal):** The allocation sequence is explicitly documented in the source header comment (`src/sqlrpgle/PAYAPPL.SQLRPGLE:5-8`) and implemented in Steps 1–3 of the business logic. This is a CONFIRMED allocation rule for the FINOVA synthetic application.

2. **Interest refresh before allocation:** INTCALC is called with the payment date as the calculation date, and its result overwrites WKINTDUE. The interest due used in the waterfall therefore reflects interest accrued up to and including the payment date, not the previously stored INTDUE value. (`src/sqlrpgle/PAYAPPL.SQLRPGLE:81-84`)

3. **Payoff detection:** When WKBALANC = 0 after principal allocation, STATUS is set to `P` in LOANPF. (`src/sqlrpgle/PAYAPPL.SQLRPGLE:146-150`)

4. **Atomic unit of work:** The program issues EXEC SQL ROLLBACK on failures after the loan UPDATE, and EXEC SQL COMMIT on success, demonstrating that it manages a single unit of work covering the LOANPF UPDATE, PAYMTPF INSERT, and optional STATUS UPDATE.

5. **Payment capped at principal balance:** Step 3 caps principal allocation at the current WKBALANC, so a payment amount in excess of the outstanding balance does not reduce WKBALANC below zero. (`src/sqlrpgle/PAYAPPL.SQLRPGLE:114-116`)

**Financial interpretation**

This program implements the core payment-processing logic for loan accounts: it refreshes interest due, applies the payment in a defined priority order, updates the loan's outstanding balances, records the payment in history, and transitions the loan to paid-off status when appropriate.

The payment waterfall (fees → interest → principal) is a confirmed application-level business rule. It is reported as CONFIRMED, not as a modernization candidate.

**Evidence**

- `src/sqlrpgle/PAYAPPL.SQLRPGLE:5-8` — header comment states the allocation order
- `src/sqlrpgle/PAYAPPL.SQLRPGLE:89-120` — waterfall implementation
- `src/sqlrpgle/PAYAPPL.SQLRPGLE:81-84` — INTCALC call and WKINTDUE overwrite
- `src/sqlrpgle/PAYAPPL.SQLRPGLE:146-157` — payoff status transition
- `src/sqlrpgle/PAYAPPL.SQLRPGLE:160` — COMMIT

**Unknowns**

- **Overpayment disposition:** If PAYAMT exceeds FEEDUE + INTDUE + BALANC, the principal allocation is capped at WKBALANC (`src/sqlrpgle/PAYAPPL.SQLRPGLE:114-116`). The residual amount (PAYAMT - FEEAM - INTAM - PRIAM) is not allocated anywhere and is not persisted. Whether the application caller is expected to detect and handle this surplus, or whether the surplus is considered a non-event, is UNKNOWN from this source. This is observed behavior with UNKNOWN business intent.
- Commitment control initialization: the program issues COMMIT and ROLLBACK but does not explicitly start a unit of work. Whether `STRCMTCTL` or an equivalent is called by a parent process is UNKNOWN.

**Validation needed**

- What is the required business behavior when a payment amount exceeds the total outstanding obligation (fees + interest + principal)?
- Who establishes the commitment control boundary for PAYAPPL — the program itself, MAINMENU, a CL wrapper, or the job description?

---

## Section 9 — Modernization opportunities

**Section 9 governing principles:** Findings primarily concern the primary source. Confirmed financial business rules (payment waterfall, payoff behavior) are facts, not findings. UNKNOWN business intent (overpayment) is placed in Section 10.4 without a priority.

`[HIGH] Unchecked INSERT into PAYMTPF — add SQLCODE/SQLSTATE check after the INSERT at line 143, with ROLLBACK and error return on failure — [IBM i requirement: NOT APPLICABLE]`
Benefit: correctness and financial-integrity risk. If the INSERT fails silently, the loan balance is updated and committed but the payment history record is not written. This creates a confirmed potential inconsistency between LOANPF balances and PAYMTPF history that could result in undetected failure to persist payment history. Evidence: `src/sqlrpgle/PAYAPPL.SQLRPGLE:139-143` (INSERT) followed immediately by `src/sqlrpgle/PAYAPPL.SQLRPGLE:146` (payoff check) with no intervening SQLCODE check.

`[LOW] Fixed-format RPGLE mixed with /free block — migrate entire source to fully free-form RPGLE — [IBM i requirement: NOT APPLICABLE]`
Benefit: consistent style, improved tooling, easier maintenance.

`[LOW] PLIST/PARM parameter declaration — replace with a procedure prototype using EXTPGM for type-safe parameter passing — [IBM i requirement: NOT APPLICABLE]`
Benefit: compile-time type checking.

`VERIFY — business intent required` — Overpayment residual: when PAYAMT exceeds total obligations, the surplus amount is absorbed without record or return to the caller. Business intent is UNKNOWN. Placed in Section 10.4.

`VERIFY — execution context required` — Commitment control initialization: the program issues COMMIT/ROLLBACK but the unit-of-work establishment point cannot be determined from this source alone. See Section 10.4.

---

## Section 10 — Risks and open questions

### 10.1 Side effects observed

- `UPDATE LOANPF` — updates BALANC, FEEDUE, INTDUE, ACCRDT. (`src/sqlrpgle/PAYAPPL.SQLRPGLE:123-129`)
- `INSERT PAYMTPF` — writes a payment history record. (`src/sqlrpgle/PAYAPPL.SQLRPGLE:139-143`)
- `UPDATE LOANPF STATUS = 'P'` — conditionally transitions loan to paid-off status. (`src/sqlrpgle/PAYAPPL.SQLRPGLE:147-150`)
- `EXEC SQL COMMIT` — commits the unit of work on success. (`src/sqlrpgle/PAYAPPL.SQLRPGLE:160`)
- `EXEC SQL ROLLBACK` — rolled back on UPDATE failure. (`src/sqlrpgle/PAYAPPL.SQLRPGLE:132, 153`)
- External call to INTCALC — INTCALC performs a read-only SELECT; no writes occur within INTCALC itself.

### 10.2 Error and recovery behavior

- SQLCODE checked after SELECT, after loan UPDATE, and after payoff STATUS UPDATE. (`src/sqlrpgle/PAYAPPL.SQLRPGLE:68, 131, 151`)
- ROLLBACK issued on each detected SQL UPDATE failure. (`src/sqlrpgle/PAYAPPL.SQLRPGLE:132, 153`)
- **No SQLCODE check after INSERT into PAYMTPF.** A failed INSERT is not detected; processing continues to the payoff check and COMMIT. (`src/sqlrpgle/PAYAPPL.SQLRPGLE:139-143`)
- RETCD = `E` returned to caller on SQL errors; RETCD = `S` returned for inactive-loan condition.
- No `MONITOR/ON-ERROR` blocks. No INFDS/INFSR.

### 10.3 Risks

- **Potential inconsistency:** The INSERT into PAYMTPF is not checked for success. If it fails (duplicate PAYID, storage constraint, or other SQL error), the loan balance in LOANPF will be updated and committed while no corresponding PAYMTPF record exists. This would result in a balance change without a matching payment-history entry. Whether this is a known limitation, an intentional design choice, or an oversight cannot be established from the source alone. The risk is real and auditable: the caller (MAINMENU) supplies PAYID, and PAYMTPF has a UNIQUE key constraint on PAYID (`src/dds/PAYMTPF.PF:8`), meaning a duplicate PAYID submission would silently fail to record the history.
- **Potential risk:** Overpayment — if PAYAMT exceeds total outstanding obligations, the excess is silently discarded. The caller receives RETCD = `0` with no indication that not all of PAYAMT was applied. Whether the excess should be returned, tracked, or refunded is UNKNOWN.
- **Potential risk:** Commitment control boundary: the program issues COMMIT and ROLLBACK but does not call `STRCMTCTL`. If commitment control is not already active when PAYAPPL runs, these SQL statements may have no effect on native-I/O operations in the same activation group.

### 10.4 Open questions

- Should SQLCODE be checked after the INSERT into PAYMTPF? If the INSERT fails, should the entire unit of work be rolled back? (`VERIFY — business intent required`)
- What is the required behavior when PAYAMT exceeds the total outstanding balance (fees + interest + principal)? Should the surplus be returned to the caller, recorded, or ignored? (`UNKNOWN — business intent required`)
- Who establishes the commitment control boundary before PAYAPPL is called? (`UNKNOWN — execution context required`)
- PAYMTPF has no referential integrity constraint to LOANPF (`src/dds/PAYMTPF.PF:3-6`). Is this intentional? What prevents orphaned payment records?
- PAYID is supplied by the caller and must be unique (PAYMTPF UNIQUE key on PAYID). How is the caller expected to generate or guarantee uniqueness?
- IBM i compatibility for free-form RPG migration: `VERIFY` — confirm compiler PTF level in target environment.
