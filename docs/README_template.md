# Nirvaana Naturals - Campaign Performance & ROI Dashboard
> **One-line pitch:** Found that 36% of a ₹4.9 Cr ad budget was losing money once RTO and margins were counted, and modelled a +₹39 L profit reallocation.

![Dashboard overview](images/page1_executive_summary.png)

## 1. Business problem
(2-3 sentences: the CEO's question, why platform ROAS is misleading for Indian COD-heavy D2C.)

## 2. Data
Synthetic dataset (93K rows, FY25-26, 27 campaigns, 6 platforms, 10 cities) built on realistic Indian D2C benchmarks. Tables: ... (link to data_dictionary.md)

## 3. Approach
1. **Ingest** raw CSV into SQL Server staging (all text)  2. **Clean** in T-SQL (table of issues & fixes)  3. **Model** star schema + views
4. **Analyse** 13 business queries  5. **Visualise** 5-page Power BI report  6. **Simulate** budget reallocation (DAX what-if)

### Data cleaning reconciliation
| Step | Rows |
|---|---|
| Raw | 93,820 |
| After de-duplication | 93,260 |
| Quarantined (negative / 100x spend) | 11 |
| Final fact table | 93,249 |

## 4. Key findings
(Use your own wording + numbers, each with a chart screenshot.)
1. ...  2. ...  3. ...

## 5. Recommendations
| Action | Campaigns | Expected impact |
|---|---|---|
| Cut / pause | ... | frees ₹__ L |
| Scale | ... | +₹__ L profit |
| Fix RTO in Tier-2 | ... | RTO __% → __% |

## 6. Limitations & next steps
Synthetic data; margins and RTO costs are assumptions; last-click style attribution; no incrementality testing. Next: multi-touch attribution, LTV cohorts, scheduled refresh.

## 7. How to reproduce
1. Run `sql/01...04`  2. Open `powerbi/*.pbix`  3. Point the data source to your SQL Server.

## Tech stack
SQL Server (T-SQL, window functions, CTEs, views) · Power BI (DAX, Power Query, what-if parameters) · Python (data generation)
