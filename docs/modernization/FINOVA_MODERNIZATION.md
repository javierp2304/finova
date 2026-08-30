# FINOVA Modernization Report: FINOVA

**Scope:** Seven primary programs — CUSTMNT.RPGLE, LOANMST.RPGLE,
INTCALC.SQLRPGLE, PAYAPPL.SQLRPGLE, STMTGEN.SQLRPGLE,
MAINMENU.CLLE, BATCHINT.CLLE

**Analyst:** IBM Bob — `modernize-check` skill

**Last generated:** 2026-08-30

**Source files analyzed:** 7 (DDS files read as supporting evidence only)

---

## 1. Executive summary

This audit covers seven programs that together implement the core loan-management
functions of the FINOVA synthetic platform: interactive customer and loan
maintenance (CUSTMNT, LOANMST), daily interest calculation (INTCALC), payment
application with an explicit fees → interest → principal waterfall (PAYAPPL),
monthly statement generation (STMTGEN), the interactive entry menu (MAINMENU),
and the nightly batch interest-accrual driver (BATCHINT). DDS files for CUSTPF,
LOANPF, PAYMTPF, CUSTLF1, and LOANLF1 were read as supporting evidence and are
not themselves audit targets.

Two **HIGH** findings are supported by the evidence. First, STMTGEN concatenates
`FILTERTXT`, a 60-character program parameter supplied by the caller, directly
into a dynamically prepared SQL statement with no evidence of validation,
sanitization, or parameterization of that value; any caller controlling the
contents of `FILTERTXT` can materially alter the executed query. Second,
PAYAPPL executes an `INSERT INTO PAYMTPF` (payment-history record) with no
immediately following SQLCODE check; if this INSERT fails silently, the loan
balance will have already been updated and the payment will not appear in history,
creating a potential inconsistency without a detected error condition.

Five **MEDIUM** findings cover: the nightly BATCHINT batch loop calling INTCALC
per-loan with the result discarded (non-persistence whose intent is UNKNOWN and
which represents an observability risk); globally coupled business logic in
CUSTMNT and LOANMST that makes unit testing difficult; LOANMST's mixed
fixed/free-form structure with legacy PLIST/PARM interfaces limiting modularity;
PAYAPPL exposing its entire payment-allocation waterfall inside a single
monolithic procedure body; and the STMTGEN dynamic-SQL month-filter using
string manipulation that could be replaced with a more reliable SQL date
expression.

Four **LOW** findings address legacy language constructs (numeric indicators,
`MOVEL`/`Z-ADD`, fixed-format mixed with inline `/free` blocks) that reduce
readability without affecting correctness.

The most significant uncertainty in the codebase is transaction scope in
LOANMST: the program calls INTCALC, then writes or updates LOANREC in LOANPF,
but no commitment-control commands appear within the analyzed scope. Whether
atomicity is provided by the caller or the job environment cannot be determined
from the available source. This must be validated with the IBM i platform and
business owners before any transaction-related modernization is undertaken.

---

## 2. Finding counts

### By priority

| Priority | Count |
|----------|-------|
| HIGH     | 2     |
| MEDIUM   | 5     |
| LOW      | 4     |
| **Total**| **11**|

### By change type

| Change type                  | Count |
|------------------------------|-------|
| Technical improvement        | 10    |
| Business-rule change         | 0     |
| Regulatory or compliance     | 1     |

---

## 3. HIGH findings

---

### Finding 1 — STMTGEN: Caller-controlled SQL injection via FILTERTXT

**Priority:** HIGH

**Change type:** Regulatory or compliance change

**IBM i requirement:** [IBM i requirement: NOT APPLICABLE]

**Regulatory basis:** VERIFY

**Evidence:**
- `src/sqlrpgle/STMTGEN.SQLRPGLE:72-73` — FILTERTXT concatenated directly into DYNSTMT
- `src/sqlrpgle/STMTGEN.SQLRPGLE:6` — parameter declaration: `FILTERTXT Char(60)`
- `src/sqlrpgle/STMTGEN.SQLRPGLE:75` — `EXEC SQL PREPARE STMTSTMT FROM :DYNSTMT`
- `src/cl/MAINMENU.CLLE:65-69` — FILTERTXT collected from interactive user input via `SNDUSRMSG` and passed to STMTGEN

#### Current behavior

`STMTGEN` receives `FILTERTXT` (60-character `CHAR`) as a program parameter.
The program builds a dynamic SQL statement in `DYNSTMT` by concatenating
`FILTERTXT` verbatim after the fixed base query and the literal string ` AND `:

```text
DYNSTMT = %TRIMR(DYNBASE) + ' AND ' + %TRIMR(FILTERTXT) +
          ' ORDER BY P.PAYDT';
```

The resulting string is immediately passed to `EXEC SQL PREPARE STMTSTMT FROM :DYNSTMT`.
No evidence of input validation, sanitization, allow-list checking, or
parameterization of `FILTERTXT` exists in `STMTGEN` or in the analyzed caller
`MAINMENU.CLLE`.

The confirmed call path is:

```
MAINMENU (interactive) → SNDUSRMSG → &FILTERTXT → CALL STMTGEN PARM(&CUSTID &STMTMONTH &FILTERTXT)
```

An interactive user can type any SQL fragment into the filter prompt. That
fragment is appended to the prepared statement without restriction.

#### Concrete benefit

**Security:** Eliminating the ability for callers to inject arbitrary SQL
prevents unauthorized data access, unauthorized table modification (if INSERT,
UPDATE, or DELETE can be embedded), and denial of service via expensive
injected subqueries or deliberate syntax errors.

**Auditability:** A constrained, validated filter field produces a predictable,
auditable query boundary; unvalidated concatenation makes the set of possible
executed queries unbounded.

#### Recommendation

Two complementary approaches should be evaluated:

1. **Parameterize the filter:** If `FILTERTXT` is meant to carry a specific
   structured value (for example, a status code, a date range token, or a loan
   type), replace the concatenation with an additional host-variable bind
   marker in the base query and validate `FILTERTXT` against an explicit
   allow-list of expected values before use.

2. **Eliminate the dynamic filter parameter:** If the required filtering set is
   finite and known at design time, build the required SQL variants as named
   static cursors or as a static query with `WHERE` branches driven by a
   validated mode indicator, removing dynamic concatenation entirely.

The chosen approach depends on the intended business use of `FILTERTXT`, which
must be confirmed with the business or functional owner.

#### Before / After

Not applicable — the fix requires architectural input on the intended allowed
filter values; a before/after code snippet would require those design decisions.
Illustrative modernization example — requires implementation validation.

#### Modernization safety analysis

| Item | Status | Notes |
|------|--------|-------|
| Monetary values | CONFIRMED not affected by this finding | STMTGEN writes no monetary data; it only queries |
| Dates | CONFIRMED not affected by this finding | No date mutation |
| Transaction boundaries | CONFIRMED not affected | STMTGEN performs only SELECT |
| Database updates | CONFIRMED not affected | No DML other than SELECT in STMTGEN |
| User-visible output | CONFIRMED affected | Query result set drives printed statement content |
| Downstream dependencies | UNKNOWN | Any program that calls STMTGEN and passes externally supplied content to FILTERTXT is also in scope; only MAINMENU was analyzed |
| Accounting effects | CONFIRMED not affected | Read-only program |
| Restart / recovery | CONFIRMED not affected | No writes |

Material UNKNOWN: whether other callers beyond MAINMENU supply user-controlled
content in FILTERTXT cannot be determined from the analyzed scope.

#### Business impact

- **User-visible output:** An injected SQL fragment can arbitrarily change which
  loans and payments appear on a printed statement, potentially suppressing or
  fabricating statement line items.
- **Audit and data integrity:** The query boundary is not bounded; unauthorized
  data-access or statement manipulation cannot be excluded.
- **Sensitive data:** Depending on Db2 for i authority configuration (not
  analyzed), an injected subquery could expose data from tables beyond LOANPF
  and PAYMTPF. This cannot be confirmed or excluded from the analyzed scope
  alone.
- **Regulatory basis:** Whether applicable security, data-protection, or
  audit-logging requirements explicitly prohibit unvalidated dynamic SQL must
  be confirmed with the compliance owner. Use `[Regulatory basis: VERIFY]`.

#### Open questions

1. **[Security / Compliance owner]** What is the intended purpose of
   `FILTERTXT`? Is it a free-form SQL fragment, or is it intended to carry a
   structured filter value (status, date range, loan type)?
2. **[Security owner]** Are there other callers of STMTGEN beyond MAINMENU that
   pass externally controlled content in FILTERTXT?
3. **[Compliance owner]** Does the applicable regulatory or audit framework
   impose specific controls on dynamic SQL generation with user-supplied input?

---

### Finding 2 — PAYAPPL: Missing SQLCODE check after INSERT INTO PAYMTPF

**Priority:** HIGH

**Change type:** Technical improvement

**IBM i requirement:** [IBM i requirement: NOT APPLICABLE]

**Regulatory basis:** NOT APPLICABLE

**Evidence:**
- `src/sqlrpgle/PAYAPPL.SQLRPGLE:139-143` — `INSERT INTO PAYMTPF` with no following SQLCODE check
- `src/sqlrpgle/PAYAPPL.SQLRPGLE:131-136` — SQLCODE checked and ROLLBACK issued for the preceding `UPDATE LOANPF`
- `src/sqlrpgle/PAYAPPL.SQLRPGLE:151-156` — SQLCODE checked and ROLLBACK issued for the subsequent `UPDATE LOANPF SET STATUS = 'P'`
- `src/sqlrpgle/PAYAPPL.SQLRPGLE:159-160` — `EXEC SQL COMMIT` issued after the unchecked INSERT

#### Current behavior

PAYAPPL processes a payment in this sequence:

1. Read current loan data from LOANPF — SQLCODE checked.
2. Call INTCALC to refresh accrued interest.
3. Apply allocation waterfall (fees → interest → principal).
4. `UPDATE LOANPF` with new balances — SQLCODE checked; ROLLBACK on error.
5. `INSERT INTO PAYMTPF` (payment history record) — **no SQLCODE check**.
6. If balance is zero, `UPDATE LOANPF SET STATUS = 'P'` — SQLCODE checked; ROLLBACK on error.
7. `EXEC SQL COMMIT`.

The INSERT at step 5 is the only SQL DML in the program that does not have an
immediately following SQLCODE evaluation. If the INSERT fails (for example,
duplicate PAYID, physical-file capacity constraint, locking issue, or internal
error), execution continues to the COMMIT at step 7. The loan-balance UPDATE
already applied at step 4 will be committed together with the absence of a
payment-history row.

This risk is described as **potential undetected failure to persist payment
history and potential inconsistency** — not as proven data loss, because the
existence or absence of a compensating mechanism at a higher level (e.g.,
commitment-control scope that would undo all work on PAYAPPL failure, or a
monitoring job) cannot be confirmed from the analyzed scope.

#### Concrete benefit

**Financial integrity / correctness:** Adding an SQLCODE check after the INSERT
and issuing ROLLBACK on failure ensures that a failed payment-history write
causes the entire unit of work (including the balance update) to be rolled back
and a meaningful return code to be returned to the caller, rather than
silently proceeding to COMMIT with an inconsistent state.

#### Recommendation

After the `INSERT INTO PAYMTPF` statement, add:

```text
IF SQLCODE <> 0;
  EXEC SQL ROLLBACK;
  RETCD = 'E';
  *INLR = *ON;
  RETURN;
ENDIF;
```

This is consistent with the error-handling pattern already applied to the other
DML operations in PAYAPPL (lines 131–136 and 151–156).

#### Before

```text
       //  Write payment history record
       EXEC SQL
         INSERT INTO PAYMTPF
                (PAYID, LOANID, PAYDT, PAYAMT, FEEAM, INTAM, PRIAM)
         VALUES (:HV_PAYID, :HV_LOANID, DATE(:HV_PAYDT),
                 :PAYAMT, :FEEAM, :INTAM, :PRIAM);

       //  Mark loan as paid off if balance is now zero
       IF WKBALANC = 0;
```

#### After

```text
       //  Write payment history record
       EXEC SQL
         INSERT INTO PAYMTPF
                (PAYID, LOANID, PAYDT, PAYAMT, FEEAM, INTAM, PRIAM)
         VALUES (:HV_PAYID, :HV_LOANID, DATE(:HV_PAYDT),
                 :PAYAMT, :FEEAM, :INTAM, :PRIAM);

       IF SQLCODE <> 0;
         EXEC SQL ROLLBACK;
         RETCD = 'E';
         *INLR = *ON;
         RETURN;
       ENDIF;

       //  Mark loan as paid off if balance is now zero
       IF WKBALANC = 0;
```

Illustrative modernization example — requires implementation validation.

#### Modernization safety analysis

| Item | Status | Notes |
|------|--------|-------|
| Monetary values | CONFIRMED affected | Payment amounts (PAYAMT, FEEAM, INTAM, PRIAM) written to PAYMTPF |
| Dates | CONFIRMED affected | PAYDT written to PAYMTPF |
| Transaction boundaries | UNKNOWN | Whether PAYAPPL is always invoked under an active commitment-control scope that provides additional protection cannot be determined from the analyzed files |
| Database updates | CONFIRMED | INSERT PAYMTPF, UPDATE LOANPF (balances), UPDATE LOANPF (status); all three within one unit of work delimited by `EXEC SQL COMMIT` |
| Accounting effects | UNKNOWN | Whether PAYMTPF feeds downstream accounting, reporting, or reconciliation processes is not visible in the analyzed scope |
| Downstream dependencies | UNKNOWN | Other programs reading PAYMTPF (e.g., STMTGEN) depend on accurate history; a missing history row would silently affect statements and any downstream reconciliation |
| Restart / recovery | UNKNOWN | Batch-restart behavior when PAYAPPL fails mid-stream is not visible from the analyzed scope |
| Concurrency / locking | UNKNOWN | Whether concurrent payment applications against the same LOANID are possible and how they are serialized cannot be determined |

Material UNKNOWNs: transaction scope, accounting effects, downstream
dependencies, and restart behavior must be validated before this finding can be
described as safe to implement.

#### Business impact

- **Monetary values:** A silently failed INSERT leaves PAYMTPF without a record
  of the payment while LOANPF reflects the reduced balance, creating a
  discrepancy that cannot be detected by comparing the two tables.
- **Audit / reversal traceability:** Payment history in PAYMTPF is the audit
  record of the allocation waterfall. A missing row makes it impossible to
  reconstruct what fees, interest, and principal were credited for that payment.
- **Transaction integrity:** The current code path commits after a potentially
  failed INSERT. Depending on transaction scope, this may result in a committed
  but internally inconsistent state.
- **Downstream dependencies:** STMTGEN joins PAYMTPF to produce customer
  statements; a missing payment row would not appear on the statement.

#### Open questions

1. **[IBM i developer / platform owner]** Is PAYAPPL always called within an
   active commitment-control scope established by the caller or execution
   environment? If so, would a failure propagate a ROLLBACK to the caller level?
2. **[Business / functional owner]** Does the institution have a reconciliation
   process that would detect a missing PAYMTPF row against LOANPF balance
   movements?
3. **[Database specialist]** Are there unique-key constraint violations possible
   on PAYID (PAYMTPF has UNIQUE declared in DDS)? How is PAYID generated? If
   PAYID is caller-supplied and could be duplicated, the INSERT failure is more
   likely than incidental.

---

## 4. MEDIUM findings

---

### Finding 3 — BATCHINT: INTCALC result discarded — accrued interest not persisted

**Priority:** MEDIUM

**Change type:** Technical improvement

**IBM i requirement:** [IBM i requirement: NOT APPLICABLE]

**Regulatory basis:** NOT APPLICABLE

**Evidence:**
- `src/cl/BATCHINT.CLLE:40` — `CALL PGM(INTCALC) PARM(&LOANID &CALCDT &ACCRUED)`
- `src/cl/BATCHINT.CLLE:10` — `DCL VAR(&ACCRUED) TYPE(*DEC) LEN(15 2)`
- `src/cl/BATCHINT.CLLE:33-46` — READLOOP: call to INTCALC followed by immediate `GOTO CMDLBL(READLOOP)` — no use of `&ACCRUED`

#### Current behavior

BATCHINT loops over all active loans (via LOANLF1 opened with OPNQRYF for
`STATUS *EQ 'A'`). For each loan it calls `INTCALC`, which returns the
calculated accrued interest in `&ACCRUED`. After the call returns (and
MONMSG handles any INTCALC failure), the program unconditionally branches
back to READLOOP. The value in `&ACCRUED` is never read, stored, logged,
or passed to any subsequent operation within the analyzed source.

INTCALC itself does not write to LOANPF or any other file — it only returns
a computed value. No other program within the analyzed scope performs a
nightly batch write of accrued interest to the loan record.

The business intent of this loop cannot be determined from the available
evidence. Possible interpretations include: (a) BATCHINT is incomplete and
should update LOANPF with the accrued value; (b) the loop is a diagnostic or
monitoring run and non-persistence is intentional; (c) a future step was
planned but never implemented. **This finding does NOT classify the
non-persistence as a defect.** It documents the observability gap.

#### Concrete benefit

**Observability / maintainability:** Adding a log or summary counter (e.g.,
`&MSGCOUNT` is already declared but also never used in the analyzed source)
would allow operators to confirm that the batch ran, how many loans were
processed, whether INTCALC failures occurred, and what total accrued amounts
were computed — without changing financial behavior.

#### Recommendation

1. Confirm with the business / functional owner what the intended outcome of the
   BATCHINT loop is for `&ACCRUED`.
2. If persistence is intended, design and validate the update path (LOANPF
   target field, transaction boundaries, rollback behavior) before
   implementing it.
3. Regardless of intent, use `&MSGCOUNT` (already declared at line 13) to
   count processed loans and emit a completion message with counts for
   operational visibility.

Before/After: Not applicable — the missing business intent must be confirmed
before any code recommendation can be made.

#### Modernization safety analysis

| Item | Status | Notes |
|------|--------|-------|
| Monetary values | UNKNOWN | Whether `&ACCRUED` should update LOANPF.INTDUE or another field cannot be determined |
| Dates | UNKNOWN | Whether ACCRDT should be updated as part of a batch accrual posting is unknown |
| Transaction boundaries | UNKNOWN | If a batch update were added, the transaction scope would need to be defined |
| Database updates | CONFIRMED absent in current code | BATCHINT writes nothing to any file |
| Accounting effects | UNKNOWN | Whether daily accrual posting triggers accounting entries in downstream systems is not visible in this scope |
| Restart / recovery | UNKNOWN | No checkpoint or restart mechanism visible; a mid-run failure would require reprocessing from the start |
| Downstream dependencies | UNKNOWN | Whether STMTGEN, PAYAPPL, or other programs depend on daily INTDUE updates in LOANPF is not determinable from analyzed source |

#### Open questions

1. **[Business / functional owner]** Is BATCHINT intended to post accrued
   interest to LOANPF (updating INTDUE / ACCRDT), or is the loop intentionally
   non-persistent (e.g., a nightly validation or reporting run)?
2. **[IBM i developer]** Why is `&MSGCOUNT` declared but never used? Was a
   completion summary originally planned?
3. **[Business / functional owner]** What downstream process, if any, consumes
   the accrued interest calculated by this batch?

---

### Finding 4 — CUSTMNT / LOANMST: Business logic embedded in interactive programs — testability risk

**Priority:** MEDIUM

**Change type:** Technical improvement

**IBM i requirement:** [IBM i requirement: VERIFY]

**Regulatory basis:** NOT APPLICABLE

**Evidence:**
- `src/rpgle/CUSTMNT.RPGLE:53-67` — validation logic (`SR_VAL`) embedded in same program as EXFMT / WORKSTN file
- `src/rpgle/CUSTMNT.RPGLE:7-8` — F-specs: CUSTPF (database) and CUSTDF (display file) in the same compile unit
- `src/rpgle/LOANMST.RPGLE:7-9` — F-specs: LOANPF (update), CUSTPF (input), both in same compile unit with mainline dispatch
- `src/rpgle/LOANMST.RPGLE:80-89` — INTCALC called and balance updated inside SR_ADD, no separation from the calling context

#### Current behavior

Both CUSTMNT and LOANMST combine database access, business validation, and (for
CUSTMNT) display-file interaction in a single program. In CUSTMNT, the
validation subroutine `SR_VAL` that enforces `CUSTNM` presence and `CUSTST`
value correctness is compiled together with the WORKSTN file `CUSTDF`. In
LOANMST, the add and update subroutines that call INTCALC and write to LOANPF
are inseparable from the program-level parameter dispatch. Neither program
exposes its business validation or calculation logic as a callable procedure.

This means the business rules (customer name required, status values, duplicate
customer check, customer-exists validation for loan add) can only be executed
by calling the entire interactive or batch program.

#### Concrete benefit

**Testability / maintainability:** Extracting validation and calculation logic
into separate bound procedures (or a service program) allows the business rules
to be called independently, exercised under automated tests, and reused by
other programs (e.g., a future API or batch process) without engaging the
display-file or full program context.

#### Recommendation

Extract the core validation and domain logic (SR_VAL, SR_ADD, SR_UPD in
CUSTMNT; SR_ADD, SR_UPD in LOANMST) into ILE procedures or a service program.
Keep the interactive or batch dispatch logic in a thin shell that delegates to
the extracted procedures. Validate that extracted procedures preserve identical
business behavior before integrating.

Before/After: Not applicable — this is a structural restructuring that spans
multiple subroutines and files; a localized before/after snippet would be
misleading. Illustrative modernization example — requires implementation
validation.

#### Modernization safety analysis

| Item | Status | Notes |
|------|--------|-------|
| Monetary values | CONFIRMED affected — validation | SR_ADD in LOANMST sets BALANC = PRINAM; this initialization must be preserved exactly |
| Dates | CONFIRMED affected | ORIGDT, ACCRDT set in SR_ADD; behavior must be preserved |
| Transaction boundaries | UNKNOWN | See Finding 5 — transaction scope of LOANMST is not established |
| Database updates | CONFIRMED | WRITE LOANREC, UPDATE LOANREC in LOANMST; WRITE CUSTREC, UPDATE CUSTREC, DELETE CUSTREC in CUSTMNT |
| Accounting effects | UNKNOWN | Whether customer or loan writes trigger downstream accounting is unknown |
| Downstream dependencies | UNKNOWN | Whether other programs call CUSTMNT or LOANMST in non-interactive mode is not visible |

#### Open questions

1. **[IBM i platform owner]** What is the minimum supported IBM i release for
   ILE service-program extraction used here? Confirm that the current
   compilation environment supports prototyped procedure calls and service
   programs as intended.
2. **[IBM i developer]** Are there other programs in the wider application that
   call CUSTMNT or LOANMST programmatically (not interactively) that would be
   affected by restructuring?

---

### Finding 5 — LOANMST: Transaction scope not established for multi-step loan write

**Priority:** MEDIUM

**Change type:** Technical improvement

**IBM i requirement:** [IBM i requirement: NOT APPLICABLE]

**Regulatory basis:** NOT APPLICABLE

**Evidence:**
- `src/rpgle/LOANMST.RPGLE:77` — `WRITE LOANREC` in SR_ADD
- `src/rpgle/LOANMST.RPGLE:80-83` — `CALL 'INTCALC'` after WRITE
- `src/rpgle/LOANMST.RPGLE:85-89` — conditional `UPDATE LOANREC` (INTDUE, ACCRDT) if ACCRUED > 0
- `src/rpgle/LOANMST.RPGLE:107-116` — `CALL 'INTCALC'` followed by `UPDATE LOANREC` in SR_UPD
- No `STRCMTCTL`, `COMMIT`, or `ROLBK` visible in LOANMST

#### Current behavior

In `SR_ADD`, LOANMST writes a new LOANREC to LOANPF, then calls INTCALC. If
ACCRUED > 0, it updates LOANREC again to set INTDUE and ACCRDT. If the second
operation (the CALL or the UPDATE) fails after the first WRITE succeeds, the
result depends entirely on whether commitment control is active at the job
level. In `SR_UPD`, the same two-step pattern (CALL INTCALC, UPDATE LOANREC)
exists with no visible transaction boundary.

No `STRCMTCTL`, `COMMIT`, or `ROLBK` command or operation appears in LOANMST.
This absence does NOT confirm that commitment control is inactive; it means
that whether atomicity is provided by a caller, a CL wrapper, the job
environment, or the activation group cannot be determined from the analyzed
source.

#### Concrete benefit

**Reliability / correctness:** Establishing and documenting the transaction
scope ensures that partial completions (WRITE succeeds, subsequent UPDATE
fails) do not produce a loan record in an inconsistent state. If commitment
control is not active, making it active (or confirming it is already provided
externally) removes this risk.

#### Recommendation

1. Confirm with the IBM i platform owner whether commitment control is
   established for LOANMST by its callers or by the job description.
2. If not, evaluate adding `EXEC SQL COMMIT` / `EXEC SQL ROLLBACK` (since
   LOANMST uses CALL-based integration with INTCALC but could adopt SQL
   transaction control) or native `COMMIT`/`ROLBK` opcodes with an appropriate
   commitment control level.
3. Document the confirmed transaction scope in the program header or a design
   specification.

Before/After: Not applicable — transaction control depends on the confirmed
execution environment and cannot be recommended without it.

#### Modernization safety analysis

| Item | Status | Notes |
|------|--------|-------|
| Monetary values | CONFIRMED affected | BALANC, INTDUE written to LOANPF |
| Dates | CONFIRMED affected | ORIGDT, ACCRDT written to LOANPF |
| Transaction boundaries | UNKNOWN | Commitment control scope not determinable from LOANMST source alone |
| Database updates | CONFIRMED | WRITE LOANREC (SR_ADD), UPDATE LOANREC (SR_ADD, SR_UPD) |
| Accounting effects | UNKNOWN | Whether loan origination or update writes trigger accounting entries is not visible |
| Downstream dependencies | CONFIRMED | PAYAPPL and INTCALC read LOANPF; a loan written in an inconsistent state affects both |
| Restart / recovery | UNKNOWN | No restart mechanism visible |

#### Open questions

1. **[IBM i platform owner]** Is LOANMST always invoked under an active
   commitment-control scope (e.g., `*CHG` or `*ALL`) established by a CL
   wrapper or job description? If yes, which program or job establishes it?
2. **[IBM i developer]** If commitment control is active, what is the correct
   rollback boundary if the INTCALC CALL succeeds but the subsequent UPDATE
   LOANREC fails?

---

### Finding 6 — PAYAPPL: Monolithic payment-processing procedure — maintainability risk

**Priority:** MEDIUM

**Change type:** Technical improvement

**IBM i requirement:** [IBM i requirement: VERIFY]

**Regulatory basis:** NOT APPLICABLE

**Evidence:**
- `src/sqlrpgle/PAYAPPL.SQLRPGLE:55-164` — entire payment-processing logic in a single `/free` block
- `src/sqlrpgle/PAYAPPL.SQLRPGLE:87-120` — fee/interest/principal waterfall calculation
- `src/sqlrpgle/PAYAPPL.SQLRPGLE:81` — `CALLP INTCALC(...)` prototype call to external program
- `src/sqlrpgle/PAYAPPL.SQLRPGLE:42-46` — `INTCALC` prototype defined using `EXTPGM`

#### Current behavior

PAYAPPL implements loan-data retrieval, accrual refresh, the full three-step
allocation waterfall (fees → interest → principal), loan-balance update, payment-
history insert, and paid-off status update in a single contiguous free-form
block. There are no internal procedure boundaries. Every responsibility is a
sequential section of the same monolith, which means:

- The allocation waterfall (lines 87–120) cannot be called or tested
  independently from the SQL read and write operations.
- Logic changes to the waterfall require reading and understanding the full
  context of the entire payment transaction.
- A future requirement to support a different allocation order would require
  modifying this block in a way that risks unintentional side-effects.

#### Concrete benefit

**Maintainability / testability:** Extracting the allocation waterfall
(fee/interest/principal calculation) into a named procedure with explicit
inputs (PAYAMT, WKFEEDUE, WKINTDUE, WKBALANC) and outputs (FEEAM, INTAM,
PRIAM, updated balances) isolates the financial logic, allows it to be tested
against defined cases, and makes the caller's intent explicit.

#### Recommendation

Extract the allocation waterfall (lines 87–120) into a named procedure
(`CalcAllocation` or equivalent) receiving amount and balance inputs and
returning the allocated amounts. The main flow calls the procedure, then
performs the SQL write operations. The extracted procedure must preserve
identical calculation semantics (same rounding, same boundary conditions,
same zero-remainder handling).

Before/After: Not applicable — a structural extraction spanning multiple
logically related blocks requires implementation design beyond a localized
snippet. Illustrative modernization example — requires implementation
validation.

#### Modernization safety analysis

| Item | Status | Notes |
|------|--------|-------|
| Monetary values | CONFIRMED affected | FEEAM, INTAM, PRIAM, WKBALANC, WKFEEDUE, WKINTDUE all computed in the waterfall |
| Transaction boundaries | UNKNOWN | As noted in Finding 2 — full transaction scope not established |
| Database updates | CONFIRMED | Extraction must not change which SQL operations execute or their order |
| Accounting effects | UNKNOWN | Downstream accounting effects not visible |
| Downstream dependencies | CONFIRMED | STMTGEN reads PAYMTPF columns FEEAM, INTAM, PRIAM; any change to their values would affect statement output |

#### Open questions

1. **[IBM i developer]** Is PAYAPPL compiled as an ILE module? If so, the
   extraction can be done within the same module as a local procedure without
   a service-program boundary. Confirm the compile-unit structure.

---

### Finding 7 — STMTGEN: Month-filter using string manipulation instead of SQL date expression

**Priority:** MEDIUM

**Change type:** Technical improvement

**IBM i requirement:** [IBM i requirement: VERIFY]

**Regulatory basis:** NOT APPLICABLE

**Evidence:**
- `src/sqlrpgle/STMTGEN.SQLRPGLE:68-70` — month filter: `CHAR(YEAR(P.PAYDT)) CONCAT '-' CONCAT DIGITS(DECIMAL(MONTH(P.PAYDT),2,0)) LIKE ?`
- `src/sqlrpgle/STMTGEN.SQLRPGLE:82` — host variable `HV_MONTH` (7A, YYYY-MM) bound to the LIKE predicate

#### Current behavior

The dynamic base query filters payments to the requested month by constructing
a string from `YEAR(P.PAYDT)` and `MONTH(P.PAYDT)`, concatenating them with
`'-'`, and comparing the result to `HV_MONTH` via `LIKE`. The `DIGITS`
function is applied to convert the integer month to a zero-padded string.
This approach:

- Prevents Db2 for i from using an index on `PAYDT` to satisfy the range
  predicate, because the predicate is on a derived string expression rather
  than on `PAYDT` itself.
- Relies on the zero-padding behavior of `DIGITS(DECIMAL(MONTH,2,0))` to
  produce `01`–`12`; any deviation in behavior under localized settings
  would silently produce wrong results.
- Is harder to read and maintain than an equivalent date-range predicate.

A date-range equivalent (e.g., `P.PAYDT >= DATE(:start) AND P.PAYDT < DATE(:end)`)
would be indexable, unambiguous, and not dependent on string-formatting assumptions.

#### Concrete benefit

**Performance / maintainability:** A date-range predicate allows Db2 for i to
use an index on PAYDT (if one exists or is created), potentially eliminating
a full-table scan of PAYMTPF for large data volumes. It is also unambiguous and
more readable.

**Performance impact:** POTENTIAL — requires measurement. No execution
statistics or query-plan evidence is available.

#### Recommendation

Replace the LIKE month-filter with an explicit date-range predicate:

```sql
P.PAYDT >= DATE(:HV_START) AND P.PAYDT < DATE(:HV_END)
```

where `HV_START` and `HV_END` are computed from `STMTMONTH` before the
PREPARE (e.g., `2024-05-01` and `2024-06-01` for month `2024-05`).
If a dynamic SQL approach is retained, both bounds are host variables and
introduce no injection risk.

If this change is made in conjunction with Finding 1 (FILTERTXT injection),
the FILTERTXT parameter should be addressed first or concurrently.

#### Before

```text
'   AND CHAR(YEAR(P.PAYDT)) CONCAT ''-'' ' +
'       CONCAT DIGITS(DECIMAL(MONTH(P.PAYDT),2,0)) ' +
'       LIKE ? ';
```

#### After

```text
'   AND P.PAYDT >= DATE(?) AND P.PAYDT < DATE(?) ';
```

*Illustrative modernization example — requires implementation validation.*
The host-variable binding in `EXEC SQL OPEN STMTCSR USING` must be updated
accordingly.

#### Modernization safety analysis

| Item | Status | Notes |
|------|--------|-------|
| Dates | CONFIRMED affected | The filter directly operates on PAYDT date values; semantics of the replacement must produce identical result sets |
| Monetary values | CONFIRMED indirectly | Payments fetched drive the printed amounts on the statement |
| Transaction boundaries | CONFIRMED not affected | STMTGEN is read-only |
| Database updates | CONFIRMED not affected | No DML |
| Downstream dependencies | CONFIRMED | Statement output depends on which rows are fetched |

#### Open questions

1. **[IBM i developer / database specialist]** Is there an index on
   `PAYMTPF.PAYDT`? Query plan confirmation is required to validate the
   performance benefit before implementing the change.
2. **[IBM i developer]** Confirm the supported Db2 for i SQL DATE arithmetic
   capabilities on the target IBM i release to validate the proposed
   date-range predicate syntax.

---

## 5. LOW findings

---

### Finding 8 — CUSTMNT / LOANMST: Numeric RPG indicators — readability

**Priority:** LOW

**Change type:** Technical improvement

**IBM i requirement:** [IBM i requirement: NOT APPLICABLE]

**Regulatory basis:** NOT APPLICABLE

**Evidence:**
- `src/rpgle/CUSTMNT.RPGLE:71` — `CHAIN CUSTREC 01` (sets `*IN01`)
- `src/rpgle/CUSTMNT.RPGLE:54` — `EVAL *IN90 = *OFF`; `*IN90` used as error flag throughout SR_VAL, SR_ADD, SR_UPD, SR_DLT
- `src/rpgle/LOANMST.RPGLE:38-43` — `CHAIN LOANREC 01`; `*IN01` used as not-found indicator
- `src/rpgle/LOANMST.RPGLE:31` — `EVAL *IN90 = *ON` in OTHER branch of SELECT

#### Current behavior

Both programs use numeric indicators (`*IN01`, `*IN90`) to signal record-not-found
and validation-error conditions. The indicator numbers do not carry semantic
meaning by themselves; a developer reading `IF *IN90` must trace backward to
the most recent operation to understand whether the indicator signals an
add-duplicate, update-not-found, or other condition.

#### Concrete benefit

**Maintainability / readability:** Replacing numeric indicators with named
boolean variables (e.g., `DCL-S RecordNotFound IND INZ(*OFF)`) makes the
code self-documenting, reduces the cognitive effort required to follow branching
logic, and eliminates the risk of accidentally reusing the same indicator for
two different conditions.

#### Recommendation

Introduce named indicator variables (fully-free RPG `DCL-S <Name> IND`) and
replace `*IN01` and `*IN90` with descriptive names. This change has no effect
on business behavior; it is a source-level readability improvement.

#### Before

```text
     C     WKCUST        CHAIN     CUSTREC                            01
     C                   IF        *IN01
     C                   EVAL      ERRMSG = 'Customer not found'
     C                   ENDIF
```

#### After

```text
     DCL-S CustomerNotFound IND INZ(*OFF);
     ...
     CHAIN WKCUST CUSTREC;
     CustomerNotFound = %FOUND(CUSTPF) = *OFF;
     IF CustomerNotFound;
       ERRMSG = 'Customer not found';
     ENDIF;
```

*Illustrative modernization example — requires implementation validation.*

#### Modernization safety analysis

| Item | Status | Notes |
|------|--------|-------|
| Monetary values | CONFIRMED not affected | Indicator-name change only |
| Dates | CONFIRMED not affected | |
| Transaction boundaries | CONFIRMED not affected | |
| Database updates | CONFIRMED not affected | Same CHAIN / READ / WRITE operations |

---

### Finding 9 — CUSTMNT / LOANMST: Legacy `MOVE`, `MOVEL`, `Z-ADD` operations

**Priority:** LOW

**Change type:** Technical improvement

**IBM i requirement:** [IBM i requirement: NOT APPLICABLE]

**Regulatory basis:** NOT APPLICABLE

**Evidence:**
- `src/rpgle/CUSTMNT.RPGLE:86` — `MOVEL CUSTNM WKNM`
- `src/rpgle/CUSTMNT.RPGLE:100` — `Z-ADD WKCUST CUSTID`
- `src/rpgle/LOANMST.RPGLE:49` — `MOVE CUSTID WKCUST`

#### Current behavior

Three legacy assignment operations appear: `MOVEL` (left-aligned character
move), `MOVE` (right-aligned character/numeric move), and `Z-ADD` (zero-and-
add numeric assignment). All three can be expressed with `EVAL` without
changing behavior. The legacy operations can be ambiguous to readers unfamiliar
with fixed-format RPG's implicit padding and alignment rules.

#### Concrete benefit

**Maintainability:** `EVAL` assignments are explicit, familiar to developers
trained on modern RPG, and produce self-documenting intent (`CUSTID = WKCUST`
instead of `Z-ADD WKCUST CUSTID`). Removing the legacy operations reduces
the learning curve for new developers.

#### Recommendation

Replace:
- `MOVEL A B` → `EVAL B = A` (for left-padded character fields of the same
  or greater length — verify field sizes first)
- `Z-ADD A B` → `EVAL B = A` (numeric zero-and-add)
- `MOVE A B` → `EVAL B = A` (verify alignment semantics; `MOVE` with
  differently-sized fields may have non-trivial padding/truncation behavior)

**Important:** Verify field sizes and types before replacing `MOVE` and `MOVEL`
operations, as alignment and truncation behavior differs when operand sizes
differ.

#### Before

```text
     C                   MOVEL     CUSTNM        WKNM
     C                   Z-ADD     WKCUST        CUSTID
```

#### After

```text
     WKNM   = CUSTNM;
     CUSTID = WKCUST;
```

*Illustrative modernization example — requires implementation validation.*

#### Modernization safety analysis

| Item | Status | Notes |
|------|--------|-------|
| Monetary values | CONFIRMED not affected | These are name/ID fields only |
| Dates | CONFIRMED not affected | |
| Transaction boundaries | CONFIRMED not affected | |
| Database updates | CONFIRMED affected indirectly | CUSTID is written to CUSTREC after Z-ADD; the assigned value must be identical |

---

### Finding 10 — CUSTMNT / LOANMST: Mixed fixed-format and inline `/free` blocks

**Priority:** LOW

**Change type:** Technical improvement

**IBM i requirement:** [IBM i requirement: VERIFY]

**Regulatory basis:** NOT APPLICABLE

**Evidence:**
- `src/rpgle/CUSTMNT.RPGLE:49-51` — inline `/free`…`/end-free` block containing only a comment
- `src/rpgle/LOANMST.RPGLE:71-75` — `/free`…`/end-free` block for date computation
- `src/rpgle/LOANMST.RPGLE:101-104` — second `/free`…`/end-free` block in SR_UPD
- Both programs use fixed-format H, F, D, I, C specs outside the free-form islands

#### Current behavior

Both programs use fixed-format C-spec subroutines as the primary structure, with
short `/free`…`/end-free` islands embedded for isolated free-form statements.
This creates inconsistent reading flow (alternating column-sensitive and
free-form code), makes the source harder to follow for developers not familiar
with the RPG III fixed-format column positions, and prevents use of fully-free
constructs such as `DCL-S`, `DCL-F`, and `DCL-PR` in the definitions.

The `/free` island in CUSTMNT (lines 49–51) contains only a comment and provides
no functional content.

#### Concrete benefit

**Maintainability:** Converting to fully-free RPG (using `**FREE` at line 1)
eliminates column-sensitivity, removes the `/free`/`/end-free` toggles, enables
use of modern definition keywords (`DCL-S`, `DCL-F`, `DCL-PR`, `DCL-DS`), and
produces source that is uniformly readable.

#### Recommendation

Convert both programs to fully-free RPG format:
- Replace H-spec `H OPTION(...)` with `CTL-OPT`
- Replace F-specs with `DCL-F`
- Replace D-specs with `DCL-S` / `DCL-DS`
- Replace C-spec subroutines and mainline with free-form `BEGSR`/`ENDSR`
  and `IF`/`SELECT`/`DOW` constructs already partially in use
- Remove `/free`/`/end-free` delimiters

The conversion must not change any arithmetic, field sizes, or database access
behavior.

Before/After: Not applicable — a full-format conversion spans the entire
program source; a localized before/after snippet would not represent the scope
of work. Illustrative modernization example — requires implementation
validation.

**[IBM i requirement: VERIFY]** — Fully-free RPG (`**FREE`) requires IBM i 7.1
or later with the appropriate RPG compiler PTF level. Confirm the supported
compiler level on the target system before scheduling this work.

#### Modernization safety analysis

| Item | Status | Notes |
|------|--------|-------|
| Monetary values | CONFIRMED affected — conversion must preserve all arithmetic | BALANC = PRINAM, INTDUE = ACCRUED, all D-spec precision must be preserved in DCL-S equivalents |
| Dates | CONFIRMED affected | CUSTDT `%DATE()`, ORIGDT `%DATE()`, ACCRDT `%DATE()` must remain ISO-format date assignments |
| Transaction boundaries | UNKNOWN | See Finding 5 |
| Database updates | CONFIRMED | All WRITE, UPDATE, DELETE, CHAIN operations must be preserved identically |

#### Open questions

1. **[IBM i platform owner]** What IBM i release and RPG compiler PTF level is
   in use on the target system? Fully-free RPG requires confirmation of minimum
   supported level.

---

### Finding 11 — LOANMST: PLIST/PARM interface — prototype modernization opportunity

**Priority:** LOW

**Change type:** Technical improvement

**IBM i requirement:** [IBM i requirement: VERIFY]

**Regulatory basis:** NOT APPLICABLE

**Evidence:**
- `src/rpgle/LOANMST.RPGLE:11-13` — `C *ENTRY PLIST` with two `PARM` entries
- `src/rpgle/CUSTMNT.RPGLE:19-21` — `C *ENTRY PLIST` with two `PARM` entries
- `src/sqlrpgle/PAYAPPL.SQLRPGLE:42-46` — PAYAPPL already uses `DCL-PR` / `EXTPGM` prototype for INTCALC

#### Current behavior

Both CUSTMNT and LOANMST declare their program parameters using the legacy
`*ENTRY PLIST` / `PARM` convention. PAYAPPL already demonstrates the modern
approach: its `INTCALC` call is declared via `D INTCALC PR EXTPGM('INTCALC')`
prototype. The `*ENTRY PLIST` pattern does not support parameter validation at
compile time, does not document types in a caller-visible prototype, and
prevents the compiler from catching type mismatches between callers and the
called program.

#### Concrete benefit

**Maintainability / correctness:** Converting to `DCL-PR` prototypes enables
compile-time parameter-type validation, documents the interface in a copy
member that callers can bind at compile time, and reduces the risk of type
and length mismatches that are silent under `PLIST`/`PARM`.

#### Recommendation

Define a prototype for CUSTMNT and LOANMST (e.g., in a `/COPY` member):

```text
DCL-PR CustMnt EXTPGM('CUSTMNT');
  Mode    CHAR(1) CONST;
  CustId  PACKED(7:0);
END-PR;
```

Replace the `C *ENTRY PLIST` with `DCL-PI` in each program and update callers
(e.g., MAINMENU) to use the prototype.

*Illustrative modernization example — requires implementation validation.*

**[IBM i requirement: VERIFY]** — Confirm the compiler level supports
`DCL-PR` / `DCL-PI` for program-interface definitions on the target system.

#### Modernization safety analysis

| Item | Status | Notes |
|------|--------|-------|
| Monetary values | CONFIRMED not affected | Parameter interface change only |
| Dates | CONFIRMED not affected | |
| Transaction boundaries | CONFIRMED not affected | |
| Database updates | CONFIRMED not affected | Same program logic |
| Downstream dependencies | CONFIRMED affected | MAINMENU calls CUSTMNT and LOANMST with `CALL PGM(...)` and positional PARM; caller must be updated consistently |

---

## 6. Consolidated open questions

### Business / functional

1. **[Finding 1]** What is the intended purpose of `FILTERTXT` in STMTGEN?
   Is it a free-form SQL fragment, or is it intended to carry a structured,
   bounded filter value such as a status code, loan type, or date range token?
2. **[Finding 2]** Does the institution have a reconciliation process that would
   detect a missing PAYMTPF row against LOANPF balance movements?
3. **[Finding 3]** Is BATCHINT intended to post accrued interest to LOANPF
   (updating INTDUE / ACCRDT), or is the loop intentionally non-persistent?
4. **[Finding 3]** What downstream process, if any, is intended to consume the
   accrued interest calculated by the nightly BATCHINT run?

### IBM i development

5. **[Finding 2]** Why is `&MSGCOUNT` declared in BATCHINT but never used? Was
   a completion summary originally planned?
6. **[Finding 4]** Are there other programs beyond MAINMENU that call CUSTMNT
   or LOANMST programmatically (non-interactively), and would they be affected
   by a structural extraction?
7. **[Finding 6]** Is PAYAPPL compiled as an ILE module? If so, waterfall
   extraction can be done as a local procedure without a service-program
   boundary.
8. **[Finding 7]** Is there an index on `PAYMTPF.PAYDT`? A query plan must be
   confirmed before the performance benefit of the date-range predicate
   replacement can be claimed.
9. **[Finding 9]** Verify field sizes and types of `CUSTNM`/`WKNM` and
   `CUSTID`/`WKCUST` pairs before replacing `MOVEL` and `MOVE` operations, as
   alignment and truncation semantics differ from `EVAL` for differently-sized
   operands.

### IBM i platform

10. **[Finding 4]** What is the minimum supported IBM i release for ILE
    service-program extraction in this environment?
11. **[Finding 5]** Is LOANMST always invoked under an active commitment-control
    scope established by a CL wrapper or job description? If yes, which program
    or job establishes it and at what scope level (`*CHG`, `*ALL`)?
12. **[Finding 5]** If commitment control is active, what is the correct rollback
    boundary when the INTCALC CALL succeeds but the subsequent UPDATE LOANREC
    fails?
13. **[Finding 10]** What IBM i release and RPG compiler PTF level is active on
    the target system? Fully-free RPG (`**FREE`) requires confirmation of the
    supported compiler level.
14. **[Finding 11]** Confirm the compiler level supports `DCL-PR`/`DCL-PI`
    program-interface definitions for CUSTMNT and LOANMST prototype conversion.

### Security / compliance

15. **[Finding 1]** Are there other callers of STMTGEN beyond MAINMENU that
    pass externally controlled content in `FILTERTXT`?
16. **[Finding 1]** Does the applicable regulatory or audit framework impose
    specific controls on dynamic SQL generation with user-supplied input?

### Database

17. **[Finding 2]** PAYMTPF is declared `UNIQUE` on PAYID in DDS. How is PAYID
    generated? If PAYID is caller-supplied and a duplicate is possible, the
    INSERT failure rate is higher than incidental and the missing SQLCODE check
    is more consequential.
18. **[Finding 7]** Confirm the Db2 for i SQL DATE arithmetic capabilities on
    the target IBM i release to validate the proposed date-range predicate
    syntax.

---

## 7. Consolidated required validations

### [IBM i requirement: VERIFY] items

| Finding | Context |
|---------|---------|
| Finding 4 | IBM i / compiler level required for ILE service-program extraction |
| Finding 10 | Fully-free RPG (`**FREE`) compiler PTF level on target system |
| Finding 11 | `DCL-PR`/`DCL-PI` prototype support on target compiler level |

### [Regulatory basis: VERIFY] items

| Finding | Context |
|---------|---------|
| Finding 1 | Applicable regulatory or audit requirements for dynamic SQL with user-supplied input (security / data-protection framework) must be confirmed with compliance owner |

### UNKNOWN safety-analysis items

| Finding | UNKNOWN item |
|---------|-------------|
| Finding 1 | Whether callers beyond MAINMENU supply user-controlled content in FILTERTXT |
| Finding 2 | Transaction scope (whether commitment-control protects the PAYAPPL unit of work) |
| Finding 2 | Downstream accounting effects of PAYMTPF writes |
| Finding 2 | Restart / recovery behavior on mid-run PAYAPPL failure |
| Finding 2 | Concurrency / record-locking on concurrent payment applications |
| Finding 3 | Business intent of BATCHINT accrual loop (persistence vs. non-persistence) |
| Finding 3 | Whether ACCRUED should update LOANPF fields and which fields |
| Finding 3 | Whether daily accrual posting triggers downstream accounting entries |
| Finding 3 | Restart / recovery behavior for BATCHINT mid-run failure |
| Finding 3 | Whether STMTGEN / PAYAPPL depend on daily INTDUE updates |
| Finding 4 | Transaction scope of LOANMST when called by other programs |
| Finding 4 | Whether loan or customer writes trigger downstream accounting entries |
| Finding 5 | Whether commitment control is active for LOANMST |
| Finding 5 | Rollback boundary if INTCALC succeeds but UPDATE LOANREC fails |
| Finding 6 | Full transaction scope for PAYAPPL (shared with Finding 2) |
| Finding 6 | Downstream accounting effects of balance writes |

### Performance measurement requirements

| Finding | Measurement required |
|---------|---------------------|
| Finding 7 | PAYMTPF.PAYDT index existence and query-plan comparison for date-range predicate vs. current LIKE-on-derived-string approach |

---

## 8. External references not audited

The following objects were referenced in the analyzed source but their source or
definition was not available within the analyzed scope. No findings were issued
against these objects.

| Object | Type | Referenced by | Notes |
|--------|------|--------------|-------|
| `CUSTDF` | Display file (WORKSTN) | CUSTMNT | Screen-format definitions not provided |
| `STMTPRT` | Printer file | STMTGEN | Printer file DDS not provided |
| `INTCALC` | Program (SQLRPGLE) | LOANMST (CALL), PAYAPPL (CALLP), BATCHINT (CALL) | Source analyzed — included in audit scope; listed here only to note it has no display or printer file dependency |
| Job / call stack | Execution environment | All programs | The job description, activation group setup, commitment-control scope, and library list are not available in the analyzed source |
| Downstream accounting system | External system | PAYAPPL, LOANMST (potential) | Whether LOANPF or PAYMTPF updates trigger journal-entry, GL-posting, or reconciliation processes in an external system is not determinable from the analyzed source |

---

## 9. Analyzed source inventory

| Relative path | Source type | Role |
|--------------|-------------|------|
| `src/rpgle/CUSTMNT.RPGLE` | RPGLE (fixed-format with `/free` islands) | Interactive customer master maintenance — Add / Update / Delete / Inquiry against CUSTPF |
| `src/rpgle/LOANMST.RPGLE` | RPGLE (fixed-format with `/free` islands) | Loan master maintenance — Add / Update / Inquiry against LOANPF; calls INTCALC |
| `src/sqlrpgle/INTCALC.SQLRPGLE` | SQLRPGLE (mostly free-form) | Accrued interest calculator — simple interest, Actual/365 daily accrual, reads LOANPF, returns computed ACCRUED |
| `src/sqlrpgle/PAYAPPL.SQLRPGLE` | SQLRPGLE (mostly free-form) | Payment application — fees → interest → principal waterfall; updates LOANPF, inserts PAYMTPF |
| `src/sqlrpgle/STMTGEN.SQLRPGLE` | SQLRPGLE (free-form + fixed output specs) | Monthly statement generator — dynamic SQL, reads CUSTPF / LOANPF / PAYMTPF, prints to STMTPRT |
| `src/cl/MAINMENU.CLLE` | CLLE | Interactive application entry menu — routes user input to CUSTMNT, LOANMST, PAYAPPL, STMTGEN |
| `src/cl/BATCHINT.CLLE` | CLLE | Nightly batch driver — loops over active loans via LOANLF1, calls INTCALC per loan, result not persisted |
| `src/dds/CUSTPF.PF` | DDS physical file | Customer master (supporting evidence only) |
| `src/dds/LOANPF.PF` | DDS physical file | Loan master (supporting evidence only) |
| `src/dds/PAYMTPF.PF` | DDS physical file | Payment history (supporting evidence only) |
| `src/dds/CUSTLF1.LF` | DDS logical file | Customer name-lookup access path over CUSTPF (supporting evidence only) |
| `src/dds/LOANLF1.LF` | DDS logical file | Loan access path by STATUS / CUSTID over LOANPF; used by BATCHINT (supporting evidence only) |
