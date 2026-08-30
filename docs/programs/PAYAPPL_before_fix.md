# Program: PAYAPPL

**Source:** `src/sqlrpgle/PAYAPPL.SQLRPGLE`
**Program type:** SQLRPGLE (ILE RPG with embedded SQL, fixed-format D/C specs + `/free` calculation block)
**Last analyzed:** 2025-01-30

---

## Section 1 — Purpose

Apply a payment against an active loan by allocating the payment amount across
outstanding fees, accrued interest, and principal in that order, updating the
loan master record, and writing a permanent payment-history record.

---

## Section 2 — Files used

| File | Type | Access | Notes |
|------|------|--------|-------|
| `LOANPF` | PF | Input + Update | Keyed by `LOANID`; read once for current balances, updated twice (balances and optionally status); subject to commitment control (COMMIT / ROLLBACK observed) |
| `PAYMTPF` | PF | Output | Row inserted once per successful payment; keyed by `PAYID`; no auto-generation of `PAYID` — caller supplies the key value |

Sources: [`src/dds/LOANPF.PF:8-25`](src/dds/LOANPF.PF), [`src/dds/PAYMTPF.PF:9-18`](src/dds/PAYMTPF.PF)

---

## Section 3 — Parameters

| Name | Direction | Type | Length | Meaning |
|------|-----------|------|--------|---------|
| `PAYID` | IN | Packed decimal | 10,0 | Caller-supplied payment identifier; used as primary key in `PAYMTPF` |
| `LOANID` | IN | Packed decimal | 10,0 | Identifies the target loan in `LOANPF` |
| `PAYAMT` | IN | Packed decimal | 15,2 | Total gross payment amount to be applied |
| `PAYDT` | IN | Character | 10 (ISO `YYYY-MM-DD`) | Payment date; used as the `ACCRDT` update value and as the `PAYDT` column value in `PAYMTPF` |
| `RETCD` | OUT | Character | 1 | Return code: `'0'` = success, `'E'` = SQL error, `'S'` = loan not in active status |

Source: [`src/sqlrpgle/PAYAPPL.SQLRPGLE:42-47`](src/sqlrpgle/PAYAPPL.SQLRPGLE)

Direction determined by declaration and usage: `PAYID`, `LOANID`, `PAYAMT`, `PAYDT` are read but never modified by the program; `RETCD` is set unconditionally before every `RETURN`.

---

## Section 4 — Business logic

1. **Initialize return code.** Sets `RETCD = '0'` and copies input parameters into SQL host variables (`HV_LOANID`, `HV_PAYID`, `HV_PAYDT`).
   Source: [`src/sqlrpgle/PAYAPPL.SQLRPGLE:50-53`](src/sqlrpgle/PAYAPPL.SQLRPGLE)

2. **Read current loan state.** Issues a `SELECT` against `LOANPF` to retrieve `BALANC` (principal balance), `FEEDUE` (fees due), `INTDUE` (interest due), and `STATUS` for the requested `LOANID`.
   Source: [`src/sqlrpgle/PAYAPPL.SQLRPGLE:56-60`](src/sqlrpgle/PAYAPPL.SQLRPGLE)

3. **Abort on SQL error.** If `SQLCODE <> 0` (loan row not found or database error), sets `RETCD = 'E'`, sets `*INLR = *ON`, and returns immediately — no database modifications occur.
   Source: [`src/sqlrpgle/PAYAPPL.SQLRPGLE:62-66`](src/sqlrpgle/PAYAPPL.SQLRPGLE)

4. **Abort on inactive loan.** If `STATUS <> 'A'` (not Active), sets `RETCD = 'S'` and returns without modifying any data.
   Source: [`src/sqlrpgle/PAYAPPL.SQLRPGLE:68-72`](src/sqlrpgle/PAYAPPL.SQLRPGLE)

5. **Obtain freshly accrued interest.** Calls external program `INTCALC` passing `LOANID` and `PAYDT`, receiving back `ACCRUED` — the total outstanding interest (prior `INTDUE` plus newly accrued interest through `PAYDT`). Overwrites `WKINTDUE` with this fresh value, replacing whatever `INTDUE` was stored in `LOANPF`.
   Source: [`src/sqlrpgle/PAYAPPL.SQLRPGLE:75-78`](src/sqlrpgle/PAYAPPL.SQLRPGLE)

6. **Open transaction scope.** Issues `SET TRANSACTION ISOLATION LEVEL READ COMMITTED` followed by `EXEC SQL COMMIT`. The purpose of the preliminary `COMMIT` is to start a clean transaction boundary before the multi-step update; any prior uncommitted work on the connection is committed at this point.
   Source: [`src/sqlrpgle/PAYAPPL.SQLRPGLE:81-83`](src/sqlrpgle/PAYAPPL.SQLRPGLE)

7. **Allocate payment — Step 1 (Fees).** Computes the fee portion (`FEEAM`): if `REMAIN >= WKFEEDUE`, fees are fully satisfied and `WKFEEDUE` becomes zero; otherwise `REMAIN` is fully consumed by fees and `WKFEEDUE` is reduced proportionally.
   Source: [`src/sqlrpgle/PAYAPPL.SQLRPGLE:91-99`](src/sqlrpgle/PAYAPPL.SQLRPGLE)

8. **Allocate payment — Step 2 (Interest).** Computes the interest portion (`INTAM`) from the post-fee remainder using the same partial/full logic against the refreshed `WKINTDUE`.
   Source: [`src/sqlrpgle/PAYAPPL.SQLRPGLE:102-110`](src/sqlrpgle/PAYAPPL.SQLRPGLE)

9. **Allocate payment — Step 3 (Principal).** Computes the principal portion (`PRIAM`) from the post-interest remainder. If the remainder exceeds `WKBALANC`, `PRIAM` is capped at `WKBALANC` (prevents the balance from going negative); otherwise `WKBALANC` is reduced by `REMAIN`.
   Source: [`src/sqlrpgle/PAYAPPL.SQLRPGLE:113-119`](src/sqlrpgle/PAYAPPL.SQLRPGLE)

10. **Update loan master balances.** Issues `UPDATE LOANPF` setting `BALANC`, `FEEDUE`, `INTDUE` to their post-allocation values and `ACCRDT` to `PAYDT` (recording the payment date as the new last-accrual date). If `SQLCODE <> 0`, issues `ROLLBACK`, sets `RETCD = 'E'`, and returns.
    Source: [`src/sqlrpgle/PAYAPPL.SQLRPGLE:122-135`](src/sqlrpgle/PAYAPPL.SQLRPGLE)

11. **Write payment history.** Inserts one row into `PAYMTPF` recording `PAYID`, `LOANID`, `PAYDT`, `PAYAMT`, `FEEAM`, `INTAM`, and `PRIAM`. No `SQLCODE` check follows this `INSERT` (see Section 10.2 for risk).
    Source: [`src/sqlrpgle/PAYAPPL.SQLRPGLE:138-142`](src/sqlrpgle/PAYAPPL.SQLRPGLE)

12. **Commit the main transaction.** Issues `EXEC SQL COMMIT` to make the `UPDATE LOANPF` and `INSERT INTO PAYMTPF` permanent.
    Source: [`src/sqlrpgle/PAYAPPL.SQLRPGLE:145`](src/sqlrpgle/PAYAPPL.SQLRPGLE)

13. **Close loan if fully paid.** If the post-allocation `WKBALANC = 0`, issues a second `UPDATE LOANPF` to set `STATUS = 'P'`. On success (`SQLCODE = 0`) this update is committed; on failure it is rolled back. The loan-closure status change is handled in its own discrete commit/rollback.
    Source: [`src/sqlrpgle/PAYAPPL.SQLRPGLE:147-157`](src/sqlrpgle/PAYAPPL.SQLRPGLE)

14. **Return success.** Sets `RETCD = '0'`, `*INLR = *ON`, and returns.
    Source: [`src/sqlrpgle/PAYAPPL.SQLRPGLE:159-160`](src/sqlrpgle/PAYAPPL.SQLRPGLE)

---

## Section 5 — External calls

| Called object | Type | When | Purpose |
|---------------|------|------|---------|
| `INTCALC` | UNKNOWN — see note | After loan status validated; before transaction begins | Calculate total accrued interest through `PAYDT`; result overwrites `WKINTDUE` |

**Note on `INTCALC` call type:** The call is expressed as `CALLP INTCALC(LOANID : PAYDT : ACCRUED)` at [`src/sqlrpgle/PAYAPPL.SQLRPGLE:75`](src/sqlrpgle/PAYAPPL.SQLRPGLE). No prototype definition (`D ... PR`) with `EXTPGM` or `EXTPROC` keyword is visible in `PAYAPPL.SQLRPGLE` itself. The companion source `src/sqlrpgle/INTCALC.SQLRPGLE` exists with a matching `*ENTRY PLIST` interface (3 parameters: `LOANID 10P 0`, `CALCDATE 10A`, `ACCRUED 15P 2`). Whether `INTCALC` is bound as a program (`EXTPGM`) or as a bound procedure (`EXTPROC`) **cannot be determined from these sources alone**. See Section 10.4, open question OQ-1.

---

## Section 6 — Database operations

### 6.1 Embedded SQL

| # | Statement | Target | Host variables | Inside transaction | Notes |
|---|-----------|--------|----------------|--------------------|-------|
| 1 | `SELECT … INTO` | `LOANPF` | `:HV_LOANID` (parameterized) | No — precedes `SET TRANSACTION` | Retrieves `BALANC`, `FEEDUE`, `INTDUE`, `STATUS`; `SQLCODE` checked immediately |
| 2 | `SET TRANSACTION ISOLATION LEVEL READ COMMITTED` | n/a | None | Establishes scope | Isolation level set before DML updates |
| 3 | `COMMIT` (preliminary) | n/a | None | Closes any prior scope | Issued before waterfall DML begins |
| 4 | `UPDATE LOANPF` (balances) | `LOANPF` | `:WKBALANC`, `:WKFEEDUE`, `:WKINTDUE`, `:HV_PAYDT`, `:HV_LOANID` (all parameterized) | Yes — inside transaction scope | On `SQLCODE <> 0`: `ROLLBACK` + `RETCD = 'E'` + return |
| 5 | `INSERT INTO PAYMTPF` | `PAYMTPF` | `:HV_PAYID`, `:HV_LOANID`, `:HV_PAYDT`, `:PAYAMT`, `:FEEAM`, `:INTAM`, `:PRIAM` (all parameterized) | Yes — inside transaction scope | **`SQLCODE` not checked** after this statement (see Section 10.2) |
| 6 | `COMMIT` (main) | n/a | None | Commits statements 4 and 5 | Issued after `INSERT INTO PAYMTPF` |
| 7 | `UPDATE LOANPF` (status) | `LOANPF` | `:HV_LOANID` (parameterized) | Yes — new commit scope | Sets `STATUS = 'P'`; only executed when `WKBALANC = 0` |
| 8 | `COMMIT` or `ROLLBACK` (closure) | n/a | None | Closes status-update scope | `COMMIT` if `SQLCODE = 0`; `ROLLBACK` otherwise |

All SQL parameters are passed via host variables. No string concatenation in any SQL statement. No dynamic SQL. No SQL injection risk identified.

### 6.2 Native record-level access

Not applicable — all database I/O is via embedded SQL; no native RPG file operations (READ, CHAIN, WRITE, UPDATE, DELETE) are used.

---

## Section 7 — Dependencies

### 7.1 Compile-time

- No `/COPY` or `/INCLUDE` members referenced in the source.
- No externally described file (F-spec) declarations — all file access is through embedded SQL; the Db2 for i SQL pre-compiler resolves `LOANPF` and `PAYMTPF` column metadata at pre-compile time.
- `LOANPF` columns accessed: `BALANC`, `FEEDUE`, `INTDUE`, `STATUS`, `ACCRDT` — definitions in [`src/dds/LOANPF.PF`](src/dds/LOANPF.PF).
- `PAYMTPF` columns accessed: `PAYID`, `LOANID`, `PAYDT`, `PAYAMT`, `FEEAM`, `INTAM`, `PRIAM` — definitions in [`src/dds/PAYMTPF.PF`](src/dds/PAYMTPF.PF).

### 7.2 Bind-time

- `H DFTACTGRP(*YES)` ([`src/sqlrpgle/PAYAPPL.SQLRPGLE:15`](src/sqlrpgle/PAYAPPL.SQLRPGLE)) — program runs in the default activation group. This means it cannot use ILE service programs that require a named activation group, and commitment-control scope is tied to the default activation group boundary.
- No binding directory or service program references found in the source.

### 7.3 Run-time

- **`INTCALC`** — called program or bound procedure (classification: UNKNOWN; see Section 10.4, OQ-1). Must be present on the library list or as a bound module at run time. Source evidence: [`src/sqlrpgle/INTCALC.SQLRPGLE`](src/sqlrpgle/INTCALC.SQLRPGLE).
- **`LOANPF`** — physical file; must be on the job's library list.
- **`PAYMTPF`** — physical file; must be on the job's library list.
- No data areas, data queues, or environment-variable dependencies observed.
- Library-list assumption: both physical files and `INTCALC` are resolved via the job's library list at run time. No explicit library qualification in any SQL statement or call.

---

## Section 8 — Financial-domain interpretation

### 8.1 Payment waterfall (allocation order)

**Confirmed behavior:**
The program applies the payment amount in the following strict order: (1) fees, (2) accrued interest, (3) principal. Each tier is fully satisfied before any remainder flows to the next tier. The principal reduction is capped at the current `BALANC` — the balance cannot go below zero.

**Financial interpretation:**
This is a payment waterfall allocation pattern common in consumer-lending systems. The specific order — fees first, then interest, then principal — is an institution-defined policy. The source header comment at [`src/sqlrpgle/PAYAPPL.SQLRPGLE:4-7`](src/sqlrpgle/PAYAPPL.SQLRPGLE) explicitly labels this order.

**Evidence:**
- Fee allocation: [`src/sqlrpgle/PAYAPPL.SQLRPGLE:91-99`](src/sqlrpgle/PAYAPPL.SQLRPGLE) — `FEEAM` capped at `WKFEEDUE`; `REMAIN` reduced.
- Interest allocation: [`src/sqlrpgle/PAYAPPL.SQLRPGLE:102-110`](src/sqlrpgle/PAYAPPL.SQLRPGLE) — `INTAM` capped at `WKINTDUE`; `REMAIN` further reduced.
- Principal allocation: [`src/sqlrpgle/PAYAPPL.SQLRPGLE:113-119`](src/sqlrpgle/PAYAPPL.SQLRPGLE) — `PRIAM` capped at `WKBALANC`.

**Unknowns:**
- Whether taxes, insurance, penalties, or any other obligation categories exist in this product and whether they participate in the waterfall is UNKNOWN from this source.
- Whether `FEEDUE` represents a single aggregated fee bucket or multiple fee types collapsed into one field cannot be determined from `PAYAPPL` alone; `LOANPF` defines a single `FEEDUE` column ([`src/dds/LOANPF.PF:23`](src/dds/LOANPF.PF)).
- What happens when `PAYAMT` exceeds the sum of all three obligations (overpayment) is UNKNOWN — the current code would produce `PRIAM = WKBALANC` and the excess `REMAIN` is silently discarded (not refunded, not stored). This is a financial correctness risk (see Section 10.3, Risk R-1).

**Validation needed:**
- Confirm the prescribed waterfall order with the product owner for each loan product type.
- Confirm whether any loan product requires a different allocation sequence.
- Confirm the intended treatment of overpayment amounts.

---

### 8.2 Interest accrual refresh at payment time

**Confirmed behavior:**
Before allocation begins, the program calls `INTCALC` to compute interest accrued through `PAYDT`, and unconditionally replaces `WKINTDUE` with the returned value. The stored `INTDUE` in `LOANPF` is overwritten in the subsequent `UPDATE` with this fresh calculation.

**Financial interpretation:**
The pattern ensures that interest is calculated on an as-of-payment-date basis rather than relying on a previously stored accrual snapshot. This is consistent with a system where periodic batch accrual and intraday payment application must stay synchronized.

**Evidence:** [`src/sqlrpgle/PAYAPPL.SQLRPGLE:75-78`](src/sqlrpgle/PAYAPPL.SQLRPGLE); `INTCALC` interface from [`src/sqlrpgle/INTCALC.SQLRPGLE:32-35`](src/sqlrpgle/INTCALC.SQLRPGLE).

**INTCALC calculation (confirmed from companion source):**
`new_interest = BALANC × (INTRAT / 365) × days_since_ACCRDT`
Total returned = prior `INTDUE` + `new_interest`
Day-count basis: Actual/365 (stated in source header [`src/sqlrpgle/INTCALC.SQLRPGLE:5`](src/sqlrpgle/INTCALC.SQLRPGLE) and implemented at [`src/sqlrpgle/INTCALC.SQLRPGLE:87`](src/sqlrpgle/INTCALC.SQLRPGLE)).
Rate encoding: `INTRAT` is stored as a decimal fraction (`0.1200` = 12.00%) per [`src/dds/LOANPF.PF:13-14`](src/dds/LOANPF.PF).

**Unknowns:**
- Intermediate rounding: `WKBALANC * (WKINTRAT / 365) * WKDAYS` — the order of operations and intermediate precision are determined by the RPG compiler's packed-decimal arithmetic rules. No explicit `%DEC` rounding or `ROUND` half-up instruction is observable. Whether banker's rounding or truncation applies at each intermediate step is UNKNOWN without testing.
- Whether `INTRAT` can be variable/floating-rate or is always fixed for the life of the loan is UNKNOWN from these sources.

**Validation needed:**
- Confirm the intended rounding convention (truncate vs. half-up) for the daily interest calculation.
- Confirm whether `INTCALC` is expected to be called once per payment or whether double-calling within a single transaction is possible and safe (idempotency).

---

### 8.3 Loan closure on full payoff

**Confirmed behavior:**
After the main commit, if the post-allocation principal balance (`WKBALANC`) equals zero, the program issues a second `UPDATE LOANPF` to set `STATUS = 'P'` (Paid) and commits or rolls back that update independently.

**Financial interpretation:**
Automatic status transition from Active to Paid upon principal balance reaching zero. The status codes `A`, `P`, and `D` are defined in [`src/dds/LOANPF.PF:21`](src/dds/LOANPF.PF).

**Unknowns:**
- Whether `WKBALANC = 0` with nonzero residual `WKFEEDUE` or `WKINTDUE` should still trigger `STATUS = 'P'` is UNKNOWN. The code checks only `WKBALANC`. If fees or interest remain unpaid after the principal is paid off (which can occur because `WKBALANC` is only reduced in Step 3 while `WKFEEDUE`/`WKINTDUE` could still carry balances from partial payments), the loan would be marked Paid while obligations remain outstanding. This is a financial correctness risk (see Section 10.3, Risk R-2).

**Validation needed:**
- Confirm whether closure should require `WKBALANC = 0 AND WKFEEDUE = 0 AND WKINTDUE = 0`.

---

## Section 9 — Modernization opportunities

- `[HIGH]` **Unchecked INSERT into PAYMTPF** — The `INSERT INTO PAYMTPF` at [`src/sqlrpgle/PAYAPPL.SQLRPGLE:138-142`](src/sqlrpgle/PAYAPPL.SQLRPGLE) has no `SQLCODE` check. A duplicate `PAYID`, a constraint violation, or a storage error would silently fail: the loan balances would already be committed (the main `COMMIT` follows unconditionally at line 145) while the payment history record may not exist. Recommendation: add an `IF SQLCODE <> 0` block after the `INSERT` that issues `ROLLBACK` and returns `RETCD = 'E'`, symmetric with the `UPDATE` error handling. — [IBM i requirement: none; standard SQLRPGLE practice]

- `[HIGH]` **`DFTACTGRP(*YES)` limits commitment-control isolation** — Running in the default activation group means this program shares commitment-control scope with all other `DFTACTGRP` programs in the job. A `COMMIT` or `ROLLBACK` issued here affects all uncommitted work in that shared scope. Recommendation: rebuild with `DFTACTGRP(*NO)` and a named activation group to isolate transaction boundaries. Source: [`src/sqlrpgle/PAYAPPL.SQLRPGLE:15`](src/sqlrpgle/PAYAPPL.SQLRPGLE). — [IBM i requirement: VERIFY — confirm activation group strategy with platform owner]

- `[MEDIUM]` **Overpayment not handled** — When `PAYAMT` exceeds the sum of `WKFEEDUE + WKINTDUE + WKBALANC`, the excess `REMAIN` is silently discarded. Recommendation: after Step 3, check if `REMAIN > 0` and either return an appropriate code, store the overpayment in a suspense field, or reject the payment depending on business policy. — [IBM i requirement: none]

- `[MEDIUM]` **`INTCALC` called outside transaction scope** — `CALLP INTCALC` executes before `SET TRANSACTION` and the preliminary `COMMIT` ([`src/sqlrpgle/PAYAPPL.SQLRPGLE:75`](src/sqlrpgle/PAYAPPL.SQLRPGLE) vs. lines 81-83). If `INTCALC` itself issues SQL, its reads are not protected by the same transaction isolation. Recommendation: clarify and document the intended transactional contract of `INTCALC`, or move the call inside the transaction boundary. — [IBM i requirement: VERIFY]

- `[MEDIUM]` **Replace legacy `*ENTRY PLIST/PARM` with a typed prototype** — The `*ENTRY` parameter list ([`src/sqlrpgle/PAYAPPL.SQLRPGLE:42-47`](src/sqlrpgle/PAYAPPL.SQLRPGLE)) provides no compiler type checking at call sites. Recommendation: add a separate prototype copybook using `EXTPGM` so that callers can have parameter types verified at compile time. This does not change runtime behavior but eliminates a class of parameter-mismatch defects. — [IBM i requirement: VERIFY — ILE RPG with prototype support]

- `[LOW]` **Mixed fixed-format D-specs and `/free` C-specs** — Declarations use fixed-format D-specs while calculations use `/free`. Recommendation: migrate entirely to fully-free RPG (`**FREE` header, `DCL-S`, `DCL-PR`, `DCL-PI`) for uniform, modern formatting that is easier to read and maintain. — [IBM i requirement: VERIFY — fully-free RPG requires IBM i 7.1 or later with appropriate RPG compiler PTF; confirm with platform owner]

- `[LOW]` **Preliminary `COMMIT` semantics undocumented** — The `EXEC SQL COMMIT` at line 83 before DML begins will commit any prior uncommitted work in the default activation group's transaction scope. This side effect is not documented inline. Recommendation: add a comment explaining the intent (flush prior work before starting the payment transaction) and verify whether this is the desired behavior given the `DFTACTGRP` risk above. — [IBM i requirement: none]

---

## Section 10 — Risks and open questions

### 10.1 Side effects observed

- **`LOANPF` balance update** — `BALANC`, `FEEDUE`, `INTDUE`, and `ACCRDT` are updated for the matching `LOANID` row. Source: [`src/sqlrpgle/PAYAPPL.SQLRPGLE:122-128`](src/sqlrpgle/PAYAPPL.SQLRPGLE).
- **`PAYMTPF` row insertion** — One payment-history record is created per successful payment call. Source: [`src/sqlrpgle/PAYAPPL.SQLRPGLE:138-142`](src/sqlrpgle/PAYAPPL.SQLRPGLE).
- **`LOANPF` status update** — `STATUS` is set to `'P'` (Paid) if principal balance reaches zero. Source: [`src/sqlrpgle/PAYAPPL.SQLRPGLE:148-151`](src/sqlrpgle/PAYAPPL.SQLRPGLE).
- **Three commit boundaries** — The program issues up to three SQL `COMMIT` statements (preliminary, main, closure) and up to two `ROLLBACK` statements. All occur in the default activation group's commitment scope, affecting any other uncommitted work in that scope.
- **`ACCRDT` reset** — `LOANPF.ACCRDT` is updated to `PAYDT`, which `INTCALC` uses as the "last accrual date" for future interest calculations. This has downstream financial impact on all subsequent accrual calculations for this loan.

### 10.2 Error and recovery behavior

| Failure point | Detection mechanism | Recovery action |
|---------------|--------------------|-----------------| 
| `SELECT FROM LOANPF` fails | `SQLCODE <> 0` | `RETCD = 'E'`; `*INLR = *ON`; return — no DB modifications |
| `STATUS <> 'A'` | Field comparison | `RETCD = 'S'`; `*INLR = *ON`; return — no DB modifications |
| `INTCALC` call fails | **None observed** | No error check on `CALLP` — if `INTCALC` abends or returns garbage, `WKINTDUE` will be incorrect and the allocation will proceed with a wrong interest amount |
| `UPDATE LOANPF` (balances) fails | `SQLCODE <> 0` | `EXEC SQL ROLLBACK`; `RETCD = 'E'`; return |
| `INSERT INTO PAYMTPF` fails | **None observed** | No `SQLCODE` check; execution continues to the main `COMMIT`; loan balances are committed without a corresponding history record |
| `COMMIT` (main) fails | **None observed** | No check after `EXEC SQL COMMIT` at line 145 |
| `UPDATE LOANPF` (closure) fails | `SQLCODE <> 0` | `EXEC SQL ROLLBACK` (rolls back only the closure update); function returns `RETCD = '0'` regardless |

**Absent error handling risks are marked HIGH in Section 9.**

### 10.3 Risks

| ID | Risk | Severity | Evidence |
|----|------|----------|----------|
| R-1 | **Overpayment silent discard** — If `PAYAMT > WKFEEDUE + WKINTDUE + WKBALANC`, the excess is not stored, not refunded, and not flagged. Loan closes as fully paid but `PAYAMT` recorded in `PAYMTPF` will exceed the sum of `FEEAM + INTAM + PRIAM`. | HIGH | [`src/sqlrpgle/PAYAPPL.SQLRPGLE:113-119`](src/sqlrpgle/PAYAPPL.SQLRPGLE) |
| R-2 | **Premature loan closure** — `STATUS = 'P'` is set when `WKBALANC = 0` regardless of whether `WKFEEDUE` or `WKINTDUE` are also zero. A loan with outstanding fees or interest could be incorrectly marked Paid. | HIGH | [`src/sqlrpgle/PAYAPPL.SQLRPGLE:147`](src/sqlrpgle/PAYAPPL.SQLRPGLE); [`src/dds/LOANPF.PF:23-24`](src/dds/LOANPF.PF) |
| R-3 | **Unchecked INSERT** — Payment history can be silently lost if `INSERT INTO PAYMTPF` fails; loan balances are already committed at that point. Financial record is inconsistent. | HIGH | [`src/sqlrpgle/PAYAPPL.SQLRPGLE:138-145`](src/sqlrpgle/PAYAPPL.SQLRPGLE) |
| R-4 | **`INTCALC` error not handled** — No error check after `CALLP INTCALC`. An abend or wrong return value causes the payment to allocate incorrect interest and potentially reduce the loan balance incorrectly. | HIGH | [`src/sqlrpgle/PAYAPPL.SQLRPGLE:75`](src/sqlrpgle/PAYAPPL.SQLRPGLE) |
| R-5 | **`DFTACTGRP(*YES)` shared transaction scope** — `COMMIT`/`ROLLBACK` affects all open cursors and uncommitted statements in the default activation group for the job, not just those of this program. | MEDIUM | [`src/sqlrpgle/PAYAPPL.SQLRPGLE:15`](src/sqlrpgle/PAYAPPL.SQLRPGLE) |
| R-6 | **Caller-supplied `PAYID` uniqueness** — `PAYMTPF` has a `UNIQUE` key on `PAYID` ([`src/dds/PAYMTPF.PF:8`](src/dds/PAYMTPF.PF)). A duplicate `PAYID` passed by the caller will cause the `INSERT` to fail; without an error check (R-3), the payment history is silently omitted. | MEDIUM | [`src/dds/PAYMTPF.PF:6-7`](src/dds/PAYMTPF.PF) |
| R-7 | **No row-level lock before update** — The program reads `LOANPF` with a plain `SELECT` (no `FOR UPDATE` or `WITH RS`), then updates the same row. In a concurrent environment, another process could modify the loan between the read and the update, leading to a lost-update scenario. | MEDIUM | [`src/sqlrpgle/PAYAPPL.SQLRPGLE:56-60`](src/sqlrpgle/PAYAPPL.SQLRPGLE), [`122-128`](src/sqlrpgle/PAYAPPL.SQLRPGLE) |

### 10.4 Open questions

- **OQ-1** — Is `INTCALC` called as an external program (`EXTPGM`) or as a bound ILE procedure (`EXTPROC`)? No prototype declaration for `INTCALC` is present in `PAYAPPL.SQLRPGLE`. The binding type determines activation-group behavior and error propagation. Confirm with the build/binding configuration.
- **OQ-2** — Is journaling active on `LOANPF` and `PAYMTPF`? Commitment control (`COMMIT`/`ROLLBACK`) requires the underlying files to be journaled. The DDS source does not declare journaling attributes and no `STRJRNPF` or `CHGJRN` evidence is available in the analyzed sources.
- **OQ-3** — What is the intended treatment of overpayment (when `PAYAMT` exceeds total obligations)? Should the excess be refused, stored in a suspense field, or refunded?
- **OQ-4** — Should loan closure (`STATUS = 'P'`) require `WKFEEDUE = 0` and `WKINTDUE = 0` in addition to `WKBALANC = 0`?
- **OQ-5** — Is `PAYID` generated by the caller, by a sequence object, or by a separate service? The DDS comment ([`src/dds/PAYMTPF.PF:6`](src/dds/PAYMTPF.PF)) states "no auto-generation" but does not identify the generation mechanism.
- **OQ-6** — What is the fully-free RPG compiler PTF level available in this environment? Needed to assess viability of the fully-free RPG modernization recommendation (Section 9).
- **OQ-7** — Is `INTCALC` expected to be called concurrently by multiple payment jobs for the same loan? If so, is there a risk of double-accrual between the `SELECT` in `INTCALC` and the `ACCRDT` update in `PAYAPPL`?
- **OQ-8** — What is the intended rounding convention (truncate, half-up, banker's rounding) for the daily interest calculation performed in `INTCALC`? This affects the monetary accuracy of the `INTAM` allocation.
