# Program: MAINMENU

**Source:** `src/cl/MAINMENU.CLLE`
**Program type:** CLLE (ILE CL)
**Last analyzed:** 2026-08-30

---

## Section 1 — Purpose

Provide the interactive application entry menu, prompting the operator to select customer maintenance, loan maintenance, payment processing, or statement generation, and dispatching to the corresponding program with the collected parameters.

---

## Section 2 — Files used

| File | Type | Access | Notes |
|------|------|--------|-------|
| None | — | — | MAINMENU does not declare or access any database files directly. All data access is through called programs. |

---

## Section 3 — Parameters

| Name | Direction | Type | Length | Meaning |
|------|-----------|------|--------|---------|
| None | — | — | MAINMENU takes no parameters. It is a standalone interactive entry point. (`src/cl/MAINMENU.CLLE:3`) |

---

## Section 4 — Business logic

1. **Declare variables:** Declares all local variables at program start: `&OPTION` (Char 1), `&CUSTID` (Dec 7,0), `&LOANID` (Dec 10,0), `&PAYID` (Dec 10,0), `&PAYAMT` (Dec 15,2), `&DATE` (Char 10), `&STMTMONTH` (Char 7), `&FILTERTXT` (Char 60), `&RETCD` (Char 1), `&MSGKEY` (Char 4). (`src/cl/MAINMENU.CLLE:7-16`)
2. **Menu prompt:** Issues `SNDUSRMSG` with options `1=Customers 2=Loans 3=Payment 4=Statement X=Exit`, accepting a single-character reply into `&OPTION`. (`src/cl/MAINMENU.CLLE:19-23`)
3. **Option 1 — Customer maintenance:** Prompts for Customer ID (reply captured into `&DATE` — see Section 10.3), calls `CUSTMNT` with mode `'I'` and `&CUSTID`. (`src/cl/MAINMENU.CLLE:26-32`)
4. **Option 2 — Loan maintenance:** Prompts for Loan ID (reply captured into `&DATE`), calls `LOANMST` with `&LOANID` and mode `'I'`. (`src/cl/MAINMENU.CLLE:35-40`)
5. **Option 3 — Payment processing:** Prompts for Payment ID (→ `&PAYID`), Loan ID (→ `&LOANID`), Amount (→ `&PAYAMT`), and Payment Date (→ `&DATE`); calls `PAYAPPL` with `&PAYID &LOANID &PAYAMT &DATE &RETCD`. (`src/cl/MAINMENU.CLLE:43-56`)
6. **Option 4 — Statement generation:** Prompts for Customer ID (reply captured into `&DATE`), Statement month (→ `&STMTMONTH`), and Filter text (→ `&FILTERTXT`); calls `STMTGEN` with `&CUSTID &STMTMONTH &FILTERTXT`. (`src/cl/MAINMENU.CLLE:59-70`)
7. **Loop control:** After each option's ENDDO, checks `IF &OPTION *NE 'X'` and returns to MAINLOOP label. The menu repeats until the operator enters `X`. (`src/cl/MAINMENU.CLLE:76`)
8. **Termination:** `ENDPGM` at line 78 ends the program when `&OPTION = 'X'`.

---

## Section 5 — External calls

| Called object | Type | When | Purpose |
|---------------|------|------|---------|
| CUSTMNT | Program (CALL) | Option 1 selected | Customer master maintenance — passes mode `'I'` and `&CUSTID` (`src/cl/MAINMENU.CLLE:30`) |
| LOANMST | Program (CALL) | Option 2 selected | Loan master maintenance — passes `&LOANID` and mode `'I'` (`src/cl/MAINMENU.CLLE:38`) |
| PAYAPPL | Program (CALL) | Option 3 selected | Payment application — passes `&PAYID &LOANID &PAYAMT &DATE &RETCD` (`src/cl/MAINMENU.CLLE:53-54`) |
| STMTGEN | Program (CALL) | Option 4 selected | Statement generation — passes `&CUSTID &STMTMONTH &FILTERTXT` (`src/cl/MAINMENU.CLLE:68-69`) |

All calls use ILE CL `CALL PGM(…)` syntax. Each call is followed by `MONMSG MSGID(CPF0000)` which monitors for all CPF escape messages. (`src/cl/MAINMENU.CLLE:31, 39, 55, 70`)

---

## Section 6 — Database operations

### 6.1 Embedded SQL (for SQLRPGLE)

Not applicable — MAINMENU is a CLLE program with no embedded SQL.

### 6.2 Native record-level access (for RPG/RPGLE)

Not applicable — MAINMENU is a CLLE program with no native record-level access.

---

## Section 7 — Dependencies

### 7.1 Compile-time

- No copy members, externally described files, or SQL declarations.
- `DCLPRCOPT DFTACTGRP(*YES)` compiled into the CL procedure options. (`src/cl/MAINMENU.CLLE:5`)

### 7.2 Bind-time

None identifiable — no service programs or binding directories declared.

### 7.3 Run-time

- CUSTMNT — must exist in the job library list.
- LOANMST — must exist in the job library list.
- PAYAPPL — must exist in the job library list.
- STMTGEN — must exist in the job library list.
- Interactive job environment — MAINMENU uses `SNDUSRMSG` which requires an interactive job or a job capable of receiving inquiry messages.

---

## Section 8 — Financial-domain interpretation

No financial-domain logic detected in this program.

MAINMENU is an interactive dispatch menu. It collects operator input and calls other programs. It does not calculate, allocate, accrue, update, or report any financial values. Financial processing is entirely delegated to CUSTMNT, LOANMST, PAYAPPL, INTCALC, and STMTGEN.

Context: MAINMENU's Option 3 passes the correct PAYAPPL parameters — Payment ID (`&PAYID`), Loan ID (`&LOANID`), Amount (`&PAYAMT`), and Date (`&DATE`) — as confirmed at `src/cl/MAINMENU.CLLE:53-54`.

---

## Section 9 — Modernization opportunities

**Section 9 governing principles:** Findings primarily concern the primary source. UNKNOWN execution context does not become a priority. `DFTACTGRP(*YES)` alone is not sufficient for a prioritized finding.

`[LOW] MONMSG CPF0000 after every CALL and SNDUSRMSG suppresses all escape messages without any action — replace with specific message identifiers or add diagnostic logging — [IBM i requirement: NOT APPLICABLE]`
Benefit: observability. Currently all call failures are silently ignored; a failed call to PAYAPPL (e.g., program not found, abnormal termination) produces no user notification and no audit trail from MAINMENU.

`[LOW] Input collection uses &DATE as the reply variable for Customer ID prompts in Options 1 and 4 — rename or use the correct typed variable — [IBM i requirement: NOT APPLICABLE]`
Benefit: readability and correctness. In Options 1 and 4, `SNDUSRMSG … MSGRPY(&DATE)` is used to collect the Customer ID, but `&DATE` is a Char(10) field intended for dates, not customer IDs. The collected value is not transferred to `&CUSTID` before the CALL; CUSTMNT and STMTGEN receive `&CUSTID` which retains its prior or initial value. See Section 10.3.

`[LOW] Interactive design using SNDUSRMSG — consider migrating to a display-file-driven menu for richer UX and better control flow — [IBM i requirement: NOT APPLICABLE]`
Benefit: maintainability, user experience, ability to validate input before dispatch.

`VERIFY — execution context required` — `DCLPRCOPT DFTACTGRP(*YES)` is present at `src/cl/MAINMENU.CLLE:5`. This is a technical characteristic of MAINMENU's compilation. The concrete runtime impact on called programs (CUSTMNT, LOANMST, PAYAPPL, STMTGEN) depends on their own activation-group settings, the job configuration, and commitment-control configuration. This cannot be established from MAINMENU alone. No modernization priority is assigned to the DFTACTGRP setting based on this evidence alone.

---

## Section 10 — Risks and open questions

### 10.1 Side effects observed

- Calls CUSTMNT — which writes, updates, or deletes CUSTPF records.
- Calls LOANMST — which writes and updates LOANPF records and calls INTCALC.
- Calls PAYAPPL — which updates LOANPF, inserts PAYMTPF, and commits a unit of work.
- Calls STMTGEN — which writes to STMTPRT (spool file).
- No direct database writes, data-area updates, or data-queue writes by MAINMENU itself.

### 10.2 Error and recovery behavior

- All `CALL` and `SNDUSRMSG` statements are followed by `MONMSG MSGID(CPF0000)`. This monitors all CPF escape messages and takes no action — errors are silently absorbed. (`src/cl/MAINMENU.CLLE:24, 29, 31, 37, 39, 45, 47, 49, 52, 55, 70`)
- No `GOTO` on error, no `SNDPGMMSG`, no logging. Failed calls to PAYAPPL or any other program are invisible to MAINMENU and its operator.
- `&RETCD` is populated by PAYAPPL but is never checked by MAINMENU after the call returns. (`src/cl/MAINMENU.CLLE:53-55`)

### 10.3 Risks

- **Potential correctness issue:** In Options 1 and 4, `SNDUSRMSG … MSGRPY(&DATE)` collects the operator's Customer ID response into `&DATE` (Char 10), not into `&CUSTID` (Dec 7,0). The subsequent `CALL PGM(CUSTMNT) PARM('I' &CUSTID)` and `CALL PGM(STMTGEN) PARM(&CUSTID &STMTMONTH &FILTERTXT)` pass `&CUSTID`, which is the declared Dec(7,0) variable that has not been populated from the prompt. The customer selection behavior depends on what value `&CUSTID` holds at that point. This could result in CUSTMNT and STMTGEN receiving a zero or stale Customer ID. (`src/cl/MAINMENU.CLLE:27-30, 60-69`)
- **Potential risk:** In Options 2, `SNDUSRMSG … MSGRPY(&DATE)` is also used to collect Loan ID, similarly bypassing `&LOANID`. (`src/cl/MAINMENU.CLLE:36-38`) However, LOANMST is called with `&LOANID`, not `&DATE`.
- **Silent error absorption:** `MONMSG CPF0000` with no action means any program failure (e.g., PAYAPPL returns with an unhandled exception) is invisible to the operator. `&RETCD` from PAYAPPL is never inspected.
- **FILTERTXT passed unsanitized to STMTGEN:** The operator's free-text response to the "Filter text" prompt is passed directly to STMTGEN without restriction. This is the confirmed source of STMTGEN's SQL injection exposure. (`src/cl/MAINMENU.CLLE:65-69`)

### 10.4 Open questions

- Is the use of `&DATE` as the reply variable for Customer ID prompts in Options 1 and 4 a known bug, or is there a mechanism outside this source that transfers the value to `&CUSTID`? (`UNKNOWN — likely a defect`)
- Is the use of `&DATE` as the reply variable for Loan ID in Option 2 intentional? (`UNKNOWN`)
- Should `&RETCD` from PAYAPPL be checked and surfaced to the operator after payment processing? (`VERIFY — business intent required`)
- Is there a requirement to restrict which operators can access each menu option? (`UNKNOWN`)
- `DFTACTGRP(*YES)` in DCLPRCOPT: what is the intended activation group for MAINMENU in the production environment? Does it affect the activation group of called programs? (`VERIFY — execution context required`)
- IBM i compatibility for any planned migration (e.g., display-file menu): `VERIFY` — confirm target environment.
