# FINOVA End-to-End Payment Application Sequence

**Diagram type:** Sequence  
**Scope:** MAINMENU.CLLE → PAYAPPL.SQLRPGLE → INTCALC.SQLRPGLE → PAYMTPF (Db2)  
**Last generated:** 2026-08-30  
**Source files analyzed:** 4

---

**Payment allocation waterfall: fees → interest → principal, based on
evidence in PAYAPPL.SQLRPGLE (waterfall comment block and allocation logic).**

**Financial interpretation (CONFIRMED):** `PAYAPPL` applies an incoming payment
amount in the following sequence: (1) outstanding fees (`FEEDUE`), (2) accrued
interest (`INTDUE`, refreshed via `INTCALC`), (3) principal balance (`BALANC`).
This order is stated explicitly in the source comment block at lines 86–88 and
implemented step-by-step at lines 91–120. The interest amount is computed by
calling `INTCALC` (simple interest, daily accrual, Actual/365 day-count — confirmed
at `src/sqlrpgle/INTCALC.SQLRPGLE:4`). The payment is committed as a single unit
of work; rollback occurs on any UPDATE or final STATUS UPDATE failure.
If the resulting principal balance reaches zero, the loan STATUS is set to `'P'`
(paid off). No delinquency logic, penalty interest, or grace-period behavior is
present in the analyzed scope.

---

```mermaid
sequenceDiagram
    participant User as User
    participant MAINMENU as MAINMENU (CLLE)
    participant PAYAPPL as PAYAPPL (SQLRPGLE)
    participant INTCALC as INTCALC (SQLRPGLE)
    participant LOANPF as LOANPF (Db2)
    participant PAYMTPF as PAYMTPF (Db2)

    User->>MAINMENU: Select option 3 (Payment)
    MAINMENU->>User: Prompt PaymentID, LoanID, Amount, Date
    User-->>MAINMENU: Supply PAYID, LOANID, PAYAMT, DATE
    MAINMENU->>PAYAPPL: CALL PAYAPPL(PAYID, LOANID, PAYAMT, DATE, RETCD)

    PAYAPPL->>LOANPF: SELECT BALANC, FEEDUE, INTDUE, STATUS WHERE LOANID=:HV_LOANID
    LOANPF-->>PAYAPPL: Return loan row (WKBALANC, WKFEEDUE, WKINTDUE, WKSTATUS)

    alt STATUS <> 'A'
        PAYAPPL-->>MAINMENU: RETCD = 'S' (inactive loan)
    else STATUS = 'A'
        PAYAPPL->>INTCALC: CALLP INTCALC(LOANID, PAYDT, ACCRUED)
        INTCALC->>LOANPF: SELECT BALANC, INTRAT, INTDUE, ACCRDT, STATUS WHERE LOANID=:HV_LOANID
        LOANPF-->>INTCALC: Return loan row for accrual
        INTCALC->>LOANPF: SET :WKCALCDT = DATE(:HV_CALCDT)
        INTCALC->>LOANPF: SET :WKDAYS = DAYS(:WKCALCDT) - DAYS(:WKACCRDT)
        INTCALC-->>PAYAPPL: Return ACCRUED (WKINTDUE + new_interest)

        Note over PAYAPPL: Waterfall step 1: allocate to fees (FEEDUE)
        Note over PAYAPPL: Waterfall step 2: allocate remainder to interest (INTDUE)
        Note over PAYAPPL: Waterfall step 3: allocate remainder to principal (BALANC)

        PAYAPPL->>LOANPF: UPDATE LOANPF SET BALANC, FEEDUE, INTDUE, ACCRDT WHERE LOANID=:HV_LOANID
        LOANPF-->>PAYAPPL: SQL update result (SQLCODE)

        alt UPDATE fails (SQLCODE <> 0)
            PAYAPPL->>LOANPF: ROLLBACK
            PAYAPPL-->>MAINMENU: RETCD = 'E'
        else UPDATE succeeds
            PAYAPPL->>PAYMTPF: INSERT INTO PAYMTPF (PAYID, LOANID, PAYDT, PAYAMT, FEEAM, INTAM, PRIAM)
            PAYMTPF-->>PAYAPPL: SQL insert result (SQLCODE)

            opt WKBALANC = 0 (loan paid off)
                PAYAPPL->>LOANPF: UPDATE LOANPF SET STATUS = 'P' WHERE LOANID=:HV_LOANID
                LOANPF-->>PAYAPPL: SQL update result (SQLCODE)
                alt STATUS UPDATE fails
                    PAYAPPL->>LOANPF: ROLLBACK
                    PAYAPPL-->>MAINMENU: RETCD = 'E'
                end
            end

            PAYAPPL->>LOANPF: COMMIT
            PAYAPPL-->>MAINMENU: RETCD = '0' (success)
        end
    end

    MAINMENU-->>User: Return result
```

## Legend

| Notation | Meaning |
|----------|---------|
| `->>` | Synchronous call or database operation |
| `-->>` | Return of control or data to caller |
| `alt` | Conditional branch supported by source evidence |
| `opt` | Optional step executed only under a specific condition |
| `Note` | Inline documentation of waterfall allocation steps |
| `LOANPF (Db2)` | Physical file accessed via embedded SQL — not a program |
| `PAYMTPF (Db2)` | Physical file accessed via embedded SQL — not a program |

---

## Evidence

### Source files analyzed

| File | Lines |
|------|-------|
| `src/cl/MAINMENU.CLLE` | 43–55 |
| `src/sqlrpgle/PAYAPPL.SQLRPGLE` | 1–165 |
| `src/sqlrpgle/INTCALC.SQLRPGLE` | 1–97 |
| `src/dds/LOANPF.PF` | 1–25 (data store definition) |
| `src/dds/PAYMTPF.PF` | 1–18 (data store definition) |

### Interaction evidence

| Interaction | Evidence |
|------------|---------|
| User selects option 3 | `src/cl/MAINMENU.CLLE:43` — `IF COND(&OPTION *EQ '3')` |
| MAINMENU prompts user | `src/cl/MAINMENU.CLLE:44-52` — four `SNDUSRMSG MSGTYPE(*INQ)` prompts for PAYID, LOANID, PAYAMT, DATE |
| MAINMENU calls PAYAPPL | `src/cl/MAINMENU.CLLE:53-54` — `CALL PGM(PAYAPPL) PARM(&PAYID &LOANID &PAYAMT &DATE &RETCD)` |
| PAYAPPL SELECT LOANPF | `src/sqlrpgle/PAYAPPL.SQLRPGLE:62-66` — `EXEC SQL SELECT BALANC, FEEDUE, INTDUE, STATUS INTO ... FROM LOANPF WHERE LOANID = :HV_LOANID` |
| STATUS check | `src/sqlrpgle/PAYAPPL.SQLRPGLE:74-78` — `IF WKSTATUS <> 'A'; RETCD = 'S'; ... RETURN; ENDIF` |
| PAYAPPL calls INTCALC | `src/sqlrpgle/PAYAPPL.SQLRPGLE:43-46` (prototype: `INTCALC PR EXTPGM('INTCALC')`); `src/sqlrpgle/PAYAPPL.SQLRPGLE:81` — `CALLP INTCALC(LOANID : PAYDT : ACCRUED)` |
| INTCALC SELECT LOANPF | `src/sqlrpgle/INTCALC.SQLRPGLE:45-49` — `EXEC SQL SELECT BALANC, INTRAT, INTDUE, ACCRDT, STATUS INTO ... FROM LOANPF WHERE LOANID = :HV_LOANID` |
| INTCALC date conversion | `src/sqlrpgle/INTCALC.SQLRPGLE:66-67` — `EXEC SQL SET :WKCALCDT = DATE(:HV_CALCDT)` |
| INTCALC days computation | `src/sqlrpgle/INTCALC.SQLRPGLE:76-77` — `EXEC SQL SET :WKDAYS = DAYS(:WKCALCDT) - DAYS(:WKACCRDT)` |
| INTCALC returns ACCRUED | `src/sqlrpgle/INTCALC.SQLRPGLE:87-93` — interest formula; `ACCRUED = WKINTDUE + WKNEWINT` |
| Waterfall comment block | `src/sqlrpgle/PAYAPPL.SQLRPGLE:86-88` — `// Waterfall: fees -> interest -> principal` |
| Waterfall step 1 (fees) | `src/sqlrpgle/PAYAPPL.SQLRPGLE:91-100` — fee allocation to `FEEAM`; `WKFEEDUE` reduced |
| Waterfall step 2 (interest) | `src/sqlrpgle/PAYAPPL.SQLRPGLE:102-111` — interest allocation to `INTAM`; `WKINTDUE` reduced |
| Waterfall step 3 (principal) | `src/sqlrpgle/PAYAPPL.SQLRPGLE:113-120` — principal allocation to `PRIAM`; `WKBALANC` reduced (capped at current balance) |
| UPDATE LOANPF balances | `src/sqlrpgle/PAYAPPL.SQLRPGLE:123-129` — `EXEC SQL UPDATE LOANPF SET BALANC, FEEDUE, INTDUE, ACCRDT WHERE LOANID=:HV_LOANID` |
| ROLLBACK on UPDATE failure | `src/sqlrpgle/PAYAPPL.SQLRPGLE:131-136` — `IF SQLCODE <> 0; EXEC SQL ROLLBACK; RETCD = 'E'; RETURN` |
| INSERT PAYMTPF | `src/sqlrpgle/PAYAPPL.SQLRPGLE:139-143` — `EXEC SQL INSERT INTO PAYMTPF (PAYID, LOANID, PAYDT, PAYAMT, FEEAM, INTAM, PRIAM) VALUES (...)` |
| Loan paid-off check | `src/sqlrpgle/PAYAPPL.SQLRPGLE:146` — `IF WKBALANC = 0` |
| STATUS = 'P' UPDATE | `src/sqlrpgle/PAYAPPL.SQLRPGLE:147-150` — `EXEC SQL UPDATE LOANPF SET STATUS = 'P' WHERE LOANID=:HV_LOANID` |
| ROLLBACK on STATUS failure | `src/sqlrpgle/PAYAPPL.SQLRPGLE:151-156` — `IF SQLCODE <> 0; EXEC SQL ROLLBACK; RETCD = 'E'; RETURN` |
| COMMIT | `src/sqlrpgle/PAYAPPL.SQLRPGLE:160` — `EXEC SQL COMMIT` |
| Success return | `src/sqlrpgle/PAYAPPL.SQLRPGLE:162` — `RETCD = '0'` |

### INFERRED relationships

None. All interactions are directly supported by source evidence.

### UNKNOWN references

None. All participants are present within the analyzed scope.

### External references

None. All programs and data stores are within the FINOVA `src/` scope.
