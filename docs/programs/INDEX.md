# FINOVA Program Documentation Index

**Generated:** 2026-08-30
**Documented programs:** 7

---

| Program | Type | Purpose | Documentation |
|---------|------|---------|---------------|
| BATCHINT | CLLE (ILE CL) | Perform the nightly batch accrued-interest calculation for all active loans by iterating over LOANLF1 (restricted to STATUS = `A` by OPNQRYF), calling INTCALC for each loan with an ISO-format calculation date derived from the system date. | [BATCHINT.md](BATCHINT.md) |
| CUSTMNT | RPGLE (fixed-format ILE RPG) | Maintain customer master records in CUSTPF by supporting Add, Update, Inquiry, and Delete operations through an interactive display-file interface. | [CUSTMNT.md](CUSTMNT.md) |
| INTCALC | SQLRPGLE (fixed-format ILE RPG with embedded SQL and /free block) | Calculate accrued interest for a specified loan as of a given calculation date, returning the total outstanding interest including any previously stored interest due. | [INTCALC.md](INTCALC.md) |
| LOANMST | RPGLE (fixed-format ILE RPG with mixed /free blocks) | Maintain loan master records in LOANPF by supporting Add, Update, and Inquiry operations, invoking INTCALC to calculate accrued interest as part of both Add and Update processing. | [LOANMST.md](LOANMST.md) |
| MAINMENU | CLLE (ILE CL) | Provide the interactive application entry menu, prompting the operator to select customer maintenance, loan maintenance, payment processing, or statement generation, and dispatching to the corresponding program with the collected parameters. | [MAINMENU.md](MAINMENU.md) |
| PAYAPPL | SQLRPGLE (fixed-format ILE RPG with embedded SQL and /free block) | Apply a payment to a loan by allocating the payment amount across outstanding fees, accrued interest, and principal in that order, updating the loan record, writing a payment-history record, and setting the loan status to paid-off when the principal balance reaches zero. | [PAYAPPL.md](PAYAPPL.md) |
| STMTGEN | SQLRPGLE (fixed-format ILE RPG with embedded SQL, dynamic SQL, and /free block) | Generate a printed monthly loan statement for a customer by retrieving customer details and payment transactions for a specified month, and writing them to a printer file using a dynamically constructed SQL query that allows caller-supplied filter text. | [STMTGEN.md](STMTGEN.md) |

---

*Purpose and Type copied verbatim from Section 1 and program header of each final program document.*
