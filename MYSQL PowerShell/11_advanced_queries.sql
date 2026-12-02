-- ============================================================================
-- LifeDesk – Your Personal Management System
-- File: 11_advanced_queries.sql
-- Purpose: Demonstrates MySQL 8.0+ advanced features: CASE, CTEs, Window
--          Functions (ROW_NUMBER, RANK, DENSE_RANK, running SUM OVER),
--          dynamic CURDATE() date calculations, and string functions.
-- ============================================================================

USE lifedesk_presentation_db;

-- Query 1 (CTE + RANK / DENSE_RANK): Rank all 25 users based on total spending
WITH user_totals AS (
  SELECT
    u.user_id,
    u.user_name,
    u.city,
    COUNT(e.record_id) AS tx_count,
    ROUND(SUM(e.amount_inr), 2) AS total_spent_inr
  FROM users u
  INNER JOIN expenses e ON u.user_id = e.user_id
  GROUP BY u.user_id, u.user_name, u.city
)
SELECT
  RANK() OVER (ORDER BY total_spent_inr DESC) AS spend_rank,
  DENSE_RANK() OVER (ORDER BY total_spent_inr DESC) AS spend_dense_rank,
  user_id,
  user_name,
  city,
  tx_count,
  total_spent_inr
FROM user_totals
ORDER BY spend_rank ASC;

-- Query 2 (Window Function — ROW_NUMBER() PARTITION BY): Top 3 highest expenses per user
WITH ranked_user_expenses AS (
  SELECT
    e.user_id,
    u.user_name,
    e.record_id,
    e.expense_date,
    e.description,
    e.amount_inr,
    ROW_NUMBER() OVER (
      PARTITION BY e.user_id
      ORDER BY e.amount_inr DESC, e.record_id ASC
    ) AS rn
  FROM expenses e
  INNER JOIN users u ON e.user_id = u.user_id
)
SELECT
  user_id,
  user_name,
  rn AS rank_within_user,
  record_id,
  expense_date,
  description,
  amount_inr
FROM ranked_user_expenses
WHERE rn <= 3
ORDER BY user_id, rn
LIMIT 30;

-- Query 3 (CTE + Window Share %): Identify the highest expense categories and portfolio share
WITH cat_totals AS (
  SELECT
    c.category_name,
    c.need_type,
    COUNT(e.record_id) AS tx_count,
    SUM(e.amount_inr) AS cat_spend_inr
  FROM expense_categories c
  INNER JOIN expenses e ON c.category_id = e.category_id
  GROUP BY c.category_id, c.category_name, c.need_type
)
SELECT
  category_name,
  need_type,
  tx_count,
  ROUND(cat_spend_inr, 2) AS cat_spend_inr,
  ROUND((cat_spend_inr * 100.0) / SUM(cat_spend_inr) OVER (), 2) AS pct_of_total_spend
FROM cat_totals
ORDER BY cat_spend_inr DESC;

-- Query 4 (Running Total OVER ORDER BY): Monthly spending & cumulative cashflow curve
WITH monthly_spend AS (
  SELECT
    DATE_FORMAT(expense_date, '%Y-%m') AS expense_month,
    COUNT(*) AS tx_count,
    SUM(amount_inr) AS monthly_total_inr
  FROM expenses
  GROUP BY DATE_FORMAT(expense_date, '%Y-%m')
)
SELECT
  expense_month,
  tx_count,
  ROUND(monthly_total_inr, 2) AS monthly_total_inr,
  ROUND(SUM(monthly_total_inr) OVER (ORDER BY expense_month), 2) AS cumulative_spend_inr
FROM monthly_spend
ORDER BY expense_month ASC;

-- Query 5 (CASE Classification): Segment all 1,100 expenses into ticket-size tiers
SELECT
  CASE
    WHEN amount_inr < 500 THEN 'Micro (< Rs. 500)'
    WHEN amount_inr BETWEEN 500 AND 1999.99 THEN 'Small (Rs. 500 - 1,999)'
    WHEN amount_inr BETWEEN 2000 AND 4999.99 THEN 'Medium (Rs. 2,000 - 4,999)'
    WHEN amount_inr BETWEEN 5000 AND 9999.99 THEN 'Large (Rs. 5,000 - 9,999)'
    ELSE 'Major (>= Rs. 10,000)'
  END AS spend_tier,
  COUNT(*) AS tx_count,
  ROUND(SUM(amount_inr), 2) AS tier_total_inr,
  ROUND((SUM(amount_inr) * 100.0) / (SELECT SUM(amount_inr) FROM expenses), 2) AS spend_share_pct
FROM expenses
GROUP BY spend_tier
ORDER BY tier_total_inr DESC;

-- Query 6 (CASE — 50/30/20 Need Split): Essential vs Non-Essential spending ratio
SELECT
  c.need_type,
  COUNT(e.record_id) AS tx_count,
  ROUND(SUM(e.amount_inr), 2) AS total_spent_inr,
  ROUND((SUM(e.amount_inr) * 100.0) / (SELECT SUM(amount_inr) FROM expenses), 2) AS share_pct
FROM expenses e
INNER JOIN expense_categories c ON e.category_id = c.category_id
GROUP BY c.need_type;

-- Query 7 (Date Functions using CURDATE()): Documents already expired or expiring within 90 days
SELECT
  d.document_id,
  u.user_name,
  d.document_type,
  d.document_expiry_date,
  DATEDIFF(d.document_expiry_date, CURDATE()) AS days_remaining,
  CASE
    WHEN d.document_expiry_date < CURDATE() THEN 'Expired'
    WHEN DATEDIFF(d.document_expiry_date, CURDATE()) <= 90 THEN 'Expiring Soon (<= 90d)'
    ELSE 'Active'
  END AS live_document_status
FROM documents d
INNER JOIN users u ON d.user_id = u.user_id
WHERE d.document_expiry_date <= DATE_ADD(CURDATE(), INTERVAL 90 DAY)
ORDER BY d.document_expiry_date ASC;

-- Query 8 (Date Functions using CURDATE()): Live asset warranty status from base dates
SELECT
  a.asset_id,
  u.user_name,
  t.reference_asset,
  a.asset_purchase_date,
  a.warranty_end_date,
  DATEDIFF(a.warranty_end_date, CURDATE()) AS days_to_warranty_expiry,
  CASE
    WHEN a.warranty_end_date < CURDATE() THEN 'Expired'
    WHEN DATEDIFF(a.warranty_end_date, CURDATE()) <= 30 THEN 'Expiring Soon (<= 30d)'
    ELSE 'Active'
  END AS live_warranty_status
FROM assets a
INNER JOIN users u ON a.user_id = u.user_id
INNER JOIN asset_types t ON a.asset_type_id = t.asset_type_id
ORDER BY days_to_warranty_expiry DESC
LIMIT 25;

-- Query 9 (String & Date Functions): Format clean summary labels & weekday patterns
SELECT
  DAYNAME(expense_date) AS weekday_name,
  CONCAT(UPPER(LEFT(c.need_type, 3)), ' | ', c.category_name) AS formatted_category,
  COUNT(*) AS tx_count,
  ROUND(SUM(e.amount_inr), 2) AS total_spent_inr
FROM expenses e
INNER JOIN expense_categories c ON e.category_id = c.category_id
GROUP BY weekday_name, formatted_category
ORDER BY total_spent_inr DESC
LIMIT 15;
