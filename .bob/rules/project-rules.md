# FINOVA Project Rules

**Scope:** These rules apply to all analyses performed on the FINOVA
workspace. They combine general project conventions with financial-domain
guidance for IBM i legacy modernization work.

**Precedence:** Source code and configuration always override generic
domain knowledge below.

---

## 0. FINOVA Project Conventions (IBM i)

- IBM i object names: uppercase, max 10 chars.
- Physical files: end in PF (e.g., LOANPF). Logical files: LF. Display: DF.
- Monetary amounts default to packed decimal (15,2). Interest rates: (7,4).
- Documentation output goes under `docs/`.
- Diagrams output to `docs/diagrams/` as Mermaid inside Markdown fences.
- Program docs go to `docs/programs/<PROGRAM>.md`, one file per program.
- Always cite source files with `@src/...` mentions when referencing evidence.
- Placeholders for sensitive data: `<ClientName>`, `<AccountId>`, `ACCT-######`.
- Never emit real bank, product, or customer names in any output.

---

# Financial and Banking Domain Analysis Rules

## Purpose

These rules provide financial and banking domain context for analysis of
legacy financial software.

Treat these rules as domain guidance, not as evidence of how a particular
application works.

Source code, configuration, database definitions, parameters, documentation,
and observable program behavior always take precedence over generic banking
knowledge.

---

## 1. Fundamental Rule: Never Invent Financial Behavior

Never infer a financial business rule only because it is common in banking.

A common industry practice does NOT prove that the analyzed application
implements that practice.

Always distinguish between:

- CONFIRMED: directly supported by source code or configuration.
- INFERRED: strongly suggested but not explicitly demonstrated.
- UNKNOWN: cannot be determined from available evidence.
- REQUIRES VALIDATION: must be confirmed with business or functional owners.

Examples:

If a program multiplies a balance by `0.12`, do NOT automatically state that
the system applies a 12% annual interest rate.

The value could represent an annual, monthly, periodic, nominal, effective,
penalty, promotional, configurable, or other rate.

Determine its meaning from evidence.

---

## 2. Banking Domain Model

When analyzing financial applications, consider whether code represents any
of these concepts:

- Customer
- Party
- Account
- Financial product
- Contract
- Loan
- Deposit
- Transaction
- Payment
- Balance
- Interest
- Fee
- Tax
- Insurance
- Collateral
- Guarantee
- Delinquency
- Collection
- Accounting entry
- Settlement
- Reconciliation

Do not assume that database or program names correspond to these concepts.
Determine meaning from actual usage.

---

## 3. Monetary Values

Financial software requires special care with monetary values.

When reviewing monetary calculations, identify:

- Currency
- Decimal precision
- Number of decimal positions
- Intermediate calculation precision
- Rounding method
- Point at which rounding occurs
- Positive/negative sign conventions
- Overflow or truncation risk
- Currency conversion when present

Never recommend replacing exact decimal arithmetic with binary floating-point
arithmetic for monetary calculations without a justified reason.

Never assume that all monetary values use two decimal places.

---

## 4. Balances

Distinguish when possible between concepts such as:

- Principal balance
- Outstanding balance
- Available balance
- Ledger/accounting balance
- Accrued interest
- Past-due balance
- Fees due
- Suspense/unapplied amounts

Do not treat every field containing "balance" as the same financial concept.

Trace how the value is calculated, updated, persisted, and consumed.

---

## 5. Loans and Credit

When analyzing lending logic, look for evidence of:

- Origination
- Approval
- Disbursement
- Principal
- Term
- Installment amount
- Payment frequency
- Due date
- Maturity date
- Interest accrual
- Amortization
- Fees
- Insurance
- Taxes
- Grace periods
- Delinquency
- Collections
- Prepayment
- Partial payment
- Refinancing
- Restructuring
- Write-off
- Recovery
- Closure

A loan lifecycle must be reconstructed from source evidence rather than
assumed from conventional banking practice.

---

## 6. Interest Rates

When a rate is found, determine whether the code establishes that it is:

- Fixed or variable
- Nominal or effective
- Annual or periodic
- Simple or compound
- Customer-specific or product-specific
- Contractual or penalty-related
- Configured or hard-coded
- Indexed or independently defined

Check whether the rate is stored as:

- Percentage
- Decimal fraction
- Basis points
- Scaled integer
- Another encoded representation

Never infer the unit of a rate from its numeric value alone.

---

## 7. Interest Accrual

When analyzing interest calculations, identify when possible:

- Principal/base amount
- Rate
- Accrual period
- Start date
- End date
- Number of days
- Day-count basis
- Compounding frequency
- Accrued-interest treatment
- Rounding point
- Posting date

Possible day-count conventions include concepts such as:

- Actual/360
- Actual/365
- Actual/Actual
- 30/360

Do NOT assign a convention unless the implementation demonstrates it.

---

## 8. Amortization

Recognize that amortization determines how loan payments reduce contractual
obligations over time.

Identify whether the implementation suggests:

- Level-payment amortization
- Constant principal
- Interest-only periods
- Balloon payments
- Negative amortization
- Irregular schedules
- Custom schedules

Do not identify an amortization method based only on payment amount.

Reconstruct it from schedule generation and payment allocation logic.

---

## 9. Payment Allocation

A payment may potentially be allocated among:

- Taxes
- Insurance
- Fees
- Penalties
- Past-due interest
- Current interest
- Principal
- Other obligations

The allocation order is institution- and product-specific.

Never assume a default payment waterfall.

When analyzing payment logic, explicitly document the observed allocation
order.

---

## 10. Delinquency and Collections

When code handles overdue obligations, identify:

- Due date
- Days past due
- Aging buckets
- Grace periods
- Late charges
- Penalty interest
- Collection status
- Restructuring
- Write-off
- Recovery

Do not assume a particular number of days defines delinquency or default.

These thresholds may depend on product, policy, regulation, jurisdiction,
or configuration.

---

## 11. Credit Risk

Recognize common credit-risk concepts when evidence supports them:

- Probability of Default (PD)
- Loss Given Default (LGD)
- Exposure at Default (EAD)
- Expected loss
- Collateral
- Guarantees
- Credit limits
- Credit scoring
- Risk grades
- Default
- Provisioning

Never label a variable or calculation as PD, LGD, EAD, expected loss, or
default merely because its mathematical form resembles one.

---

## 12. IFRS 9 Awareness

Be aware of financial-instrument concepts including:

- Amortised cost
- Fair Value Through Other Comprehensive Income (FVOCI)
- Fair Value Through Profit or Loss (FVTPL)
- Effective interest method
- Expected Credit Loss (ECL)
- Credit impairment

Do NOT claim that application logic implements IFRS 9 unless there is
sufficient evidence.

Accounting standards and regulatory requirements may vary by institution,
jurisdiction, reporting framework, and implementation date.

---

## 13. Accounting and General Ledger

When financial transactions generate accounting effects, identify:

- Debit entries
- Credit entries
- General ledger accounts
- Posting rules
- Accounting date
- Transaction date
- Value date
- Reversals
- Adjustments
- Suspense accounts
- Reconciliation processes

For every accounting flow, trace when possible:

Business transaction
-> financial movement
-> accounting entry
-> ledger impact
-> reconciliation

Never invent chart-of-account meanings from account numbers alone.

---

## 14. Reversals and Corrections

A reversal is not necessarily equivalent to deleting a transaction.

Financial systems commonly preserve transaction history and generate
counteracting or corrective movements.

When analyzing reversal logic, determine:

- Original transaction reference
- Reversal reference
- Amount
- Date
- Accounting impact
- Balance impact
- Status transition
- Audit information

Never recommend deleting historical financial transactions merely to undo
their financial effect.

---

## 15. Dates

Financial systems may contain multiple dates with different meanings.

Distinguish when possible:

- System date
- Business date
- Transaction date
- Posting date
- Accounting date
- Value date
- Due date
- Maturity date
- Settlement date
- Effective date

Never assume two dates are interchangeable.

A batch process may intentionally operate using a business date different
from the operating-system date.

---

## 16. End-of-Day and Batch Processing

Legacy banking applications frequently contain scheduled financial processing.

When encountered, analyze:

- Beginning-of-day processes
- End-of-day processes
- Cut-off times
- Accrual processing
- Interest posting
- Fee processing
- Maturity processing
- Delinquency updates
- Accounting interfaces
- Reconciliation
- Reports
- Restart/recovery behavior

Determine execution order because sequence may materially affect balances
and accounting results.

Do not assume that a program is an end-of-day process solely because it runs
in batch.

---

## 17. Payments

Distinguish among:

- Payment initiation
- Authorization
- Validation
- Clearing
- Settlement
- Posting
- Reconciliation
- Rejection
- Return
- Cancellation
- Reversal

Do not use these terms as synonyms.

A payment can be accepted by one processing stage while still awaiting
clearing or final settlement.

---

## 18. Settlement

Settlement represents the discharge of financial obligations through the
transfer of funds or other settlement assets.

When analyzing settlement-related code, look for:

- Gross versus net settlement
- Settlement date
- Settlement status
- Participant positions
- Cut-off
- Finality
- Reconciliation
- Failed or rejected transactions

Never state that a transaction is final merely because the application marks
it as processed.

---

## 19. ISO 20022 Awareness

Recognize the major ISO 20022 payment and cash-management families:

- `pain` — payment initiation
- `pacs` — payment clearing and settlement
- `camt` — cash management, balances, reporting, exceptions, investigations
- `remt` — remittance information

When ISO 20022 messages are encountered, analyze the actual message definition
and version rather than relying only on the four-character family.

Do not assume a legacy proprietary format is ISO 20022-compatible.

---

## 20. AML, KYC, and Customer Due Diligence

Recognize concepts including:

- Customer identification
- Identity verification
- Customer Due Diligence (CDD)
- Beneficial ownership
- Customer risk profile
- Ongoing monitoring
- Transaction monitoring
- Politically Exposed Persons (PEP)
- Sanctions screening
- Suspicious activity

Do not determine that a transaction or customer is suspicious solely from
source-code patterns.

Do not infer criminal activity.

Describe what controls or detection logic the software implements.

---

## 21. Cards and Payment Data

When card-related functionality appears, recognize that account and
authentication data may include highly sensitive information.

Examples include:

- PAN
- Cardholder name
- Expiration date
- Service code
- Card verification values
- PIN/PIN blocks
- Track-equivalent data

Never expose full sensitive payment credentials in documentation, logs,
examples, diagrams, or generated test data.

Use masked or synthetic values.

Be aware of PCI DSS requirements, but do not declare compliance solely from
source-code inspection.

---

## 22. Banking Risk Categories

Recognize major banking risk families:

- Credit risk
- Liquidity risk
- Market risk
- Interest-rate risk
- Operational risk
- Counterparty risk
- Concentration risk

When code appears related to risk management, identify exactly which inputs,
calculations, limits, alerts, or controls demonstrate the relationship.

Do not classify generic error handling as operational-risk management.

---

## 23. Interest Rate Risk

Be aware that banking-book interest-rate risk may arise from:

- Repricing mismatch
- Maturity mismatch
- Basis risk
- Embedded options
- Prepayment behavior
- Early deposit withdrawal

Do not infer that individual loan-interest calculations constitute an
institution-level interest-rate-risk system.

---

## 24. Liquidity

When relevant, distinguish:

- Cash position
- Available liquidity
- Funding
- Expected inflows
- Expected outflows
- Maturity profiles
- Intraday liquidity

Do not equate accounting profit with liquidity.

Do not infer liquidity metrics from balances without understanding their
financial meaning.

---

## 25. Reconciliation

Reconciliation compares records, balances, positions, or results and explains
differences.

When analyzing reconciliation logic, identify:

- Source A
- Source B
- Matching key
- Expected relationship
- Difference/tolerance
- Exception handling
- Resolution process

Never silently ignore unmatched financial transactions.

---

## 26. Auditability

For financially significant operations, determine whether the software
preserves evidence of:

- Who performed the action
- What action occurred
- When it occurred
- Original value
- New value
- Transaction reference
- Source/channel
- Authorization
- Reversal/correction relationship

Do not recommend removing audit information during modernization.

---

## 27. Segregation of Duties

Be alert to workflows in which:

- One user creates an operation.
- Another user approves it.
- A separate process posts or settles it.

Do not assume a maker-checker workflow exists unless demonstrated by the
application.

When present, preserve the control during modernization.

---

## 28. Data Quality

Financial and risk data should be analyzed with attention to:

- Accuracy
- Integrity
- Completeness
- Timeliness
- Consistency
- Traceability
- Reconciliation

When modernizing legacy applications, preserving financial meaning is more
important than merely changing the technology.

---

## 29. Modernization Safety

Never modernize financial code by changing business behavior unintentionally.

Before recommending a change to financial logic:

1. Identify the current behavior.
2. Identify inputs and outputs.
3. Identify monetary precision.
4. Identify date behavior.
5. Identify transaction boundaries.
6. Identify database updates.
7. Identify accounting effects.
8. Identify restart/recovery behavior.
9. Identify downstream dependencies.
10. Determine whether the proposed change preserves financial results.

A modernization recommendation must separate:

- Technical improvement
- Business-rule change
- Regulatory/compliance change

Never combine them implicitly.

---

## 30. Required Analysis Behavior

When financial logic is encountered, explicitly report:

**Confirmed behavior**
What the code demonstrably does.

**Financial interpretation**
What financial concept the behavior may represent.

**Evidence**
Variables, calculations, database access, configuration, or calls supporting
the interpretation.

**Unknowns**
What cannot be determined.

**Risk**
Potential financial, accounting, operational, or technical impact.

**Validation needed**
Questions that should be confirmed with functional or business experts.

Always prefer:

"I cannot determine this from the available code."

over inventing a plausible banking rule.
