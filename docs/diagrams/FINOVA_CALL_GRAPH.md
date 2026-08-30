# FINOVA Codebase-Wide Call Graph

**Diagram type:** Call graph  
**Scope:** All program files under `src/` (RPGLE, SQLRPGLE, CL) — 7 programs  
**Last generated:** 2026-08-30  
**Source files analyzed:** 7

---

```mermaid
flowchart LR
    MAINMENU([MAINMENU])
    BATCHINT([BATCHINT])
    CUSTMNT[CUSTMNT]
    LOANMST[LOANMST]
    PAYAPPL[PAYAPPL]
    INTCALC[INTCALC]
    STMTGEN[STMTGEN]

    MAINMENU -->|CALL option 1| CUSTMNT
    MAINMENU -->|CALL option 2| LOANMST
    MAINMENU -->|CALL option 3| PAYAPPL
    MAINMENU -->|CALL option 4| STMTGEN

    BATCHINT -->|CALL per active loan| INTCALC

    LOANMST -->|CALL SR_ADD| INTCALC
    LOANMST -->|CALL SR_UPD| INTCALC

    PAYAPPL -->|CALLP EXTPGM| INTCALC
```

## Legend

| Shape | Meaning |
|-------|---------|
| `([NAME])` | CL program (CLLE) |
| `[NAME]` | RPG/SQLRPGLE program (RPGLE / SQLRPGLE) |
| `-->` | Static program call |
| `-->|CALLP EXTPGM|` | Resolved prototyped external-program call (`CALLP` resolved via `EXTPGM` prototype) |

All edges in this diagram represent static, resolvable program calls confirmed by source evidence.  
No dynamic (`-.->`) or unresolved (`UNKNOWN`) calls were found in the analyzed programs.  
No `[external]` programs are referenced.

---

## Evidence

### Source files analyzed

| File | Lines |
|------|-------|
| `src/cl/MAINMENU.CLLE` | 1–78 |
| `src/cl/BATCHINT.CLLE` | 1–55 |
| `src/rpgle/CUSTMNT.RPGLE` | 1–118 |
| `src/rpgle/LOANMST.RPGLE` | 1–119 |
| `src/sqlrpgle/INTCALC.SQLRPGLE` | 1–97 |
| `src/sqlrpgle/PAYAPPL.SQLRPGLE` | 1–165 |
| `src/sqlrpgle/STMTGEN.SQLRPGLE` | 1–133 |

### Edge evidence

| Edge | Evidence |
|------|---------|
| `MAINMENU → CUSTMNT` | `src/cl/MAINMENU.CLLE:30` — `CALL PGM(CUSTMNT) PARM('I' &CUSTID)` |
| `MAINMENU → LOANMST` | `src/cl/MAINMENU.CLLE:38` — `CALL PGM(LOANMST) PARM(&LOANID 'I')` |
| `MAINMENU → PAYAPPL` | `src/cl/MAINMENU.CLLE:53-54` — `CALL PGM(PAYAPPL) PARM(&PAYID &LOANID &PAYAMT &DATE &RETCD)` |
| `MAINMENU → STMTGEN` | `src/cl/MAINMENU.CLLE:68-69` — `CALL PGM(STMTGEN) PARM(&CUSTID &STMTMONTH &FILTERTXT)` |
| `BATCHINT → INTCALC` | `src/cl/BATCHINT.CLLE:40` — `CALL PGM(INTCALC) PARM(&LOANID &CALCDT &ACCRUED)` |
| `LOANMST → INTCALC` (SR_ADD) | `src/rpgle/LOANMST.RPGLE:80-83` — `CALL 'INTCALC'` with PARM LOANID, CALCDT, ACCRUED |
| `LOANMST → INTCALC` (SR_UPD) | `src/rpgle/LOANMST.RPGLE:107-110` — `CALL 'INTCALC'` with PARM LOANID, CALCDT, ACCRUED |
| `PAYAPPL → INTCALC` | `src/sqlrpgle/PAYAPPL.SQLRPGLE:43-46` — `INTCALC PR EXTPGM('INTCALC')` prototype; `src/sqlrpgle/PAYAPPL.SQLRPGLE:81` — `CALLP INTCALC(LOANID : PAYDT : ACCRUED)` |

### CUSTMNT outbound calls

`src/rpgle/CUSTMNT.RPGLE` — CUSTMNT makes no `CALL` or `CALLP` to another program.  
All operations are native record-level access against `CUSTPF` (DISK file) and display-file interaction via `CUSTDF` (WORKSTN). No outbound program calls.

### STMTGEN outbound calls

`src/sqlrpgle/STMTGEN.SQLRPGLE` — STMTGEN makes no `CALL` or `CALLP` to another program.  
All data access is via embedded SQL against `CUSTPF`, `LOANPF`, and `PAYMTPF`. No outbound program calls.

### INTCALC outbound calls

`src/sqlrpgle/INTCALC.SQLRPGLE` — INTCALC makes no `CALL` or `CALLP` to another program.  
All data access is via embedded SQL against `LOANPF`. No outbound program calls.

### Nodes with no outbound edges

`CUSTMNT`, `STMTGEN`, and `INTCALC` are leaf programs in this call graph.

### External / unresolved references

None. All call targets are defined within the analyzed `src/` scope.

### Prohibited elements excluded

Per template rules, the following shared data objects appear in source but are excluded from call-graph nodes: `CUSTPF`, `LOANPF`, `PAYMTPF`, `LOANLF1`, `CUSTLF1`, `CUSTDF`, `STMTPRT`.
