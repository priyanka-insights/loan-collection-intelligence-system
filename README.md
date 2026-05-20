# Loan Collection Intelligence System
## FinServe Capital — NBFC Collections Analytics

---

## Project Overview

FinServe Capital is a mid-size NBFC providing personal and small business loans.  
In Q3, the collections team reported a 34% rise in overdue portfolio — with no clear visibility  
into which accounts were recoverable, which agents were underperforming, and where intervention  
was most urgent.

This project builds an end-to-end analytics solution across three phases:  
raw data cleaning in Excel, business analysis in MySQL, and a 5-page management dashboard in Power BI.

> **Note on Data:** The raw dataset was synthetically generated using a Python script (`generate_data.py`)  
> to simulate realistic NBFC data challenges — mixed formats, duplicate records, ghost entries, and  
> naming inconsistencies. All data cleaning was performed manually in Excel.  
> Agent and borrower names in this dataset are fictional.

---

## Business Problem

The Collections Head had three unanswered questions:

1. **No portfolio visibility** — How much is overdue, where, and since when?
2. **Unclear agent performance** — Agents are logging PTPs but actual recovery is not happening.
3. **No early warning system** — Accounts are reaching NPA stage before any action is taken.

---

## Tools Used

| Tool | Purpose |
|---|---|
| Excel | Raw data cleaning, lookup tables, change log, staging file |
| MySQL | Relational data storage, 11 business analysis queries |
| Power BI | 5-page interactive management dashboard |

---

## Dataset

Three raw, messy source files simulating a real NBFC data environment:

| File | Rows | Description |
|---|---|---|
| loan_master.xlsx | 8,004 | Loan disbursement register |
| payment_history.xlsx | 80,327 | EMI payment transaction records |
| agent_performance.xlsx | 20,154 | Collections call log |
| **Total** | **1,08,485** | |

---

## Data Challenges

### loan_master.xlsx
- Loan Amount in three inconsistent formats — `₹61,000`, `Rs.474,000`, `423000`
- 50+ city name variations — `Hyd`, `MUMBAI`, `Madras`, `pune`, `Mum.`, `Lko`
- Disbursement Date in 4 mixed formats — `DD/MM/YYYY`, `MM-DD-YYYY`, `YYYY-MM-DD`, `DD-MM-YYYY`
- 4 duplicate Loan IDs (8 rows flagged — both copies reviewed before removal)
- 374 blank Loan Type values (~5% of records)
- 654 missing Credit Scores marked as `"NA"` (~8% of records)
- Branch Code values with trailing spaces causing grouping errors

### payment_history.xlsx
- Negative `Amount Paid` values indicating data entry errors
- Combined date strings — `"Due: 04-Aug-2022 | Paid: 06-Aug-2022"` in a single cell
- 50 ghost Loan IDs present in payment history but absent from loan master
- 12 variations of Payment Mode — `NEFT`, `neft`, `Neft`, `UPI`, `upi`, `Cheque`, `cheque`
- Manually entered Days Overdue values with calculation errors

### agent_performance.xlsx
- 32 name variations across 8 agents — `"Rahul S."`, `"R. Sharma"`, `"rahul sharma"`
- 30 outcome variations across 6 call outcomes — `"ptp"`, `"P.T.P"`, `"PTP "`
- 6,071 records (~30%) with missing Loan ID — phone-only calls with no loan linkage
- Sensitive borrower notes in free-text column — excluded from analysis (PII)

---

## Phase 1 — Excel Data Cleaning

### Approach

Original source files were never modified. Each file was cleaned in a separate workbook with:
- `Raw_Data` sheet — original data preserved as-is
- `Cleaned_Data` sheet — helper columns added alongside raw columns
- `Change_Log` sheet — every cleaning decision documented with reason
- `Lookup_Tables` sheet — standardization maps for cities, agents, and outcomes

### Key Cleaning Steps

**Loan Amount Standardization**  
Stripped currency symbols and commas, converted text to numeric:
```excel
=VALUE(TRIM(SUBSTITUTE(SUBSTITUTE(SUBSTITUTE(B2,"₹",""),"Rs.",""),",","")))
```

**City Name Standardization**  
Built a manual lookup table mapping 50+ variations to 15 standard city names:
```excel
=IFERROR(VLOOKUP(TRIM(LOWER(F2)),Lookup_Tables!$A:$B,2,0),PROPER(TRIM(F2)))
```

**Date Parsing**  
Handled 4 mixed date formats using nested IFERROR — India standard DD-MM-YYYY assumed for ambiguous cases:
```excel
=IFERROR(DATEVALUE(TEXT(A2,"DD-MM-YYYY")),
  IFERROR(DATE(LEFT(A2,4),MID(A2,6,2),RIGHT(A2,2)),
    IFERROR(DATEVALUE(A2),"")))
```

**Ghost Record Identification**  
Flagged payment records with no matching Loan ID in loan master:
```excel
=IF(COUNTIF(loan_master!$A:$A,A2)>0,"Valid","Ghost")
```
50 ghost records moved to a separate `Ghost_Records` sheet.

**Aging Bucket Classification — RBI IRAC Norms**
```excel
=IFS(C2=0,"Current", C2<=30,"SMA-0", C2<=60,"SMA-1", C2<=90,"SMA-2", C2>90,"NPA")
```

**Agent Name Deduplication**  
Mapped 32 name variations to 8 standard names via lookup table:
```excel
=IFERROR(VLOOKUP(TRIM(LOWER(D2)),Lookup_Tables!$D:$E,2,0),PROPER(TRIM(D2)))
```

**Duplicate Loan ID Detection**
```excel
=IF(COUNTIF($A$2:A2,A2)>1,"Duplicate","Unique")
```

**Credit Score Flag**
```excel
=IF(OR(H2="NA",H2="",ISBLANK(H2)),"Missing","Available")
```

### Cleaning Output

```
clean_data/
├── loan_master_cleaned.xlsx
│   ├── Raw_Data
│   ├── Cleaned_Data
│   ├── Duplicates_Review
│   ├── Change_Log
│   └── Lookup_Tables
├── payment_history_cleaned.xlsx
│   ├── Raw_Data
│   ├── Cleaned_Data
│   ├── Ghost_Records
│   └── Change_Log
├── agent_performance_cleaned.xlsx
│   ├── Raw_Data
│   ├── Cleaned_Data
│   ├── Change_Log
│   └── Lookup_Tables
└── staging_data_final.xlsx
    ├── loans_clean        — 8,000 rows
    ├── payments_clean     — 80,277 rows
    ├── agents_clean       — 20,154 rows
    ├── Duplicate_Review
    ├── Ghost_Records
    └── Data_Quality_Summary
```

### Data Quality Summary

| Source | Issue Identified | Action Taken |
|---|---|---|
| loan_master | Mixed Loan Amount formats (₹, Rs., plain) | Stripped symbols, converted to numeric |
| loan_master | 50+ city name variations | Mapped to 15 standard names via lookup table |
| loan_master | 4 duplicate Loan IDs (8 rows) | Both copies flagged and reviewed |
| loan_master | 654 missing Credit Scores | Flagged as Missing / Available |
| loan_master | Trailing spaces in Branch Code | TRIM applied |
| payment_history | Negative Amount Paid values | Absolute value used, original flagged |
| payment_history | 50 ghost Loan IDs | Isolated to Ghost_Records sheet |
| payment_history | 12 Payment Mode variations | Standardized to uppercase |
| agent_performance | 32 agent name variants → 8 standard names | Lookup table + VLOOKUP |
| agent_performance | 30 call outcome variants → 6 standard outcomes | Lookup table + VLOOKUP |
| agent_performance | 6,071 records with missing Loan ID | Flagged, excluded from loan-level analysis |

---

## Phase 2 — SQL Analysis

**Database:** MySQL — `finserve_capital`  
**Tables:** `loans`, `payments`, `agents`

### 11 Business Queries

| # | Business Question | SQL Technique |
|---|---|---|
| Q1 | Portfolio health — account count and outstanding by aging bucket | GROUP BY, aggregation |
| Q2 | Which loan types have the highest NPA rate? | JOIN, CASE |
| Q3 | Do older disbursement cohorts have higher default rates? | DATE functions, Window Functions |
| Q4 | Which cities carry the highest NPA concentration? | JOIN, GROUP BY |
| Q5 | Which branches are underperforming on collections? | GROUP BY branch_code |
| Q6 | Agent-wise performance — calls, PTPs, and recovery | Multi-CTE, aggregation |
| Q7 | Which agents have the highest PTP breach rate? | CTE, NULLIF, DIVIDE |
| Q8 | How are accounts migrating across aging buckets? | LAG(), PARTITION BY |
| Q9 | Which accounts are at risk of NPA in the next 30 days? | CASE, threshold filter |
| Q10 | Does credit score predict default behavior? | CASE bucketing |
| Q11 | Which payment modes are most common among defaulters? | GROUP BY, COUNT |

---

## Phase 3 — Power BI Dashboard

**5-page interactive management dashboard:**

| Page | Business Story |
|---|---|
| Executive Summary | Portfolio health at a glance — NPA rate, monthly overdue trend, city-level risk |
| Portfolio Risk | Where is the risk concentrated — loan type, branch, aging stage, credit score |
| Agent Performance | Who is actually recovering — PTP honor rate, call-to-payment conversion |
| Early Warning | Which accounts need action today — SMA-2 priority list sorted by days overdue |
| Recommendations | Six data-backed actions with priority level and expected impact |

**Key DAX Measures:**
- `NPA Rate %`, `Collection Efficiency %`, `PTP Breach Rate %`, `PTP Honor Rate %`
- `CRITICAL Accounts`, `HIGH Risk Accounts`, `At Risk Overdue Amount`
- `Avg Days Overdue`, `Portfolio in Crores`, `Accounts by Bucket`

**Data Model:**
- `loans[loan_id]` → `payments[loan_id]` (One to Many)
- `loans[loan_id]` → `agents[loan_id]` (One to Many)
- `Date Table[Date]` → `payments[due_date]`

---

## Dashboard Preview

### Executive Summary

![Executive Summary](power_bi/executive_summary.png)

---

### Agent Performance

![Agent Performance](power_bi/agent_performance.png)

---

### Early Warning

![Early Warning](power_bi/early_warning.png)

---

### Portfolio Risk

![Portfolio Risk](power_bi/portfolio_risk.png)

---

### Recommendations

![Recommendations](power_bi/recommendation.png)

---
## Key Findings

The analysis surfaced six findings that collectively tell one story:  
**this is not a borrower problem — it is a collections process failure.**

1. **NPA Rate: 78.64%** — Over three-quarters of the portfolio is overdue, with ₹163.63M in total outstanding dues.

2. **PTP Breach Rate: 75%** — Of 3,327 Promise-to-Pay commitments logged by agents, only 835 resulted in actual payment. Agents are collecting commitments, not payments.

3. **Overdue growing for 30 consecutive months** — From January 2022 to October 2024, total overdue has increased every single month. This is structural deterioration, not a seasonal spike.

4. **Credit score has no predictive power** — Borrowers with 750+ CIBIL score have an NPA rate of 78.61%. Borrowers below 600 have an NPA rate of 78.90%. The 0.29% difference is statistically insignificant. The current underwriting model is not identifying risk.

5. **1,688 accounts in SMA-2 stage** — These accounts are 61–90 days overdue and will classify as NPA within 30 days without intervention. At-risk overdue amount: ₹1.09M.

6. **Anjali Singh: 27.78% PTP honor rate** — The highest across all eight agents. The team average is 25.10%. Her follow-up process should be the benchmark.

---

## Recommendations

*The following actions are derived directly from findings above.*

| Priority | Finding | Recommended Action |
|---|---|---|
| 🔴 Immediate | 1,688 SMA-2 accounts will become NPA in 30 days | Assign senior agents to all SMA-2 accounts this week |
| 🔴 Immediate | 75% of PTPs are being breached | Mandate a follow-up call within 7 days of every PTP commitment |
| 🔴 Immediate | BR007 carries ₹17.8M overdue — highest branch | Enforce weekly MIS reporting; initiate branch manager review |
| 🟠 30–60 Days | CIBIL score alone is not predicting default | Add bank statement analysis and employment stability to credit model |
| 🟠 30–60 Days | Patna NPA rate at 81.4% — above portfolio average | Restrict new disbursements in Patna until NPA drops below 72% |
| 🟢 90 Days | 20,154 calls produced only 835 honored payments (4.1%) | Replace call-count as the primary agent KPI with PTP honor rate |

---

## Project Structure

```
FinServe_Capital_Project/
│
├── raw_data/
│   ├── loan_master.xlsx
│   ├── payment_history.xlsx
│   └── agent_performance.xlsx
│
├── clean_data/
│   ├── loans.csv
│   ├── payments.csv
│   ├── agents.csv
│   └── staging_data_final.xlsx
│
├── sql/
│   ├── create_table.sql
│   └── queries.sql
│
├── scripts/
│   └── generate_data.py
│
├── power_bi/
│   └── FinServe_Capital_Dashboard.pbix
│
└── README.md
```

---

## Assumptions

| # | Assumption | Rationale |
|---|---|---|
| 1 | Negative payment values treated as data entry errors | No refund or waiver documentation exists in the dataset |
| 2 | Ambiguous date formats interpreted as DD-MM-YYYY | India standard; consistent with disbursement date patterns |
| 3 | Ghost Loan IDs excluded from all analysis | No corresponding borrower record exists to validate |
| 4 | Agent records with missing Loan ID excluded from loan-level analysis | Phone-only calls with no traceable loan linkage |
| 5 | Borrower notes column excluded entirely | Contains free-text PII — not relevant to portfolio analysis |
| 6 | Aging buckets follow RBI IRAC classification | Industry standard for NBFC portfolio reporting |
| 7 | PTP honored = payment received within 30 days of commitment date | Standard collections industry definition |
| 8 | Analysis covers January 2022 to October 2024 | Full 30-month operating window available in the dataset |

---

## Author

**Analyst:** Priyanka Chaudhary 
**Data Period:** January 2022 to October 2024  
**Domain:** NBFC Collections and Loan Portfolio Analytics
