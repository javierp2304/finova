# FINOVA Data Model

**Diagram type:** Data model  
**Scope:** DDS files under `src/dds/` — CUSTPF, LOANPF, PAYMTPF, CUSTLF1, LOANLF1  
**Last generated:** 2026-08-30  
**Source files analyzed:** 5

---

```mermaid
classDiagram
    class CUSTPF {
        +CUSTID : Packed(7,0) PK
        +CUSTNM : Char(40)
        +CUSTAD : Char(60)
        +CUSTPH : Char(15)
        +CUSTST : Char(1)
        +CUSTDT : Date ISO
    }

    class LOANPF {
        +LOANID : Packed(10,0) PK
        +CUSTID : Packed(7,0)
        +PRINAM : Packed(15,2)
        +INTRAT : Packed(7,4)
        +TERM : Packed(3,0)
        +ORIGDT : Date ISO
        +ACCRDT : Date ISO
        +STATUS : Char(1)
        +BALANC : Packed(15,2)
        +FEEDUE : Packed(15,2)
        +INTDUE : Packed(15,2)
    }

    class PAYMTPF {
        +PAYID : Packed(10,0) PK
        +LOANID : Packed(10,0)
        +PAYDT : Date ISO
        +PAYAMT : Packed(15,2)
        +FEEAM : Packed(15,2)
        +INTAM : Packed(15,2)
        +PRIAM : Packed(15,2)
    }

    class CUSTLF1 {
        +CUSTID : Packed(7,0)
        +CUSTNM : Char(40) AK
        +CUSTAD : Char(60)
        +CUSTPH : Char(15)
        +CUSTST : Char(1)
        +CUSTDT : Date ISO
    }

    class LOANLF1 {
        +LOANID : Packed(10,0)
        +CUSTID : Packed(7,0)
        +PRINAM : Packed(15,2)
        +INTRAT : Packed(7,4)
        +TERM : Packed(3,0)
        +ORIGDT : Date ISO
        +ACCRDT : Date ISO
        +STATUS : Char(1) AK1
        +BALANC : Packed(15,2)
        +FEEDUE : Packed(15,2)
        +INTDUE : Packed(15,2)
    }

    CUSTLF1 ..> CUSTPF : access path over
    LOANLF1 ..> LOANPF : access path over

    LOANPF ..> CUSTPF : CUSTID <<INFERRED>>
    PAYMTPF ..> LOANPF : LOANID <<INFERRED>>
```

## Legend

| Notation | Meaning |
|----------|---------|
| `PK` | Primary key declared with `K` keyword in DDS |
| `AK` | Alternate key / access-path key declared with `K` keyword in the LF |
| `AK1` | First component of composite alternate key |
| `..>` | Dependency arrow (access path relationship for LFs; INFERRED business association for PF-to-PF) |
| `access path over` | LF is a logical view over the named PF — CONFIRMED by `PFILE()` keyword |
| `<<INFERRED>>` | Logical business association strongly suggested by field name reuse and SQL joins, but no formal referential integrity constraint exists in the DDS |

---

## Evidence

### Source files analyzed

| File | Lines |
|------|-------|
| `src/dds/CUSTPF.PF` | 1–15 |
| `src/dds/LOANPF.PF` | 1–25 |
| `src/dds/PAYMTPF.PF` | 1–18 |
| `src/dds/CUSTLF1.LF` | 1–12 |
| `src/dds/LOANLF1.LF` | 1–18 |

### CONFIRMED relationships

| Relationship | Evidence |
|-------------|---------|
| `CUSTLF1 ..> CUSTPF : access path over` | `src/dds/CUSTLF1.LF:5` — `R CUSTREC PFILE(CUSTPF)` — DDS `PFILE` keyword explicitly names the underlying physical file |
| `LOANLF1 ..> LOANPF : access path over` | `src/dds/LOANLF1.LF:5` — `R LOANREC PFILE(LOANPF)` — DDS `PFILE` keyword explicitly names the underlying physical file |

### INFERRED relationships

#### LOANPF → CUSTPF via CUSTID

**Evidence suggesting the relationship:**
- `src/dds/LOANPF.PF:10` — field `CUSTID 7P 0` in `LOANREC`, matching the name and packed-decimal type of `CUSTPF.CUSTID`
- `src/dds/LOANPF.PF:4-6` — DDS comment explicitly states: *"CUSTID has a logical business association with CUSTPF.CUSTID. No referential integrity constraint is defined here."*
- `src/rpgle/LOANMST.RPGLE:49-54` — `LOANMST` chains `CUSTID` against `CUSTPF.CUSTREC` before writing a loan, confirming that the caller enforces the association in application logic
- `src/sqlrpgle/STMTGEN.SQLRPGLE:63-70` — dynamic SQL joins `LOANPF L` on `L.CUSTID = ?` using `HV_CUSTID` (derived from `CUSTPF`)

**What is missing:** No SQL foreign-key constraint, no DDS referential-integrity keyword. The DDS comment itself explicitly denies referential integrity at the file level.

**Why not CONFIRMED:** Referential integrity is absent at the file/database level. The association is maintained only at the application level (`LOANMST` SR_ADD validates customer existence before writing). This is an application-enforced, not database-enforced, relationship.

#### PAYMTPF → LOANPF via LOANID

**Evidence suggesting the relationship:**
- `src/dds/PAYMTPF.PF:11` — field `LOANID 10P 0` in `PAYTREC`, matching the name and packed-decimal type of `LOANPF.LOANID`
- `src/dds/PAYMTPF.PF:4-6` — DDS comment explicitly states: *"LOANID has a logical business association with LOANPF.LOANID. No referential integrity constraint is defined here."*
- `src/sqlrpgle/PAYAPPL.SQLRPGLE:139-143` — `INSERT INTO PAYMTPF` supplies `LOANID` taken directly from the loan processing context (`HV_LOANID`), confirming that every payment record is linked to a loan at write time
- `src/sqlrpgle/STMTGEN.SQLRPGLE:65-66` — `JOIN PAYMTPF P ON P.LOANID = L.LOANID` — explicit SQL join using this field

**What is missing:** No SQL foreign-key constraint, no DDS referential-integrity keyword. The DDS comment itself explicitly denies referential integrity at the file level.

**Why not CONFIRMED:** Same reasoning as LOANPF → CUSTPF. Application logic in `PAYAPPL` ensures `LOANID` refers to an existing active loan before inserting, but the database does not enforce this constraint structurally.

### CUSTLF1 access path

`src/dds/CUSTLF1.LF:12` — `K CUSTNM` — keyed on customer name, enabling name-based lookup over `CUSTPF`.  
All six fields from `CUSTPF` are projected (`src/dds/CUSTLF1.LF:6-11`).

### LOANLF1 access path

`src/dds/LOANLF1.LF:17-18` — composite key `K STATUS` / `K CUSTID` — enabling status-filtered, customer-ordered access over `LOANPF`.  
All eleven fields from `LOANPF` are projected (`src/dds/LOANLF1.LF:6-16`).  
`src/cl/BATCHINT.CLLE:29-30` confirms usage: `OPNQRYF FILE((LOANLF1)) QRYSLT('STATUS *EQ ''A''') KEYFLD((STATUS) (CUSTID))`.

### CUSTPF key

`src/dds/CUSTPF.PF:5` — `UNIQUE` constraint at file level.  
`src/dds/CUSTPF.PF:15` — `K CUSTID` — primary key.

### LOANPF key

`src/dds/LOANPF.PF:7` — `UNIQUE` constraint at file level.  
`src/dds/LOANPF.PF:25` — `K LOANID` — primary key.

### PAYMTPF key

`src/dds/PAYMTPF.PF:8` — `UNIQUE` constraint at file level.  
`src/dds/PAYMTPF.PF:18` — `K PAYID` — primary key. Caller-supplied, no auto-generation (`src/dds/PAYMTPF.PF:6`).

### Excluded objects

No SQL DDL tables, SQL views, Data Areas, or Data Queues were found in the analyzed `src/dds/` scope. Program nodes are excluded from this data-model diagram per template rules.
