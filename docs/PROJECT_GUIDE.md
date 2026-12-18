# Campaign Performance & ROI Dashboard - Complete Project Guide
**Brand (fictional):** Nirvaana Naturals - an Indian D2C skincare / haircare / wellness brand
**Period:** Indian FY 2025-26 (1 Apr 2025 - 31 Mar 2026) | **Tools:** SQL Server, Power BI, Excel (optional QA) | **Time:** ~25-35 hours (2-3 weeks part-time)

## The business story (memorise this - it's your interview opener)
Nirvaana spends about **₹4.9 Cr a year** on Google, Meta, Amazon, Flipkart, influencers and affiliates. The CEO asks one question:
> *"Where should I put my next ₹1 of marketing budget, and what should I stop funding?"*

Platform dashboards report ROAS on **gross** revenue. In India, 35-40% of D2C orders are **Cash on Delivery**, and many are never accepted (**RTO - Return To Origin**).
So reported ROAS overstates real return. Your job: build the **true ROAS** (net of RTO, after product margin), classify every campaign as **Scale / Optimise / Cut**, and quantify the profit from reallocating budget.

---
## What's in this package
| Folder | File | Purpose |
|---|---|---|
| data | `raw_ad_performance_messy.csv` | 93,820 rows of deliberately dirty ad data - your cleaning exercise |
| data | `ad_performance_clean.csv` | Answer key / fallback (93,260 clean rows, before quarantine) |
| data | `dim_campaign.csv`, `dim_city.csv`, `dim_product_category.csv`, `dim_date.csv`, `budget_plan.csv` | Dimension & budget tables |
| sql | `01_setup_and_load.sql` → `04_analysis_queries.sql` | DB build, cleaning, views, 13 business queries |
| powerbi | `dax_measures.dax`, `nirvaana_theme.json`, `dashboard_layout_guide.md` | Measures, theme, page-by-page layout |
| docs | `data_dictionary.md`, `README_template.md`, this guide | Documentation |
| scripts | `generate_data.py` | How the synthetic data was produced (be transparent: it is simulated) |

> **Be upfront that the data is synthetic.** Say: *"Simulated using realistic Indian D2C benchmarks - CPCs, COD share, RTO rates, festive spikes - because real brand data is confidential."* Recruiters respect honesty; they punish fake claims.

---
## PHASE 0 - Setup (1-2 hrs)
1. Install **SQL Server 2022 Developer** (free) + **SSMS**, and **Power BI Desktop** (free, Microsoft Store). Power BI is Windows-only.
2. Create `C:\NirvaanaProject\` and copy the `data` folder in (so files are at `C:\NirvaanaProject\data\...`).
3. Create a **GitHub repo** `nirvaana-campaign-roi-dashboard` with folders `data/ sql/ powerbi/ docs/ images/`. Commit from day 1 (visible history = credibility).
4. In Power BI: File > Options > Regional settings > **English (India)**.

## PHASE 1 - Understand the data (2 hrs) - *don't skip*
1. Read `data_dictionary.md`. Draw the **star schema** on paper: one fact (`fact_ad_performance`) and dimensions (campaign, city, date, category) + budget table.
2. Open `raw_ad_performance_messy.csv` in Excel/Notepad. List every problem you can spot *before* running any SQL.
3. Write down 5 business questions you want answered (use the ones in Phase 4 if stuck).

## PHASE 2 - Build the database & load data (2 hrs)
1. Run `01_setup_and_load.sql` (edit `@path` if needed). If BULK INSERT fails, use SSMS **Import Flat File** with all columns as text.
2. Confirm the checkpoint query returns: raw 93,820 · city 10 · category 4 · campaign 27 · date 365 · budget 72.

**Why staging as text?** Dirty values ("Rs. 1,23,456.00", "05-04-2025") would make a typed load fail. Standard data-engineering practice: land raw, then cast.

## PHASE 3 - Clean the data with SQL (4-6 hrs) - *your technical showpiece*
Run `02_clean_and_build_fact.sql` **step by step**, reading each result. Issues seeded in the raw file and how you fix them:

| # | Problem | Count | Fix |
|---|---|---|---|
| 1 | Two date formats (yyyy-mm-dd and dd-mm-yyyy) | 28,012 rows in dd-mm-yyyy | `TRY_CONVERT` with explicit style 23 / 105 |
| 2 | City spelled many ways (Bangalore, BLR, Bombay, New Delhi, Gurgaon...) | 13,124 rows | `stg.city_map` lookup table |
| 3 | Spend / revenue as text `Rs. 1,23,456.00` with **Indian digit grouping** | 13,883 spend cells | `REPLACE` + `TRY_CONVERT(decimal)` |
| 4 | Lower-case / trailing-space campaign IDs | ~5% rows | `UPPER(LTRIM(RTRIM()))` |
| 5 | Exact duplicate rows | 560 | `ROW_NUMBER() OVER (PARTITION BY date, campaign, city)` |
| 6 | Blank `clicks` | 372 | Impute `spend / campaign median CPC`, flag `is_clicks_imputed` |
| 7 | Spend keyed 100x too high | 6 | Quarantine (CPC > 10x median) |
| 8 | Negative spend | 5 | Quarantine |

**Deliverable:** a reconciliation table in your README: *93,820 raw → 93,260 after de-dup → 11 quarantined → 93,249 in fact table.*
Also be ready to explain **why you quarantined instead of deleting or "fixing"** (auditability; you can't be sure the business meant ×100).

Then run `03_views_for_powerbi.sql`. Key business logic you've now encoded:
- `net_revenue = gross revenue - RTO revenue`
- `contribution_before_ads = net revenue × contribution margin% - RTO logistics cost`
- `contribution_efficiency = contribution_before_ads / spend` (1.0 = break-even) → Scale (≥1.5) / Optimise / Cut (<1.0)

**Sanity check:** total spend ≈ ₹4,92,78,560 and gross revenue ≈ ₹17,07,78,632 (within ~0.1% of the clean file).

## PHASE 4 - Analyse with SQL (3-4 hrs)
Run `04_analysis_queries.sql`. For each of the 13 queries: screenshot the result and write **one insight sentence + one recommended action**. Example:
> *"Tier-2 cities have 31% cheaper clicks but 16.5% RTO (vs 7.4% in metros), so cost per delivered order is the same (~₹280). Action: restrict COD / push prepaid discounts in Tier-2 before scaling there."*

Use the answer key at the end of this guide only **after** you've drawn your own conclusions.

## PHASE 5 - Build the Power BI model (3 hrs)
1. **Get Data > SQL Server** (server `localhost` or `.\SQLEXPRESS`, DB `NirvaanaMarketing`), **Import** mode. Load: `mkt.vw_fact_ad_performance` (rename `fact_ad_performance`), `mkt.vw_dim_campaign` (`dim_campaign`), `mkt.dim_city`, `mkt.dim_date`, `mkt.budget_plan`.
2. **Power Query (light touch - this is where you show you know it):** set data types, set `dim_city[city]` data category = City, remove unused columns, confirm no errors. Peek at the M code in Advanced Editor.
3. Create `dim_platform` (first line of `dax_measures.dax`).
4. **Model view - relationships (all many-to-one, single direction):**
   - `fact[report_date]` → `dim_date[date]` · `fact[campaign_id]` → `dim_campaign[campaign_id]` · `fact[city]` → `dim_city[city]`
   - `dim_campaign[platform]` → `dim_platform[platform]` · `budget_plan[platform]` → `dim_platform[platform]` · `budget_plan[month_start_date]` → `dim_date[date]`
5. Mark `dim_date` as the **date table**. Hide key columns. Sort `month_short` by `year_month_sort`, `day_name` by `day_of_week_num`.
6. Paste measures from `dax_measures.dax` (create a `_Measures` table; group into display folders).
7. Import `nirvaana_theme.json` (View > Themes > Browse for themes).

**Check:** card for `[Spend]` = ₹4.93 Cr, `[Platform ROAS (Reported)]` ≈ 3.47, `[Net ROAS (True)]` ≈ 3.16, `[RTO Rate]` ≈ 8.8%.

## PHASE 6 - Design the dashboard (6-8 hrs)
Follow `powerbi/dashboard_layout_guide.md` (5 pages). Priorities, in order:
1. Page 2 scatter (Spend vs Contribution Efficiency, coloured by status) - the hero visual.
2. Page 1 KPI cards + reported-vs-true ROAS bar.
3. Page 5 what-if profit simulator - this is what separates you from other candidates.
4. Tooltips, drill-through (campaign → daily detail), bookmarks, slicer sync.
Run **Performance Analyzer**; fix any visual > 1 s.

## PHASE 7 - Validate (1-2 hrs)
- Reconcile three numbers between SQL and Power BI (total spend, total orders, Net ROAS).
- Spot-check one campaign in Excel with a PivotTable on `ad_performance_clean.csv`.
- Click every slicer combination; confirm no blank/odd values. Have a friend try to break it.

## PHASE 8 - Publish & package (3-4 hrs)
1. Publish to Power BI Service (free work/school account needed for "Publish to web"; otherwise record a **2-3 minute Loom/screen video** and add screenshots + a `.pbix` in the repo).
2. Fill in `docs/README_template.md`: problem, data, approach, key findings, recommendations, how to reproduce. Add dashboard screenshots to `images/`.
3. Write a 400-word LinkedIn case study (template below). Add the project to your resume.

## PHASE 9 - Interview prep
Practise a **90-second walkthrough**: *Problem → data & cleaning → the true-ROAS insight → top 3 recommendations → ₹ impact.* Be ready for:
- "Why quarantine instead of delete?" · "Why is contribution efficiency better than ROAS?" · "What are the limits of this analysis?" (attribution/incrementality: brand search and retargeting look great because they harvest demand that other channels created; margins and RTO costs are assumptions; the reallocation assumes diminishing returns of 70%).
- "What would you do with 3 more months?" → add multi-touch attribution, cohort LTV/repeat purchase, automate refresh with SQL Agent + Power BI scheduled refresh.

---
## Answer key (look only after your own analysis)
- Blended **reported ROAS 3.47x → true Net ROAS 3.16x**; RTO rate 8.8%; COD share 38.6%; blended CPA ≈ ₹250; CAC for new customers ≈ ₹476. Profit after ads ≈ **₹2.2 Cr** on ₹4.93 Cr spend.
- **8 campaigns ("Cut") consume ~36% of spend** with contribution efficiency ~0.71 (every ₹1 returns ₹0.71): includes YouTube Awareness Shorts (ROAS < 1), PMax Broad, Prospecting Carousel Haircare, Quiz Funnel, Demand Gen, Macro-Influencer, Generic Vitamin C Search, and Lookalike Wellness. **13 "Scale" campaigns get only ~30% of spend** at efficiency ~2.57.
- **Reallocating 20% of Cut spend (~₹35.6 L) to Scale at 70% marginal efficiency ≈ +₹38.7 L profit (~+17.6%).**
- Brand Search and Cart-Abandoner retargeting have ROAS ≈ 10x, but they mostly capture demand created elsewhere - don't over-scale them.
- **Creative fatigue:** MT-002 Carousel ROAS fell from 1.53 (Q2) to 0.97 (Q4); **Advantage+ Ayurveda (MT-006)** improved from 3.10 to 4.15.
- **Tier-2 trap:** CPC ₹5.12 vs ₹7.46 in metros (-31%), but RTO 16.5% vs 7.4% → cost per delivered order ≈ ₹280 in both. Best: Tier-1 (Pune, Ahmedabad) ≈ ₹247. Delhi NCR/Mumbai are the most expensive per delivered order (~₹302 / ₹286).
- **MT-008 Tier-2 Hindi creatives:** gross ROAS 3.65 looks great, but ~16% RTO drags true ROAS to ~3.07.
- **Festive:** festive days avg higher CPC (₹7.35 vs ₹6.75) but CVR 3.02% vs 2.67%; Diwali peak CPC ≈ ₹8.88 (+29% vs average). Marketplaces (Amazon / Flipkart) surge during Navratri-BBD and Republic Day.
- **Salary-week effect:** CVR 2.98% in days 1-7 of the month vs 2.68% otherwise.
- **Budget:** Meta overspent October by ~28% vs plan (Diwali auction inflation).

---
## Resume bullets (adapt numbers to what *you* find)
- Built an end-to-end campaign ROI dashboard (SQL Server + Power BI) on 93K rows of simulated Indian D2C ad data covering ₹4.9 Cr spend across 6 platforms and 27 campaigns.
- Cleaned messy multi-source data in T-SQL (date/currency parsing, city standardisation, de-duplication, outlier quarantine), reconciling 93,820 raw rows to 93,249 trusted rows.
- Designed a **net-of-RTO ROAS and contribution-efficiency** framework showing reported ROAS of 3.47x overstated true return (3.16x); classified campaigns as Scale / Optimise / Cut.
- Modelled a budget reallocation scenario projecting **~₹39 L (+18%) profit uplift** by shifting 20% of spend from loss-making campaigns; wrote 40+ DAX measures including time intelligence and what-if parameters.

## LinkedIn post template
> I analysed ₹4.9 Cr of (simulated) D2C ad spend and found that **36% of it was losing money**.
> Platform ROAS said 3.5x. After RTO and product margins, 8 of 27 campaigns returned less than ₹1 per ₹1 spent.
> What I did: cleaned 93K messy rows in SQL → modelled true ROAS in Power BI → simulated moving 20% of budget → **+₹39 L profit**.
> Biggest surprise: Tier-2 cities have 31% cheaper clicks but 2x the RTO, so the savings vanish.
> Dashboard + SQL + DAX on GitHub: [link]  #DataAnalytics #PowerBI #SQL #DigitalMarketing #India
