-- ============================================================================
-- LifeDesk – Your Personal Management System
-- File: 07_aggregate_queries.sql
-- Purpose: Demonstrates COUNT(), SUM(), AVG(), MIN(), and MAX() aggregate
--          functions on normalized LifeDesk relations without flat-CSV inflation.
-- ============================================================================

USE lifedesk_presentation_db;

-- Query 1: Overall expense summary — total count, total spend, avg, min, max
-- Expected: 1100 transactions, total = 2540288.79, avg = 2309.35, min = 106.41, max = 21950.00
SELECT
  COUNT(*) AS total_expense_records,
  ROUND(SUM(amount_inr), 2) AS total_spending_inr,
  ROUND(AVG(amount_inr), 2) AS average_expense_inr,
  MIN(amount_inr) AS minimum_expense_inr,
  MAX(amount_inr) AS maximum_expense_inr
FROM expenses;

-- Query 2: Asset portfolio summary — querying normalized `assets` directly
-- Note: In the flat CSV, 95 assets repeated 1,100 times inflating naive SUM().
-- Expected: 95 unique assets, true portfolio = 18783700.00
SELECT
  COUNT(*) AS total_unique_assets,
  ROUND(SUM(asset_purchase_price_inr), 2) AS total_asset_portfolio_inr,
  ROUND(AVG(asset_purchase_price_inr), 2) AS avg_asset_price_inr,
  MIN(asset_purchase_price_inr) AS cheapest_asset_inr,
  MAX(asset_purchase_price_inr) AS most_expensive_asset_inr
FROM assets;

-- Query 3: User monthly income capacity across all 25 registered users
SELECT
  COUNT(*) AS total_users,
  ROUND(SUM(monthly_income_inr), 2) AS combined_monthly_income_inr,
  ROUND(AVG(monthly_income_inr), 2) AS avg_monthly_income_inr,
  MIN(monthly_income_inr) AS lowest_monthly_income_inr,
  MAX(monthly_income_inr) AS highest_monthly_income_inr
FROM users;

-- Query 4: Demonstrating COUNT(*) vs COUNT(column_name) NULL behavior
-- COUNT(*) counts every row (1100); COUNT(col) ignores NULL values!
SELECT
  COUNT(*) AS all_rows,
  COUNT(asset_id) AS asset_linked_rows,
  COUNT(description) AS non_null_descriptions,
  COUNT(merchant) AS non_null_merchants,
  COUNT(payment_mode) AS non_null_payment_modes
FROM expenses;

-- Query 5: Count active vs expiring vs overdue documents & reminder queue summary
SELECT
  COUNT(*) AS total_documents,
  MIN(document_issue_date) AS earliest_issue_date,
  MAX(document_expiry_date) AS latest_expiry_date
FROM documents;
