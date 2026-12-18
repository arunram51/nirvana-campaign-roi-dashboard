/* =====================================================================
   02_clean_and_build_fact.sql
   Purpose : Turn stg.raw_ad_performance (messy) into mkt.fact_ad_performance (trusted)
   Pipeline: RAW -> typed -> de-duplicated -> quarantine bad rows -> FACT
   Every decision below is something to explain in your README / interview.
   ===================================================================== */
USE NirvaanaMarketing;
GO

/* ---------- STEP 0: PROFILE THE MESS FIRST (do this before cleaning) ---------- */
-- 0a. Which date formats exist?
SELECT CASE WHEN report_date LIKE '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]' THEN 'yyyy-mm-dd'
            WHEN report_date LIKE '[0-9][0-9]-[0-9][0-9]-[0-9][0-9][0-9][0-9]' THEN 'dd-mm-yyyy'
            ELSE 'OTHER' END AS date_format, COUNT(*) AS rows_
FROM stg.raw_ad_performance GROUP BY CASE WHEN report_date LIKE '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]' THEN 'yyyy-mm-dd'
            WHEN report_date LIKE '[0-9][0-9]-[0-9][0-9]-[0-9][0-9][0-9][0-9]' THEN 'dd-mm-yyyy' ELSE 'OTHER' END;
-- 0b. How many spellings of each city?
SELECT city, COUNT(*) AS rows_ FROM stg.raw_ad_performance GROUP BY city ORDER BY city;
-- 0c. Spend stored as text with "Rs." and Indian digit grouping (e.g. Rs. 1,23,456.00)
SELECT TOP 10 spend_inr FROM stg.raw_ad_performance WHERE spend_inr LIKE 'Rs.%';
-- 0d. Blank clicks, odd campaign IDs
SELECT COUNT(*) AS blank_clicks FROM stg.raw_ad_performance WHERE NULLIF(LTRIM(RTRIM(clicks)),'') IS NULL;
SELECT DISTINCT campaign_id FROM stg.raw_ad_performance
WHERE campaign_id <> UPPER(LTRIM(RTRIM(campaign_id))) COLLATE Latin1_General_CS_AS   -- lower-case IDs
   OR DATALENGTH(campaign_id) <> DATALENGTH(LTRIM(RTRIM(campaign_id)));               -- trailing spaces
GO

/* ---------- STEP 1: CITY MAPPING TABLE ---------- */
DROP TABLE IF EXISTS stg.city_map;
CREATE TABLE stg.city_map (city_key VARCHAR(50) NOT NULL PRIMARY KEY, city_clean VARCHAR(50) NOT NULL);
INSERT INTO stg.city_map (city_key, city_clean) VALUES
 ('mumbai','Mumbai'),('bombay','Mumbai'),
 ('delhi ncr','Delhi NCR'),('delhi-ncr','Delhi NCR'),('new delhi','Delhi NCR'),('gurgaon','Delhi NCR'),('delhi','Delhi NCR'),
 ('bengaluru','Bengaluru'),('bangalore','Bengaluru'),('blr','Bengaluru'),
 ('hyderabad','Hyderabad'),('hyd','Hyderabad'),
 ('chennai','Chennai'),('madras','Chennai'),
 ('pune','Pune'),
 ('kolkata','Kolkata'),('calcutta','Kolkata'),
 ('ahmedabad','Ahmedabad'),('ahmd','Ahmedabad'),
 ('jaipur','Jaipur'),('lucknow','Lucknow');
GO

/* ---------- STEP 2: CAST TO PROPER TYPES ----------
   - two date formats -> DATE (explicit style codes: 23 = yyyy-mm-dd, 105 = dd-mm-yyyy)
   - "Rs. 1,23,456.00" -> 123456.00
   - campaign_id trimmed + upper-cased, city mapped to the canonical name
   - TRY_CONVERT returns NULL instead of failing, so bad values stay visible */
DROP TABLE IF EXISTS stg.ad_typed;
SELECT
    CASE WHEN r.report_date LIKE '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]' THEN TRY_CONVERT(date, r.report_date, 23)
         WHEN r.report_date LIKE '[0-9][0-9]-[0-9][0-9]-[0-9][0-9][0-9][0-9]' THEN TRY_CONVERT(date, r.report_date, 105)
    END                                                                   AS report_date,
    UPPER(LTRIM(RTRIM(r.campaign_id)))                                    AS campaign_id,
    cm.city_clean                                                         AS city,
    TRY_CONVERT(int, NULLIF(LTRIM(RTRIM(r.impressions)), ''))             AS impressions,
    TRY_CONVERT(int, NULLIF(LTRIM(RTRIM(r.clicks)), ''))                  AS clicks,
    TRY_CONVERT(decimal(14,2), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(r.spend_inr)), 'Rs.', ''), ',', ''), ' ', ''))             AS spend_inr,
    TRY_CONVERT(int, NULLIF(LTRIM(RTRIM(r.add_to_carts)), ''))            AS add_to_carts,
    TRY_CONVERT(int, NULLIF(LTRIM(RTRIM(r.orders)), ''))                  AS orders,
    TRY_CONVERT(int, NULLIF(LTRIM(RTRIM(r.new_customer_orders)), ''))     AS new_customer_orders,
    TRY_CONVERT(int, NULLIF(LTRIM(RTRIM(r.cod_orders)), ''))              AS cod_orders,
    TRY_CONVERT(int, NULLIF(LTRIM(RTRIM(r.rto_orders)), ''))              AS rto_orders,
    TRY_CONVERT(decimal(14,2), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(r.gross_revenue_inr)), 'Rs.', ''), ',', ''), ' ', ''))     AS gross_revenue_inr,
    TRY_CONVERT(decimal(14,2), REPLACE(REPLACE(REPLACE(LTRIM(RTRIM(r.rto_revenue_inr)), 'Rs.', ''), ',', ''), ' ', ''))       AS rto_revenue_inr
INTO stg.ad_typed
FROM stg.raw_ad_performance AS r
LEFT JOIN stg.city_map AS cm ON cm.city_key = LOWER(LTRIM(RTRIM(r.city)));

-- CHECK: nothing should have failed to parse (expect 0 rows)
SELECT * FROM stg.ad_typed
WHERE report_date IS NULL OR city IS NULL OR spend_inr IS NULL OR gross_revenue_inr IS NULL
   OR campaign_id NOT IN (SELECT campaign_id FROM mkt.dim_campaign);
GO

/* ---------- STEP 3: REMOVE EXACT DUPLICATES ----------
   Business grain = one row per date + campaign + city. */
DROP TABLE IF EXISTS stg.ad_dedup;
WITH ranked AS (
    SELECT t.*, ROW_NUMBER() OVER (PARTITION BY report_date, campaign_id, city ORDER BY (SELECT NULL)) AS rn
    FROM stg.ad_typed AS t
)
SELECT report_date, campaign_id, city, impressions, clicks, spend_inr, add_to_carts, orders,
       new_customer_orders, cod_orders, rto_orders, gross_revenue_inr, rto_revenue_inr
INTO stg.ad_dedup
FROM ranked WHERE rn = 1;

SELECT (SELECT COUNT(*) FROM stg.ad_typed) AS rows_before,
       (SELECT COUNT(*) FROM stg.ad_dedup) AS rows_after,
       (SELECT COUNT(*) FROM stg.ad_typed) - (SELECT COUNT(*) FROM stg.ad_dedup) AS duplicates_removed;   -- expect 560
GO

/* ---------- STEP 4: CAMPAIGN MEDIAN CPC (used to detect outliers + impute clicks) ---------- */
DROP TABLE IF EXISTS stg.campaign_median_cpc;
WITH cpc AS (
    SELECT campaign_id, spend_inr / NULLIF(clicks, 0) AS cpc
    FROM stg.ad_dedup WHERE spend_inr > 0 AND clicks > 0
)
SELECT DISTINCT campaign_id,
       PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY cpc) OVER (PARTITION BY campaign_id) AS median_cpc
INTO stg.campaign_median_cpc
FROM cpc;
GO

/* ---------- STEP 5: QUARANTINE IMPOSSIBLE ROWS (don't silently delete!) ----------
   Rules: negative spend | clicks > impressions | CPC more than 10x the campaign median
   (typical cause: a decimal-shift / keying error). Rows are parked in a table
   with the reason so the business can review them. Expect 11 rows. */
DROP TABLE IF EXISTS mkt.dq_quarantine;
SELECT d.*,
       CASE WHEN d.spend_inr < 0                                   THEN 'Negative spend'
            WHEN d.clicks > d.impressions                          THEN 'Clicks greater than impressions'
            WHEN d.spend_inr / NULLIF(d.clicks, 0) > 10 * m.median_cpc THEN 'CPC > 10x campaign median (possible decimal shift)'
       END AS dq_reason
INTO mkt.dq_quarantine
FROM stg.ad_dedup AS d
JOIN stg.campaign_median_cpc AS m ON m.campaign_id = d.campaign_id
WHERE d.spend_inr < 0
   OR d.clicks > d.impressions
   OR d.spend_inr / NULLIF(d.clicks, 0) > 10 * m.median_cpc;

SELECT dq_reason, COUNT(*) AS rows_ FROM mkt.dq_quarantine GROUP BY dq_reason;
GO

/* ---------- STEP 6: BUILD THE TRUSTED FACT TABLE ----------
   Blank clicks (372 rows) are imputed as spend / campaign-median CPC and flagged
   with is_clicks_imputed = 1 so the assumption is transparent. */
DROP TABLE IF EXISTS mkt.fact_ad_performance;
CREATE TABLE mkt.fact_ad_performance (
    ad_perf_id           INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    report_date          DATE         NOT NULL REFERENCES mkt.dim_date([date]),
    campaign_id          VARCHAR(10)  NOT NULL REFERENCES mkt.dim_campaign(campaign_id),
    city                 VARCHAR(50)  NOT NULL REFERENCES mkt.dim_city(city),
    impressions          INT NOT NULL,
    clicks               INT NOT NULL,
    is_clicks_imputed    BIT NOT NULL DEFAULT 0,
    spend_inr            DECIMAL(14,2) NOT NULL,
    add_to_carts         INT NOT NULL,
    orders               INT NOT NULL,
    new_customer_orders  INT NOT NULL,
    cod_orders           INT NOT NULL,
    rto_orders           INT NOT NULL,
    gross_revenue_inr    DECIMAL(14,2) NOT NULL,
    rto_revenue_inr      DECIMAL(14,2) NOT NULL,
    CONSTRAINT uq_fact_grain UNIQUE (report_date, campaign_id, city)
);

INSERT INTO mkt.fact_ad_performance
    (report_date, campaign_id, city, impressions, clicks, is_clicks_imputed, spend_inr, add_to_carts,
     orders, new_customer_orders, cod_orders, rto_orders, gross_revenue_inr, rto_revenue_inr)
SELECT d.report_date, d.campaign_id, d.city, d.impressions,
       COALESCE(d.clicks, CAST(ROUND(d.spend_inr / m.median_cpc, 0) AS int)),
       CASE WHEN d.clicks IS NULL THEN 1 ELSE 0 END,
       d.spend_inr, d.add_to_carts, d.orders, d.new_customer_orders, d.cod_orders, d.rto_orders,
       d.gross_revenue_inr, d.rto_revenue_inr
FROM stg.ad_dedup AS d
JOIN stg.campaign_median_cpc AS m ON m.campaign_id = d.campaign_id
WHERE NOT EXISTS (SELECT 1 FROM mkt.dq_quarantine q
                  WHERE q.report_date = d.report_date AND q.campaign_id = d.campaign_id AND q.city = d.city);

CREATE INDEX ix_fact_campaign ON mkt.fact_ad_performance (campaign_id) INCLUDE (spend_inr, gross_revenue_inr);
CREATE INDEX ix_fact_city     ON mkt.fact_ad_performance (city);
GO

/* ---------- STEP 7: RECONCILIATION (put this table in your README!) ---------- */
SELECT 'Raw rows loaded'          AS step, COUNT(*) AS rows_ FROM stg.raw_ad_performance UNION ALL   -- 93,820
SELECT 'After de-duplication',    COUNT(*) FROM stg.ad_dedup               UNION ALL   -- 93,260
SELECT 'Quarantined (bad rows)',  COUNT(*) FROM mkt.dq_quarantine          UNION ALL   -- 11
SELECT 'Final fact table',        COUNT(*) FROM mkt.fact_ad_performance;               -- 93,249

SELECT COUNT(*) AS imputed_click_rows FROM mkt.fact_ad_performance WHERE is_clicks_imputed = 1;   -- ~372 (a few may be quarantined)
SELECT ROUND(SUM(spend_inr), 0) AS total_spend, ROUND(SUM(gross_revenue_inr), 0) AS total_gross_revenue FROM mkt.fact_ad_performance;
-- expect total_spend ~ 49,278,560 and gross revenue ~ 170,778,632 (within ~0.1%)
