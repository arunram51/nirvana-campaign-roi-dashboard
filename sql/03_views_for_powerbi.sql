/* =====================================================================
   03_views_for_powerbi.sql
   Views = the clean "contract" Power BI connects to.
   Business logic that belongs in the warehouse (net revenue, contribution) lives here.
   ===================================================================== */
USE NirvaanaMarketing;
GO

/* Campaign dimension enriched with category economics */
CREATE OR ALTER VIEW mkt.vw_dim_campaign AS
SELECT c.campaign_id, c.campaign_name, c.platform, c.channel_group, c.campaign_type, c.objective,
       c.funnel_stage, c.product_category, c.start_date, c.end_date, c.status,
       p.contribution_margin_pct, p.rto_logistics_cost_inr
FROM mkt.dim_campaign AS c
JOIN mkt.dim_product_category AS p ON p.product_category = c.product_category;
GO

/* Fact with the money columns the business actually cares about:
   net_revenue         = revenue that survives RTO / returns / cancellations
   contribution_before_ads = net revenue x contribution margin - RTO logistics cost
   (If contribution_before_ads < spend, the campaign LOSES money.) */
CREATE OR ALTER VIEW mkt.vw_fact_ad_performance AS
SELECT f.ad_perf_id, f.report_date, f.campaign_id, f.city,
       f.impressions, f.clicks, f.is_clicks_imputed, f.spend_inr, f.add_to_carts, f.orders,
       f.new_customer_orders, f.cod_orders, f.rto_orders, f.gross_revenue_inr, f.rto_revenue_inr,
       f.gross_revenue_inr - f.rto_revenue_inr                                   AS net_revenue_inr,
       f.rto_orders * p.rto_logistics_cost_inr                                    AS rto_logistics_cost_inr,
       (f.gross_revenue_inr - f.rto_revenue_inr) * p.contribution_margin_pct
           - f.rto_orders * p.rto_logistics_cost_inr                              AS contribution_before_ads_inr
FROM mkt.fact_ad_performance AS f
JOIN mkt.dim_campaign         AS c ON c.campaign_id = f.campaign_id
JOIN mkt.dim_product_category AS p ON p.product_category = c.product_category;
GO

/* One row per campaign with the Scale / Optimise / Cut recommendation.
   contribution_efficiency = contribution before ads / spend.  1.0 = break-even.
   < 1.0 -> every Rs.1 of ads returns less than Rs.1 of contribution -> CUT
   1.0-1.5 -> OPTIMISE      >= 1.5 -> SCALE */
CREATE OR ALTER VIEW mkt.vw_campaign_scorecard AS
WITH agg AS (
    SELECT c.campaign_id, c.campaign_name, c.platform, c.channel_group, c.product_category,
           SUM(f.spend_inr) AS spend, SUM(f.impressions) AS impressions, SUM(f.clicks) AS clicks,
           SUM(f.orders) AS orders, SUM(f.rto_orders) AS rto_orders,
           SUM(f.gross_revenue_inr) AS gross_revenue, SUM(f.net_revenue_inr) AS net_revenue,
           SUM(f.contribution_before_ads_inr) AS contribution
    FROM mkt.vw_fact_ad_performance AS f
    JOIN mkt.dim_campaign AS c ON c.campaign_id = f.campaign_id
    GROUP BY c.campaign_id, c.campaign_name, c.platform, c.channel_group, c.product_category
)
SELECT *,
       gross_revenue / NULLIF(spend, 0)  AS platform_roas,
       net_revenue   / NULLIF(spend, 0)  AS net_roas,
       contribution  / NULLIF(spend, 0)  AS contribution_efficiency,
       contribution - spend              AS profit_after_ads,
       CASE WHEN contribution / NULLIF(spend, 0) < 1.0 THEN 'Cut'
            WHEN contribution / NULLIF(spend, 0) < 1.5 THEN 'Optimise'
            ELSE 'Scale' END             AS recommendation
FROM agg;
GO

-- quick test
SELECT TOP 5 * FROM mkt.vw_campaign_scorecard ORDER BY contribution_efficiency;
