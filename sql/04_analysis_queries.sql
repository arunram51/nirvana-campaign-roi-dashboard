/* =====================================================================
   04_analysis_queries.sql  -  the business questions behind the dashboard
   Run each query, screenshot the result, and write ONE sentence of insight
   under it in your README. Recruiters read insights, not syntax.
   ===================================================================== */
USE NirvaanaMarketing;
GO

/* Q1. Platform scorecard: reported ROAS vs TRUE (net-of-RTO) ROAS ------------
   Business question: "Which platforms really make us money?" */
SELECT c.platform,
       SUM(f.spend_inr)                                                        AS spend,
       SUM(f.orders)                                                           AS orders,
       SUM(f.gross_revenue_inr)                                                AS gross_revenue,
       SUM(f.net_revenue_inr)                                                  AS net_revenue,
       ROUND(SUM(f.gross_revenue_inr) / NULLIF(SUM(f.spend_inr), 0), 2)        AS platform_roas,
       ROUND(SUM(f.net_revenue_inr)   / NULLIF(SUM(f.spend_inr), 0), 2)        AS net_roas,
       ROUND(SUM(f.spend_inr) / NULLIF(SUM(f.orders), 0), 0)                   AS cpa,
       ROUND(100.0 * SUM(f.rto_orders) / NULLIF(SUM(f.orders), 0), 1)          AS rto_pct,
       ROUND(SUM(f.contribution_before_ads_inr) / NULLIF(SUM(f.spend_inr), 0), 2) AS contribution_efficiency
FROM mkt.vw_fact_ad_performance AS f
JOIN mkt.dim_campaign AS c ON c.campaign_id = f.campaign_id
GROUP BY c.platform
ORDER BY spend DESC;

/* Q2. Campaign ranking with Scale / Optimise / Cut ---------------------------
   Business question: "Which campaigns deserve more / less budget?" */
SELECT campaign_id, campaign_name, platform,
       ROUND(spend, 0) AS spend, ROUND(platform_roas, 2) AS platform_roas, ROUND(net_roas, 2) AS net_roas,
       ROUND(contribution_efficiency, 2) AS contribution_efficiency,
       ROUND(profit_after_ads, 0) AS profit_after_ads, recommendation
FROM mkt.vw_campaign_scorecard
ORDER BY contribution_efficiency;

/* Q3. Share of budget sitting in each recommendation bucket ------------------ */
SELECT recommendation,
       COUNT(*)                                                    AS campaigns,
       ROUND(SUM(spend), 0)                                        AS spend,
       ROUND(100.0 * SUM(spend) / SUM(SUM(spend)) OVER (), 1)      AS pct_of_total_spend,
       ROUND(SUM(contribution) / SUM(spend), 2)                    AS contribution_efficiency,
       ROUND(SUM(profit_after_ads), 0)                             AS profit_after_ads
FROM mkt.vw_campaign_scorecard
GROUP BY recommendation;

/* Q4. Monthly trend with month-over-month change (LAG window function) ------ */
WITH monthly AS (
    SELECT d.month_start_date,
           SUM(f.spend_inr) AS spend, SUM(f.net_revenue_inr) AS net_revenue, SUM(f.orders) AS orders
    FROM mkt.vw_fact_ad_performance AS f
    JOIN mkt.dim_date AS d ON d.[date] = f.report_date
    GROUP BY d.month_start_date
)
SELECT month_start_date, ROUND(spend, 0) AS spend, ROUND(net_revenue, 0) AS net_revenue,
       ROUND(net_revenue / spend, 2) AS net_roas,
       ROUND(100.0 * (spend - LAG(spend) OVER (ORDER BY month_start_date))
                   / NULLIF(LAG(spend) OVER (ORDER BY month_start_date), 0), 1) AS spend_mom_pct,
       ROUND((net_revenue / spend) - LAG(net_revenue / spend) OVER (ORDER BY month_start_date), 2) AS net_roas_change
FROM monthly
ORDER BY month_start_date;

/* Q5. City tier economics: cheap clicks vs RTO reality ----------------------
   Business question: "Is Tier-2 really cheaper once RTO is counted?" */
SELECT ci.city_tier,
       ROUND(SUM(f.spend_inr) / NULLIF(SUM(f.clicks), 0), 2)                                   AS cpc,
       ROUND(SUM(f.spend_inr) / NULLIF(SUM(f.orders), 0), 0)                                   AS cpa,
       ROUND(100.0 * SUM(f.rto_orders) / NULLIF(SUM(f.orders), 0), 1)                          AS rto_pct,
       ROUND(SUM(f.spend_inr) / NULLIF(SUM(f.orders) - SUM(f.rto_orders), 0), 0)               AS cost_per_delivered_order,
       ROUND(SUM(f.net_revenue_inr) / NULLIF(SUM(f.spend_inr), 0), 2)                          AS net_roas
FROM mkt.vw_fact_ad_performance AS f
JOIN mkt.dim_city AS ci ON ci.city = f.city
GROUP BY ci.city_tier
ORDER BY cost_per_delivered_order;

/* Q5b. Same view per city ---------------------------------------------------- */
SELECT ci.city, ci.city_tier,
       ROUND(SUM(f.spend_inr), 0) AS spend,
       ROUND(SUM(f.spend_inr) / NULLIF(SUM(f.orders) - SUM(f.rto_orders), 0), 0)  AS cost_per_delivered_order,
       ROUND(100.0 * SUM(f.rto_orders) / NULLIF(SUM(f.orders), 0), 1)             AS rto_pct,
       ROUND(100.0 * SUM(f.cod_orders) / NULLIF(SUM(f.orders), 0), 1)             AS cod_pct
FROM mkt.vw_fact_ad_performance AS f
JOIN mkt.dim_city AS ci ON ci.city = f.city
GROUP BY ci.city, ci.city_tier
ORDER BY cost_per_delivered_order;

/* Q6. Festive vs normal days ------------------------------------------------- */
SELECT d.is_festive_period,
       COUNT(DISTINCT d.[date])                                                  AS days,
       ROUND(SUM(f.spend_inr) / COUNT(DISTINCT d.[date]), 0)                     AS avg_daily_spend,
       ROUND(SUM(f.spend_inr) / NULLIF(SUM(f.clicks), 0), 2)                     AS cpc,
       ROUND(100.0 * SUM(f.orders) / NULLIF(SUM(f.clicks), 0), 2)                AS cvr_pct,
       ROUND(SUM(f.gross_revenue_inr) / NULLIF(SUM(f.spend_inr), 0), 2)          AS platform_roas
FROM mkt.vw_fact_ad_performance AS f
JOIN mkt.dim_date AS d ON d.[date] = f.report_date
GROUP BY d.is_festive_period;

/* Q6b. Event-by-event view (Diwali, BBD, Republic Day...) --------------------- */
SELECT d.event_name,
       ROUND(SUM(f.spend_inr), 0)                                       AS spend,
       ROUND(SUM(f.spend_inr) / NULLIF(SUM(f.clicks), 0), 2)            AS cpc,
       ROUND(SUM(f.gross_revenue_inr) / NULLIF(SUM(f.spend_inr), 0), 2) AS platform_roas
FROM mkt.vw_fact_ad_performance AS f
JOIN mkt.dim_date AS d ON d.[date] = f.report_date
WHERE d.event_name IS NOT NULL AND d.event_name <> ''
GROUP BY d.event_name
ORDER BY spend DESC;

/* Q7. Budget vs actual by platform & month ------------------------------------ */
WITH actual AS (
    SELECT d.month_start_date, c.platform, SUM(f.spend_inr) AS actual_spend
    FROM mkt.vw_fact_ad_performance AS f
    JOIN mkt.dim_date AS d ON d.[date] = f.report_date
    JOIN mkt.dim_campaign AS c ON c.campaign_id = f.campaign_id
    GROUP BY d.month_start_date, c.platform
)
SELECT a.month_start_date, a.platform, b.planned_spend_inr, ROUND(a.actual_spend, 0) AS actual_spend,
       ROUND(100.0 * a.actual_spend / b.planned_spend_inr, 1) AS utilisation_pct
FROM actual AS a
JOIN mkt.budget_plan AS b ON b.month_start_date = a.month_start_date AND b.platform = a.platform
WHERE a.actual_spend > 1.10 * b.planned_spend_inr OR a.actual_spend < 0.90 * b.planned_spend_inr   -- only big misses
ORDER BY utilisation_pct DESC;

/* Q8. Customer acquisition cost (new customers only) by platform ------------- */
SELECT c.platform,
       ROUND(SUM(f.spend_inr) / NULLIF(SUM(f.new_customer_orders), 0), 0) AS cac_new_customer,
       ROUND(100.0 * SUM(f.new_customer_orders) / NULLIF(SUM(f.orders), 0), 1) AS new_customer_pct
FROM mkt.vw_fact_ad_performance AS f
JOIN mkt.dim_campaign AS c ON c.campaign_id = f.campaign_id
GROUP BY c.platform
ORDER BY cac_new_customer;

/* Q9. Funnel by platform: impression -> click -> add-to-cart -> order -> delivered */
SELECT c.platform,
       SUM(f.impressions) AS impressions, SUM(f.clicks) AS clicks, SUM(f.add_to_carts) AS add_to_carts,
       SUM(f.orders) AS orders, SUM(f.orders) - SUM(f.rto_orders) AS delivered_orders,
       ROUND(100.0 * SUM(f.clicks) / SUM(f.impressions), 2)        AS ctr_pct,
       ROUND(100.0 * SUM(f.add_to_carts) / SUM(f.clicks), 1)       AS click_to_cart_pct,
       ROUND(100.0 * SUM(f.orders) / NULLIF(SUM(f.add_to_carts), 0), 1) AS cart_to_order_pct
FROM mkt.vw_fact_ad_performance AS f
JOIN mkt.dim_campaign AS c ON c.campaign_id = f.campaign_id
GROUP BY c.platform
ORDER BY impressions DESC;

/* Q10. 7-day rolling net ROAS (window frame) ---------------------------------- */
WITH daily AS (
    SELECT report_date, SUM(spend_inr) AS spend, SUM(net_revenue_inr) AS net_revenue
    FROM mkt.vw_fact_ad_performance GROUP BY report_date
)
SELECT report_date, ROUND(spend, 0) AS spend,
       ROUND(SUM(net_revenue) OVER (ORDER BY report_date ROWS BETWEEN 6 PRECEDING AND CURRENT ROW)
           / NULLIF(SUM(spend) OVER (ORDER BY report_date ROWS BETWEEN 6 PRECEDING AND CURRENT ROW), 0), 2) AS net_roas_7d
FROM daily
ORDER BY report_date;

/* Q11. Salary-week effect (first 7 days of month) ------------------------------ */
SELECT d.is_salary_week,
       ROUND(100.0 * SUM(f.orders) / NULLIF(SUM(f.clicks), 0), 2) AS cvr_pct,
       ROUND(SUM(f.gross_revenue_inr) / NULLIF(SUM(f.spend_inr), 0), 2) AS platform_roas
FROM mkt.vw_fact_ad_performance AS f
JOIN mkt.dim_date AS d ON d.[date] = f.report_date
GROUP BY d.is_salary_week;

/* Q12. Creative-fatigue check: quarterly ROAS for two Meta campaigns ----------- */
SELECT f.campaign_id, d.fiscal_quarter,
       ROUND(SUM(f.gross_revenue_inr) / NULLIF(SUM(f.spend_inr), 0), 2) AS platform_roas
FROM mkt.vw_fact_ad_performance AS f
JOIN mkt.dim_date AS d ON d.[date] = f.report_date
WHERE f.campaign_id IN ('MT-002', 'MT-006')
GROUP BY f.campaign_id, d.fiscal_quarter
ORDER BY f.campaign_id, d.fiscal_quarter;

/* Q13. THE MONEY SLIDE - budget reallocation simulation -----------------------
   Move 20% of spend from "Cut" campaigns to "Scale" campaigns.
   Assumption: scale campaigns only deliver 70% of their historical efficiency
   on the extra rupees (diminishing returns). Change @move_pct / @marginal to test.
   profit change = moved x ( scale_eff x marginal - cut_eff ) */
DECLARE @move_pct DECIMAL(4,2) = 0.20, @marginal DECIMAL(4,2) = 0.70;
WITH b AS (
    SELECT recommendation, SUM(spend) AS spend, SUM(contribution) AS contribution
    FROM mkt.vw_campaign_scorecard GROUP BY recommendation
)
SELECT ROUND(c.spend * @move_pct, 0)                                                   AS rupees_moved,
       ROUND(c.contribution / c.spend, 2)                                              AS cut_efficiency,
       ROUND(s.contribution / s.spend, 2)                                              AS scale_efficiency,
       ROUND(c.spend * @move_pct * ((s.contribution / s.spend) * @marginal - (c.contribution / c.spend)), 0) AS estimated_profit_gain
FROM b AS c CROSS JOIN b AS s
WHERE c.recommendation = 'Cut' AND s.recommendation = 'Scale';
