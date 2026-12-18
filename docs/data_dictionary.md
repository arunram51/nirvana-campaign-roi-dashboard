# Data Dictionary
All money is in **₹ INR, excluding GST** (Indian advertisers pay 18% GST on ad spend, recoverable as input tax credit, so analysis uses ex-GST values). Data is **synthetic**.

## fact_ad_performance (grain: date x campaign x city; 93,249 rows after cleaning)
| Column | Meaning |
|---|---|
| report_date | Date of activity |
| campaign_id / city | Foreign keys |
| impressions, clicks | Ad delivery metrics |
| is_clicks_imputed | 1 if the blank clicks value was estimated |
| spend_inr | Ad cost (affiliates / influencers: commission or fee attributed daily) |
| add_to_carts | Add-to-cart events |
| orders | Orders attributed to the campaign (platform-reported, gross) |
| new_customer_orders | Orders from first-time customers |
| cod_orders | Cash-on-Delivery orders (marketplaces: modelled approximately) |
| rto_orders | Orders lost to RTO / cancellation / return (COD refusals + prepaid cancellations) |
| gross_revenue_inr | Order value before RTO (what ad platforms report) |
| rto_revenue_inr | Order value lost to RTO |
| net_revenue_inr (view) | gross - RTO revenue |
| rto_logistics_cost_inr (view) | RTO orders x per-order logistics loss |
| contribution_before_ads_inr (view) | net revenue x contribution margin% - RTO logistics cost |

## dim_campaign
campaign_id, campaign_name, platform (Google Ads / Meta Ads / Amazon Ads / Flipkart Ads / Influencer / Affiliate), channel_group, campaign_type, objective, funnel_stage (Top/Mid/Bottom), product_category, start_date, end_date, status (Active/Paused).
## dim_city
city, state, region, city_tier (Metro / Tier-1 / Tier-2) - 10 cities.
## dim_product_category
product_category (Skincare, Haircare, Wellness, Ayurveda), contribution_margin_pct (0.40-0.50; after COGS, shipping, packaging, payment fees), rto_logistics_cost_inr (₹80-95).
## dim_date
date, year, month_num, month_name, month_short, month_start_date, year_month_sort, fiscal_year (Apr-Mar), fiscal_quarter, iso_week, day_name, day_of_week_num, is_weekend, is_salary_week (days 1-7), event_name, event_type, is_festive_period.
Events (dates approximate): IPL 2025, Mother's Day, Raksha Bandhan, Independence Day Sale, Navratri + Great Indian Festival/BBD, Diwali Peak, Post-Diwali Lull, Black Friday, Year-End, Republic Day Sale, Valentine's Week.
## budget_plan
month_start_date, platform, planned_spend_inr.

## Key metric definitions
| Metric | Formula |
|---|---|
| CTR | clicks / impressions |
| CPC | spend / clicks |
| CVR | orders / clicks |
| CPA | spend / orders |
| Platform ROAS | gross revenue / spend |
| **Net ROAS** | (gross - RTO revenue) / spend |
| RTO rate | rto_orders / orders |
| **Contribution efficiency** | contribution_before_ads / spend (1.0 = break-even) |
| Status | Cut < 1.0 ≤ Optimise < 1.5 ≤ Scale |
