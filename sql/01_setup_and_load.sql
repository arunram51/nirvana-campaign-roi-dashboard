/* =====================================================================
   01_setup_and_load.sql      (SQL Server 2017+ / Express / Developer)
   Project : Nirvaana Naturals - Campaign Performance & ROI Dashboard
   Purpose : Create database, staging + model tables, load all CSV files
   HOW TO  : 1) Copy the /data folder to C:\NirvaanaProject\data\
             2) Change @path below if you used a different folder
             3) Run the whole script in SSMS / Azure Data Studio
   NOTE    : If BULK INSERT gives a permissions error, use the SSMS
             wizard instead: right-click DB > Tasks > Import Flat File.
             (Load raw_ad_performance_messy.csv into stg.raw_ad_performance
              and keep EVERY column as text.)
   ===================================================================== */
IF DB_ID('NirvaanaMarketing') IS NULL CREATE DATABASE NirvaanaMarketing;
GO
USE NirvaanaMarketing;
GO
IF SCHEMA_ID('stg') IS NULL EXEC('CREATE SCHEMA stg');   -- staging: raw, untrusted data
IF SCHEMA_ID('mkt') IS NULL EXEC('CREATE SCHEMA mkt');   -- model: clean, trusted data
GO

/* ---------- 1. STAGING: every column is text on purpose ----------
   Dirty data (mixed date formats, "Rs. 1,23,456.00", blanks) would make a
   typed load fail. Land it as text, then clean it with SQL (script 02). */
DROP TABLE IF EXISTS stg.raw_ad_performance;
CREATE TABLE stg.raw_ad_performance (
    report_date          NVARCHAR(30),
    campaign_id          NVARCHAR(30),
    city                 NVARCHAR(60),
    impressions          NVARCHAR(30),
    clicks               NVARCHAR(30),
    spend_inr            NVARCHAR(40),
    add_to_carts         NVARCHAR(30),
    orders               NVARCHAR(30),
    new_customer_orders  NVARCHAR(30),
    cod_orders           NVARCHAR(30),
    rto_orders           NVARCHAR(30),
    gross_revenue_inr    NVARCHAR(40),
    rto_revenue_inr      NVARCHAR(40)
);

/* ---------- 2. MODEL: dimension tables (clean files, typed) ---------- */
DROP TABLE IF EXISTS mkt.fact_ad_performance;   -- drop dependents first
DROP TABLE IF EXISTS mkt.budget_plan;
DROP TABLE IF EXISTS mkt.dim_campaign;
DROP TABLE IF EXISTS mkt.dim_product_category;
DROP TABLE IF EXISTS mkt.dim_city;
DROP TABLE IF EXISTS mkt.dim_date;

CREATE TABLE mkt.dim_city (
    city        VARCHAR(50) NOT NULL PRIMARY KEY,
    state       VARCHAR(50) NOT NULL,
    region      VARCHAR(20) NOT NULL,
    city_tier   VARCHAR(10) NOT NULL
);
CREATE TABLE mkt.dim_product_category (
    product_category          VARCHAR(30) NOT NULL PRIMARY KEY,
    contribution_margin_pct   DECIMAL(5,2) NOT NULL,   -- after COGS, shipping, packaging, payment fees; BEFORE ad spend
    rto_logistics_cost_inr    DECIMAL(8,2) NOT NULL    -- avg forward+return shipping lost per RTO order
);
CREATE TABLE mkt.dim_campaign (
    campaign_id       VARCHAR(10)  NOT NULL PRIMARY KEY,
    campaign_name     VARCHAR(100) NOT NULL,
    platform          VARCHAR(30)  NOT NULL,
    channel_group     VARCHAR(40)  NOT NULL,
    campaign_type     VARCHAR(40)  NOT NULL,
    objective         VARCHAR(30)  NOT NULL,
    funnel_stage      VARCHAR(15)  NOT NULL,
    product_category  VARCHAR(30)  NOT NULL REFERENCES mkt.dim_product_category(product_category),
    start_date        DATE NOT NULL,
    end_date          DATE NOT NULL,
    status            VARCHAR(10) NOT NULL
);
CREATE TABLE mkt.dim_date (
    [date]            DATE NOT NULL PRIMARY KEY,
    [year]            INT, month_num INT, month_name VARCHAR(12), month_short VARCHAR(4),
    month_start_date  DATE, year_month_sort INT, fiscal_year VARCHAR(10), fiscal_quarter VARCHAR(3),
    iso_week          INT, day_name VARCHAR(12), day_of_week_num INT,
    is_weekend        BIT, is_salary_week BIT,
    event_name        VARCHAR(60) NULL, event_type VARCHAR(20) NULL, is_festive_period BIT
);
CREATE TABLE mkt.budget_plan (
    month_start_date   DATE NOT NULL,
    platform           VARCHAR(30) NOT NULL,
    planned_spend_inr  INT NOT NULL,
    CONSTRAINT pk_budget PRIMARY KEY (month_start_date, platform)
);
GO

/* ---------- 3. LOAD CSV FILES ---------- */
DECLARE @path NVARCHAR(300) = N'C:\NirvaanaProject\data\';     -- <<< change if needed
DECLARE @opts NVARCHAR(200) = N' WITH (FORMAT=''CSV'', FIRSTROW=2, CODEPAGE=''65001'', TABLOCK);';
DECLARE @sql  NVARCHAR(MAX);

SET @sql = N'BULK INSERT stg.raw_ad_performance      FROM ''' + @path + N'raw_ad_performance_messy.csv''' + @opts; EXEC sp_executesql @sql;
SET @sql = N'BULK INSERT mkt.dim_city                FROM ''' + @path + N'dim_city.csv'''                  + @opts; EXEC sp_executesql @sql;
SET @sql = N'BULK INSERT mkt.dim_product_category    FROM ''' + @path + N'dim_product_category.csv'''      + @opts; EXEC sp_executesql @sql;
SET @sql = N'BULK INSERT mkt.dim_campaign            FROM ''' + @path + N'dim_campaign.csv'''              + @opts; EXEC sp_executesql @sql;
SET @sql = N'BULK INSERT mkt.dim_date                FROM ''' + @path + N'dim_date.csv'''                  + @opts; EXEC sp_executesql @sql;
SET @sql = N'BULK INSERT mkt.budget_plan             FROM ''' + @path + N'budget_plan.csv'''               + @opts; EXEC sp_executesql @sql;
GO

/* ---------- 4. CHECKPOINT: row counts must match ---------- */
SELECT 'stg.raw_ad_performance' AS table_name, COUNT(*) AS row_count, 93820 AS expected FROM stg.raw_ad_performance UNION ALL
SELECT 'mkt.dim_city',             COUNT(*), 10  FROM mkt.dim_city             UNION ALL
SELECT 'mkt.dim_product_category', COUNT(*), 4   FROM mkt.dim_product_category UNION ALL
SELECT 'mkt.dim_campaign',         COUNT(*), 27  FROM mkt.dim_campaign         UNION ALL
SELECT 'mkt.dim_date',             COUNT(*), 365 FROM mkt.dim_date             UNION ALL
SELECT 'mkt.budget_plan',          COUNT(*), 72  FROM mkt.budget_plan;
