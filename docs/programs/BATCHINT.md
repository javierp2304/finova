# Program: BATCHINT

**Source:** `src/cl/BATCHINT.CLLE`
**Program type:** CLLE (ILE CL)
**Last analyzed:** 2026-08-30

---

## Section 1 — Purpose

Perform the nightly batch accrued-interest calculation for all active loans by iterating over LOANLF1 (restricted to STATUS = `A` by OPNQRYF), calling INTCALC for each loan with an ISO-format calculation date derived from the system date.

---

## Section 2 — Files used

| File | Type | Access | Notes |
|------|------|--------|-------|
| LOANLF1 | LF | Input | Declared via `DCLF FILE(LOANLF1) OPNID(LN)`; records received via `RCVF OPNID(LN)`. Logical file over LOANPF; key: STATUS, CUSTID. (`src/cl/BATCHINT.CLLE:6; src/dds/LOANLF1.LF`) |

LOANLF1 is confirmed as a logical file from `src/dds/LOANLF1.LF`. The underlying physical file is LOANPF (`src/dds/LOANLF1.LF:5`).

---

## Section 3 — Parameters

| Name | Direction | Type | Length | Meaning |
|------|-----------|------|--------|---------|
| None | — | — | BATCHINT takes no parameters. It is a standalone batch program. (`src/cl/BATCHINT.CLLE:4`) |

---

## Section 4 — Business logic

1. **Obtain system date:** Issues `RTVSYSVAL SYSVAL(QDATE) RTNVAR(&SYSTMDT)` to retrieve the current system date into `&SYSTMDT` (Char 6, system value format). (`src/cl/BATCHINT.CLLE:16-17`)
2. **Convert to ISO format:** Issues `CVTDAT DATE(&SYSTMDT) TOVAR(&TODAY) FROMFMT(*SYSVAL) TOFMT(*ISO) TOSEP(-)` to convert the system date to ISO format YYYY-MM-DD in `&TODAY` (Char 10). No century prefix is hard-coded; the conversion uses `FROMFMT(*SYSVAL)` which derives the format from the system value QDATFMT. (`src/cl/BATCHINT.CLLE:19-21`)
3. **Set calculation date:** Assigns `&CALCDT = &TODAY`. (`src/cl/BATCHINT.CLLE:23`)
4. **Override and open query:** Issues `OVRDBF FILE(LOANLF1) SHARE(*YES)` and `OPNQRYF FILE((LOANLF1)) QRYSLT('STATUS *EQ ''A''') KEYFLD((STATUS)(CUSTID))` to restrict the file read to active loans only, ordered by STATUS and CUSTID. (`src/cl/BATCHINT.CLLE:26-31`)
5. **Read loop (READLOOP):** Issues `RCVF OPNID(LN)` to read the next record. If CPF0864 (end of file) is received, jumps to ENDLOOP. Other CPF0000 messages are monitored but produce no action. (`src/cl/BATCHINT.CLLE:34-36`)
6. **Transfer loan ID:** Assigns `&LOANID = &LN_LOANID` — copies the loan ID from the file field variable into the local variable for the INTCALC call. (`src/cl/BATCHINT.CLLE:38`)
7. **Call INTCALC:** Issues `CALL PGM(INTCALC) PARM(&LOANID &CALCDT &ACCRUED)`. If INTCALC fails (CPF0000 received), logs the failure as a skip comment and jumps back to READLOOP to process the next loan. (`src/cl/BATCHINT.CLLE:40-44`)
8. **Continue loop:** `GOTO CMDLBL(READLOOP)` to process the next record unconditionally after a successful INTCALC call. (`src/cl/BATCHINT.CLLE:46`)
9. **End of file (ENDLOOP):** Closes the open query file (`CLOF OPNID(LOANLF1)`) and deletes the override (`DLTOVR FILE(LOANLF1)`). (`src/cl/BATCHINT.CLLE:49-53`)
10. **Termination:** `ENDPGM`. (`src/cl/BATCHINT.CLLE:55`)

---

## Section 5 — External calls

| Called object | Type | When | Purpose |
|---------------|------|------|---------|
| INTCALC | Program (CALL) | For each active loan record in READLOOP | Calculate accrued interest for the loan as of the current ISO date (`src/cl/BATCHINT.CLLE:40`) |

INTCALC is called via ILE CL `CALL PGM(INTCALC)`. Parameters: `&LOANID` (Dec 10,0), `&CALCDT` (Char 10, ISO YYYY-MM-DD), `&ACCRUED` (Dec 15,2). The call is followed by `MONMSG CPF0000 EXEC(DO) … GOTO READLOOP … ENDDO` — if INTCALC fails for any reason, the error is swallowed and processing continues with the next loan. (`src/cl/BATCHINT.CLLE:41-44`)

---

## Section 6 — Database operations

### 6.1 Embedded SQL (for SQLRPGLE)

Not applicable — BATCHINT is a CLLE program with no embedded SQL.

### 6.2 Native record-level access (for RPG/RPGLE)

| Operation | File / OPNID | Key / Selection | Commitment control |
|-----------|-------------|----------------|--------------------|
| RCVF | LOANLF1 / LN | Sequential; restricted to STATUS='A' by OPNQRYF | UNKNOWN — no STRCMTCTL or commitment control commands visible in this source |

BATCHINT reads LOANLF1 sequentially. It does not write to any file. All database modifications resulting from the batch run would be made by INTCALC — but confirmed: INTCALC performs only a read-only SELECT (`src/sqlrpgle/INTCALC.SQLRPGLE`). No database writes occur as a result of BATCHINT's execution.

---

## Section 7 — Dependencies

### 7.1 Compile-time

- LOANLF1 — logical file declared via `DCLF`; field variable `&LN_LOANID` derived from the declared file's LOANID field. (`src/dds/LOANLF1.LF`)
- ILE CL compiler — for CLLE source.

### 7.2 Bind-time

None identifiable — no service programs or binding directories declared.

### 7.3 Run-time

- LOANLF1 — logical file must exist in the job library list. (`src/dds/LOANLF1.LF`)
- LOANPF — underlying physical file of LOANLF1; must exist in the library list. (`src/dds/LOANPF.PF`)
- INTCALC — external program; must exist in the job library list. (`src/sqlrpgle/INTCALC.SQLRPGLE`)
- QDATE — IBM i system value; must be set correctly in the operating environment.
- QDATFMT — IBM i system value; determines the format assumed by `FROMFMT(*SYSVAL)` in the CVTDAT command.
- Job scheduler or operator — BATCHINT is a standalone program with no internal scheduling; it must be submitted to batch by an external scheduler or operator.

---

## Section 8 — Financial-domain interpretation

**Confirmed behavior**

BATCHINT deliberately orchestrates a nightly accrued-interest calculation for all active loans. It iterates over LOANLF1 (restricted to STATUS='A'), calls INTCALC for each loan with the current ISO date as the calculation date, and receives ACCRUED back into `&ACCRUED`. (`src/cl/BATCHINT.CLLE:34-46`)

**Financial interpretation**

This program is a **financial orchestration batch process**. It drives the nightly interest accrual run by invoking INTCALC for every active loan. The financial calculation itself (simple interest, Actual/365, daily accrual) is performed inside INTCALC.

**Evidence**

- `src/cl/BATCHINT.CLLE:1-2` — header comment explicitly states "Nightly Batch: Calculate Accrued Interest for Active Loans"
- `src/cl/BATCHINT.CLLE:29-31` — OPNQRYF restricts to STATUS='A' (active loans only)
- `src/cl/BATCHINT.CLLE:40` — CALL PGM(INTCALC) with loan ID, calculation date, and ACCRUED output

**Confirmed non-persistence of ACCRUED:**

The `&ACCRUED` variable receives the value returned by INTCALC but is not used after the call returns — it is not written to any file, passed to another program, or logged. (`src/cl/BATCHINT.CLLE:40-46`)

This is an observed behavior. The FINOVA application task instructions confirm that BATCHINT **intentionally does not persist ACCRUED**. The desired business intent for this design — whether INTCALC is expected to self-persist results, whether a subsequent process reads INTDUE directly, or whether the batch run is used purely to verify or warm SQL caches — is UNKNOWN from this source alone.

Per the finalized skill guardrails: observed behavior + UNKNOWN business intent → placed in Section 10.4 as a validation question, not a prioritized finding.

`VERIFY — business intent required` — why does BATCHINT call INTCALC but not persist the returned ACCRUED value?

**Unknowns**

- Whether any downstream process reads INTDUE directly from LOANPF (as updated by LOANMST or PAYAPPL) rather than from the BATCHINT-driven ACCRUED value.
- Whether the nightly batch is intended to update LOANPF.INTDUE and LOANPF.ACCRDT as a precursor to statement generation or payment processing, or whether PAYAPPL's on-demand INTCALC call makes the batch run redundant for payment purposes.
- Whether BATCHINT failures (INTCALC errors for individual loans) are reported or tracked beyond the inline `GOTO READLOOP` skip.

**Validation needed**

- What is the expected downstream consumer of the INTCALC results produced by BATCHINT?
- Is BATCHINT expected to update LOANPF.INTDUE? If so, how?
- Is the nightly batch designed as an audit/validation run or as an active balance-update mechanism?

---

## Section 9 — Modernization opportunities

**Section 9 governing principles:** Findings primarily concern the primary source. UNKNOWN business intent (ACCRUED non-persistence) does not become HIGH/MEDIUM/LOW. `VERIFY — business intent required` is not a prioritized finding.

`[LOW] MONMSG CPF0000 after INTCALC call suppresses all errors silently — replace with specific message handling and/or logging for failed INTCALC calls — [IBM i requirement: NOT APPLICABLE]`
Benefit: observability. Currently, an INTCALC failure for any loan is silently skipped. There is no audit trail of which loans failed and why. A production batch run could silently skip all loans if INTCALC is unavailable.

`[LOW] MONMSG CPF0000 after RTVSYSVAL and CVTDAT — if these commands fail, &CALCDT could be blank or contain invalid data; consider explicit error handling with SNDPGMMSG — [IBM i requirement: NOT APPLICABLE]`
Benefit: reliability. If RTVSYSVAL or CVTDAT fails silently, INTCALC would be called with an invalid calculation date for every loan.

`[LOW] OPNQRYF for file selection — consider replacing with a SQL-based approach (SQLRPGLE or QMQRY) for portability and tooling — [IBM i requirement: VERIFY]`
Benefit: maintainability. OPNQRYF is a legacy IBM i technique; SQL-based batch processing is more portable and easier to unit-test.

`VERIFY — business intent required` — ACCRUED is returned by INTCALC but never persisted. Whether this is the intended design (calculation-only pass) or an incomplete implementation cannot be determined from this source alone. Placed in Section 10.4 without a priority.

---

## Section 10 — Risks and open questions

### 10.1 Side effects observed

- BATCHINT itself writes to no files. `&ACCRUED` is populated by INTCALC but not persisted.
- `OVRDBF` — creates a database file override for LOANLF1 in the job. (`src/cl/BATCHINT.CLLE:26-27`)
- `OPNQRYF` — opens a query over LOANLF1 with STATUS='A' selection. (`src/cl/BATCHINT.CLLE:29-31`)
- `CLOF` — closes the open query file at end of processing. (`src/cl/BATCHINT.CLLE:49`)
- `DLTOVR` — deletes the LOANLF1 override. (`src/cl/BATCHINT.CLLE:52`)
- INTCALC is called once per active loan — INTCALC performs a read-only SELECT against LOANPF; no writes. (`src/sqlrpgle/INTCALC.SQLRPGLE`)

### 10.2 Error and recovery behavior

- `RTVSYSVAL` failure: `MONMSG CPF0000` — silently absorbed. If `&SYSTMDT` is not populated, `&CALCDT` would be blank or contain prior value. (`src/cl/BATCHINT.CLLE:17`)
- `CVTDAT` failure: `MONMSG CPF0000` — silently absorbed. If `&TODAY` is not populated, `&CALCDT` would be blank. (`src/cl/BATCHINT.CLLE:21`)
- `OVRDBF` failure: `MONMSG CPF0000` — silently absorbed. (`src/cl/BATCHINT.CLLE:27`)
- `OPNQRYF` failure: `MONMSG CPF0000` — silently absorbed. The RCVF loop would then read from an unfiltered or un-opened file; behavior is unpredictable. (`src/cl/BATCHINT.CLLE:31`)
- EOF handling: `RCVF` triggers CPF0864 on end of file → `GOTO ENDLOOP`. (`src/cl/BATCHINT.CLLE:35`)
- INTCALC failure: `MONMSG CPF0000 EXEC(DO) GOTO READLOOP ENDDO` — the failing loan is skipped and the loop continues. No logging or error count. (`src/cl/BATCHINT.CLLE:41-44`)
- `CLOF` and `DLTOVR` failures: `MONMSG CPF0000` — silently absorbed. (`src/cl/BATCHINT.CLLE:50, 53`)
- No rollback logic present (none applicable — no database writes in this program).

### 10.3 Risks

- **Potential risk:** If `RTVSYSVAL` or `CVTDAT` fails silently, `&CALCDT` could be blank or invalid. INTCALC would be called with an invalid CALCDATE for every active loan in the batch run, potentially returning WKINTDUE (stored value) or 0 for all loans without any error notification.
- **Potential risk:** If `OPNQRYF` fails silently, `RCVF` may operate on an unfiltered LOANLF1, processing inactive and paid loans as well as active ones.
- **Confirmed non-persistence:** The `&ACCRUED` value returned by INTCALC is not written to any file. Whether this represents a design intent (pure calculation pass) or an incomplete implementation is UNKNOWN. No prioritized finding is assigned while business intent is unestablished.
- **Potential risk:** There is no audit trail for INTCALC call failures. A loan that repeatedly fails INTCALC processing during nightly batch runs would be silently skipped each night with no notification or counter.

### 10.4 Open questions

- Why does BATCHINT call INTCALC but not persist the returned `&ACCRUED` value? Is this a deliberate design (e.g., INTCALC updates LOANPF internally, or a downstream process reads INTDUE), or is BATCHINT incomplete? (`VERIFY — business intent required`)
- If BATCHINT is intended to update LOANPF.INTDUE and LOANPF.ACCRDT, what program or mechanism is responsible for that update?
- What is the expected behavior if `RTVSYSVAL` or `CVTDAT` fails? Should BATCHINT abort or continue with a default date?
- What is the expected behavior if `OPNQRYF` fails? Should the batch abort?
- Should INTCALC failures for individual loans be logged (e.g., to a message queue, joblog, or error file) rather than silently skipped?
- What is the job description and library list used when BATCHINT runs in production? This affects which LOANLF1 and INTCALC are resolved.
- Is BATCHINT submitted via a job scheduler? What is the intended execution time relative to PAYAPPL and LOANMST processing windows?
- IBM i compatibility for any OPNQRYF modernization: `VERIFY` — confirm target environment and whether OPNQRYF is deprecated in the target OS version.
