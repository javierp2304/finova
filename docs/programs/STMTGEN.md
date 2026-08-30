# Program: STMTGEN

**Source:** `src/sqlrpgle/STMTGEN.SQLRPGLE`
**Program type:** SQLRPGLE (fixed-format ILE RPG with embedded SQL, dynamic SQL, and /free block)
**Last analyzed:** 2026-08-30

---

## Section 1 — Purpose

Generate a printed monthly loan statement for a customer by retrieving customer details and payment transactions for a specified month, and writing them to a printer file using a dynamically constructed SQL query that allows caller-supplied filter text.

---

## Section 2 — Files used

| File | Type | Access | Notes |
|------|------|--------|-------|
| CUSTPF | SQL table | Input | Read via parameterized SELECT to retrieve customer name and address (`src/sqlrpgle/STMTGEN.SQLRPGLE:47-51`) |
| LOANPF | SQL table | Input | Read via dynamic SQL cursor as base of JOIN (`src/sqlrpgle/STMTGEN.SQLRPGLE:63-70`) |
| PAYMTPF | SQL table | Input | Read via dynamic SQL cursor JOINed to LOANPF (`src/sqlrpgle/STMTGEN.SQLRPGLE:65-70`) |
| STMTPRT | PRTF | Output | Printer file; externally described; overflow indicator `*IN01`; formats HDRREC, DTLREC, FTRREC (`src/sqlrpgle/STMTGEN.SQLRPGLE:10`) |

LOANPF and PAYMTPF are not written to — the dynamic query is SELECT-only.

---

## Section 3 — Parameters

| Name | Direction | Type | Length | Meaning |
|------|-----------|------|--------|---------|
| CUSTID | IN | Packed | 7,0 | Customer ID for statement generation (`src/sqlrpgle/STMTGEN.SQLRPGLE:13,38`) |
| STMTMONTH | IN | Char | 7 | Statement month in format YYYY-MM (`src/sqlrpgle/STMTGEN.SQLRPGLE:14,39`) |
| FILTERTXT | IN | Char | 60 | Caller-supplied additional SQL filter clause concatenated directly into dynamic SQL (`src/sqlrpgle/STMTGEN.SQLRPGLE:15,40`) |

---

## Section 4 — Business logic

1. **Initialize host variables:** Sets HV_CUSTID and HV_MONTH from input parameters. (`src/sqlrpgle/STMTGEN.SQLRPGLE:43-44`)
2. **Retrieve customer header:** Executes parameterized SELECT on CUSTPF to obtain CUSTNM and CUSTAD. If SQLCODE ≠ 0, returns immediately. (`src/sqlrpgle/STMTGEN.SQLRPGLE:46-56`)
3. **Print statement header:** Writes HDRREC output record (customer name, address, literal "LOAN STATEMENT"). (`src/sqlrpgle/STMTGEN.SQLRPGLE:59; lines 117-119`)
4. **Build base query:** Constructs DYNBASE as a static string joining LOANPF and PAYMTPF, filtered by customer ID and statement month. The WHERE clause uses parameterized markers `?` for HV_CUSTID and HV_MONTH. (`src/sqlrpgle/STMTGEN.SQLRPGLE:63-70`)
5. **Inject FILTERTXT:** Concatenates `' AND ' + %TRIMR(FILTERTXT) + ' ORDER BY P.PAYDT'` onto DYNBASE to form DYNSTMT. FILTERTXT is received directly from the caller and is not validated, sanitized, or parameterized before concatenation. (`src/sqlrpgle/STMTGEN.SQLRPGLE:72-73`)
6. **Prepare statement:** Executes `EXEC SQL PREPARE STMTSTMT FROM :DYNSTMT`. If SQLCODE ≠ 0, returns. (`src/sqlrpgle/STMTGEN.SQLRPGLE:75-80`)
7. **Declare and open cursor:** Declares STMTCSR for the prepared statement; opens it with the two parameterized values HV_CUSTID and HV_MONTH. If SQLCODE ≠ 0 on open, returns. (`src/sqlrpgle/STMTGEN.SQLRPGLE:82-89`)
8. **Fetch and print detail rows:** Fetches rows in a DOW SQLCODE=0 loop, printing DTLREC for each row (loan ID, payment date, amounts). (`src/sqlrpgle/STMTGEN.SQLRPGLE:91-102`)
9. **Close cursor:** Executes CLOSE STMTCSR. SQLCODE after close is not treated as fatal (comment: "Non-fatal: cursor already processed"). (`src/sqlrpgle/STMTGEN.SQLRPGLE:104-108`)
10. **Print footer:** Writes FTRREC ("*** END OF STATEMENT ***"). (`src/sqlrpgle/STMTGEN.SQLRPGLE:110`)
11. **Termination:** Sets `*INLR = *ON`. (`src/sqlrpgle/STMTGEN.SQLRPGLE:112`)

---

## Section 5 — External calls

| Called object | Type | When | Purpose |
|---------------|------|------|---------|
| None | — | — | No external program or procedure calls are present in this source. |

---

## Section 6 — Database operations

### 6.1 Embedded SQL (for SQLRPGLE)

| Statement | Target | Parameterization | Notes |
|-----------|--------|------------------|-------|
| SELECT … INTO | CUSTPF | Fully parameterized (`:HV_CUSTID`) | Static; read-only |
| PREPARE | DYNSTMT | Partially parameterized — base WHERE uses `?` for CUSTID and MONTH; FILTERTXT is concatenated as raw text | See SQL injection analysis below |
| DECLARE CURSOR | STMTSTMT | — | For prepared dynamic statement |
| OPEN … USING | STMTCSR | Host variables `:HV_CUSTID`, `:HV_MONTH` | Parameter markers supply the two bound values |
| FETCH | STMTCSR | — | Read-only; no writes to any table |
| CLOSE | STMTCSR | — | Non-fatal if already closed |

**SQL injection analysis:**

DYNSTMT is constructed as:
```
DYNBASE + ' AND ' + %TRIMR(FILTERTXT) + ' ORDER BY P.PAYDT'
```
where FILTERTXT is an externally supplied 60-character string received as a parameter (`src/sqlrpgle/STMTGEN.SQLRPGLE:72-73`).

FILTERTXT is confirmed to be supplied by MAINMENU, where the user enters it via `SNDUSRMSG` interactive prompt (`src/cl/MAINMENU.CLLE:65-67`). This makes FILTERTXT **operator-controlled interactive input**.

Confirmed injection exposure: an operator can supply arbitrary SQL text in FILTERTXT that becomes part of the WHERE clause of the dynamic SELECT. Because the query is SELECT-only (joining LOANPF and PAYMTPF), the confirmed direct impact is limited to **unauthorized data disclosure** — reading loan and payment data beyond the intended customer/month scope. Write operations (INSERT, UPDATE, DELETE) cannot be injected into this specific SELECT statement through a WHERE clause injection alone in standard SQL, though secondary injection techniques (subqueries, UNION, etc.) may extend exposure.

The risk is real and confirmed from source evidence. Potential impact beyond unauthorized read cannot be fully bounded from the SELECT structure alone.

### 6.2 Native record-level access (for RPG/RPGLE)

Not applicable — all database access is via embedded SQL. STMTPRT is a printer file accessed via native output specifications (not database I/O).

---

## Section 7 — Dependencies

### 7.1 Compile-time

- CUSTPF — SQL table; fields CUSTNM, CUSTAD used. (`src/dds/CUSTPF.PF`)
- LOANPF — SQL table; fields LOANID, BALANC, CUSTID used in dynamic query. (`src/dds/LOANPF.PF`)
- PAYMTPF — SQL table; fields PAYDT, PAYAMT, INTAM, PRIAM, FEEAM, LOANID used in dynamic query. (`src/dds/PAYMTPF.PF`)
- STMTPRT — externally described printer file; record formats HDRREC, DTLREC, FTRREC resolved at compile time. No DDS source for STMTPRT is present in the workspace.

### 7.2 Bind-time

None identifiable — no service programs or binding directories declared.

### 7.3 Run-time

- CUSTPF, LOANPF, PAYMTPF — must exist in the job library list.
- STMTPRT — printer file must exist in the job library list or be overridden.
- SQL runtime environment — required for prepared statement and cursor operations.
- FILTERTXT — supplied by the calling program at runtime; confirmed as MAINMENU (`src/cl/MAINMENU.CLLE:65-69`).
- MAINMENU passes `&CUSTID` (not `&DATE`) for Customer ID in Option 4: `CALL PGM(STMTGEN) PARM(&CUSTID &STMTMONTH &FILTERTXT)` (`src/cl/MAINMENU.CLLE:68-69`).

---

## Section 8 — Financial-domain interpretation

**Confirmed behavior**

STMTGEN retrieves and prints payment history data from PAYMTPF (PAYAMT, INTAM, PRIAM, FEEAM) and current loan balance (BALANC) from LOANPF for a specified customer and month. It produces a printed financial statement from existing data; it does not calculate, accrue, allocate, or change any financial values.

**Financial interpretation**

This program provides **financial reporting** of existing loan and payment data. The amounts printed (payment total, fee portion, interest portion, principal portion, current balance) are reporting of already-computed data stored in LOANPF and PAYMTPF. No new financial calculation occurs within this program.

**Evidence**

- `src/sqlrpgle/STMTGEN.SQLRPGLE:63-70` — SELECT retrieves BALANC, PAYDT, PAYAMT, INTAM, PRIAM, FEEAM
- `src/sqlrpgle/STMTGEN.SQLRPGLE:122-129` — output specifications print the retrieved amounts
- No arithmetic operations on monetary values are present in this source

**Unknowns**

- Whether the statement is intended as a regulatory-grade document, an operational report, or a customer-facing document is not established by the source.
- Page overflow handling: `*IN01` is declared as OFLIND for STMTPRT but no overflow logic (EXSR or IF *IN01) is visible in the /free section. Whether overflow printing is handled is UNKNOWN.

**Validation needed**

- Is page overflow for multi-page statements handled? If STMTPRT wraps to a new page, the header is not reprinted by any visible logic.

---

## Section 9 — Modernization opportunities

**Section 9 governing principles:** Findings primarily concern the primary source. UNKNOWN execution context and UNKNOWN business intent do not become priorities.

`[HIGH] FILTERTXT directly concatenated into dynamic SQL without validation or parameterization — add input validation or replace the FILTERTXT mechanism with a parameterized approach — [IBM i requirement: NOT APPLICABLE]`
Benefit: security. Confirmed exposure: FILTERTXT is operator-supplied interactive input (`src/cl/MAINMENU.CLLE:65-67`) concatenated as raw SQL text into the WHERE clause of a SELECT over LOANPF and PAYMTPF. An operator can supply arbitrary SQL fragments to retrieve unauthorized loan and payment data beyond the intended scope. Evidence: `src/sqlrpgle/STMTGEN.SQLRPGLE:72-73`.

`[MEDIUM] No overflow handler for multi-page statements — implement a page-overflow subroutine or procedure that reprints the header when *IN01 is set — [IBM i requirement: NOT APPLICABLE]`
Benefit: reliability. The printer file declares `OFLIND(*IN01)` but no overflow action is visible in the /free logic. Long statements could produce output that wraps without a header on subsequent pages.

`[LOW] Fixed-format RPGLE with /free block — migrate entire source to fully free-form RPGLE — [IBM i requirement: NOT APPLICABLE]`
Benefit: consistent style, improved tooling.

`[LOW] PLIST/PARM parameter declaration — replace with a procedure prototype using EXTPGM for type-safe parameter passing — [IBM i requirement: NOT APPLICABLE]`
Benefit: compile-time type checking.

---

## Section 10 — Risks and open questions

### 10.1 Side effects observed

- Writes to STMTPRT printer file (spool file created). (`src/sqlrpgle/STMTGEN.SQLRPGLE:59, 97, 110`)
- No writes to any database table. All SQL is SELECT-only.
- No data areas, data queues, or submitted jobs.

### 10.2 Error and recovery behavior

- SQLCODE checked after customer SELECT, after PREPARE, and after OPEN. (`src/sqlrpgle/STMTGEN.SQLRPGLE:53, 77, 86`)
- SQLCODE after CLOSE is explicitly not treated as fatal. (`src/sqlrpgle/STMTGEN.SQLRPGLE:106-108`)
- No error handling for spool-file write failures (EXCEPT operations).
- No `MONITOR/ON-ERROR` blocks.
- SQLCODE after FETCH is used implicitly as the loop termination condition (DOW SQLCODE = 0).

### 10.3 Risks

- **Confirmed security exposure:** FILTERTXT is operator-supplied interactive input concatenated directly into the dynamic SQL WHERE clause without validation, sanitization, or parameterization. An operator can inject arbitrary SQL predicates to retrieve loan and payment data outside the intended customer/month scope. The confirmed impact is unauthorized data disclosure from LOANPF and PAYMTPF. (`src/sqlrpgle/STMTGEN.SQLRPGLE:72-73; src/cl/MAINMENU.CLLE:65-67`)
- **Potential risk:** Page overflow — if `*IN01` is set by the printer file during EXCEPT DTLREC and there is no overflow-handling routine, detail lines may continue without a header on the next page, producing a potentially confusing or unusable multi-page statement.
- **Potential risk:** If the PREPARE step produces a syntactically valid but semantically unintended SQL statement due to FILTERTXT injection, the cursor could return rows beyond the intended customer/month scope without raising a SQLCODE error.

### 10.4 Open questions

- Is the FILTERTXT injection exposure a known and accepted design choice (e.g., intended for trusted operator use only), or is it unintentional? (`VERIFY — business intent required`)
- Should FILTERTXT be validated against an allowlist of permitted SQL fragments before concatenation?
- What is the intended behavior when the statement spans multiple pages? Is the header expected to be reprinted?
- Is STMTPRT's DDS source available for review? Its record formats are not present in the workspace.
- Does the application restrict access to Option 4 (Statement) in MAINMENU to trusted operators? (`UNKNOWN`)
- IBM i compatibility for free-form RPG migration: `VERIFY` — confirm compiler PTF level in target environment.
