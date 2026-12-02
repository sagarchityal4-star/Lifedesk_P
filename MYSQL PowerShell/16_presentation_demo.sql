-- ============================================================================
-- LifeDesk – Your Personal Management System
-- File: 16_presentation_demo.sql
-- Purpose: Curated 18-query live demonstration script designed specifically
--          for Windows PowerShell presentation in front of your professor.
-- Non-Destructive: Pure read/reporting script (0 destructive statements).
-- Prerequisites: Run 01, 02, 03, and 12 (views) before executing this demo.
-- ============================================================================

USE lifedesk_presentation_db;

-- ----------------------------------------------------------------------------
-- [DEMO 1] Database Overview — Show Normalized BCNF Tables
-- WHAT TO SAY: "LifeDesk was normalized from a 40-column flat CSV through 1NF,
-- 2NF, 3NF, and BCNF into 7 InnoDB tables in `lifedesk_presentation_db`."
-- ----------------------------------------------------------------------------
SELECT table_name, engine
FROM information_schema.tables
WHERE table_schema = 'lifedesk_presentation_db'
  AND table_type = 'BASE TABLE'
ORDER BY table_name;

-- ----------------------------------------------------------------------------
-- [DEMO 2] Exact Record Counts Across All 7 Tables
-- WHAT TO SAY: "Every single record from our 1,100-row dataset migrated cleanly:
-- 25 users, 15 categories, 6 asset types, 95 assets, 125 documents, 1,100
-- expenses, and 1,100 reminders."
-- ----------------------------------------------------------------------------
SELECT 'users' AS entity, COUNT(*) AS row_count FROM users
UNION ALL SELECT 'expense_categories', COUNT(*) FROM expense_categories
UNION ALL SELECT 'asset_types', COUNT(*) FROM asset_types
UNION ALL SELECT 'assets', COUNT(*) FROM assets
UNION ALL SELECT 'documents', COUNT(*) FROM documents
UNION ALL SELECT 'expenses', COUNT(*) FROM expenses
UNION ALL SELECT 'reminders', COUNT(*) FROM reminders;

-- ----------------------------------------------------------------------------
-- [DEMO 3] Overall Financial Summary (Aggregate Functions)
-- WHAT TO SAY: "Across 1,100 expenses, total spending is Rs. 25,40,288.79
-- with an average ticket of Rs. 2,309.35. Notice `assets` shows our true
-- unique portfolio of 95 assets worth Rs. 1.878 Crore without CSV duplication."
-- ----------------------------------------------------------------------------
SELECT
  (SELECT COUNT(*) FROM expenses) AS total_transactions,
  (SELECT ROUND(SUM(amount_inr), 2) FROM expenses) AS total_expense_spend_inr,
  (SELECT ROUND(AVG(amount_inr), 2) FROM expenses) AS avg_expense_inr,
  (SELECT COUNT(*) FROM assets) AS unique_assets,
  (SELECT ROUND(SUM(asset_purchase_price_inr), 2) FROM assets) AS true_asset_portfolio_inr;

-- ----------------------------------------------------------------------------
-- [DEMO 4] User & Expense Relationship (INNER JOIN)
-- WHAT TO SAY: "Because user attributes live once in `users` (BCNF), we join
-- `expenses` with `users` and `expense_categories` cleanly using foreign keys."
-- ----------------------------------------------------------------------------
SELECT
  e.record_id,
  e.expense_date,
  u.user_name,
  u.city,
  c.category_name,
  e.merchant,
  e.amount_inr
FROM expenses e
INNER JOIN users u ON e.user_id = u.user_id
INNER JOIN expense_categories c ON e.category_id = c.category_id
ORDER BY e.expense_date ASC, e.record_id ASC
LIMIT 10;

-- ----------------------------------------------------------------------------
-- [DEMO 5] Category-Wise Spending Breakdown (GROUP BY)
-- WHAT TO SAY: "Groceries, Rent, and Shopping lead total spending across all
-- 15 normalized categories."
-- ----------------------------------------------------------------------------
SELECT
  c.category_name,
  c.need_type,
  COUNT(e.record_id) AS tx_count,
  ROUND(SUM(e.amount_inr), 2) AS total_spent_inr
FROM expense_categories c
INNER JOIN expenses e ON c.category_id = e.category_id
GROUP BY c.category_id, c.category_name, c.need_type
ORDER BY total_spent_inr DESC;

-- ----------------------------------------------------------------------------
-- [DEMO 6] High-Spending Categories Filter (GROUP BY + HAVING)
-- WHAT TO SAY: "Using `HAVING`, we filter aggregated category groups whose
-- total outlay exceeds Rs. 1,50,000 — yielding the top 7 categories."
-- ----------------------------------------------------------------------------
SELECT
  c.category_name,
  c.need_type,
  COUNT(e.record_id) AS tx_count,
  ROUND(SUM(e.amount_inr), 2) AS total_spent_inr
FROM expense_categories c
INNER JOIN expenses e ON c.category_id = e.category_id
GROUP BY c.category_id, c.category_name, c.need_type
HAVING SUM(e.amount_inr) > 150000.00
ORDER BY total_spent_inr DESC;

-- ----------------------------------------------------------------------------
-- [DEMO 7] Top 10 User-Wise Spending Summary (JOIN + GROUP BY)
-- WHAT TO SAY: "Kavita Rao (U011) and Rahul Sharma (U001) lead user spending
-- at just over Rs. 1.40 Lakh each across the 13-month observation window."
-- ----------------------------------------------------------------------------
SELECT
  u.user_id,
  u.user_name,
  u.city,
  COUNT(e.record_id) AS tx_count,
  ROUND(SUM(e.amount_inr), 2) AS total_spent_inr
FROM users u
INNER JOIN expenses e ON u.user_id = e.user_id
GROUP BY u.user_id, u.user_name, u.city
ORDER BY total_spent_inr DESC
LIMIT 10;

-- ----------------------------------------------------------------------------
-- [DEMO 8] Top 10 Highest Single Expense Transactions (ORDER BY + LIMIT)
-- WHAT TO SAY: "Our single largest expense is E0348 (Hostel/PG fees at
-- Rs. 21,950.00), followed by Rent and Insurance premiums."
-- ----------------------------------------------------------------------------
SELECT
  e.record_id,
  u.user_name,
  c.category_name,
  e.expense_date,
  e.description,
  e.merchant,
  e.amount_inr
FROM expenses e
INNER JOIN users u ON e.user_id = u.user_id
INNER JOIN expense_categories c ON e.category_id = c.category_id
ORDER BY e.amount_inr DESC
LIMIT 10;

-- ----------------------------------------------------------------------------
-- [DEMO 9] Monthly Cashflow Trend (Chronological Date Aggregation)
-- WHAT TO SAY: "All 13 months from October 2025 to October 2026 are derived
-- dynamically from `expense_date` without storing a redundant month column."
-- ----------------------------------------------------------------------------
SELECT
  DATE_FORMAT(expense_date, '%Y-%m') AS expense_month,
  COUNT(*) AS tx_count,
  ROUND(SUM(amount_inr), 2) AS monthly_spend_inr
FROM expenses
GROUP BY DATE_FORMAT(expense_date, '%Y-%m')
ORDER BY expense_month ASC;

-- ----------------------------------------------------------------------------
-- [DEMO 10] Multi-Table LEFT JOIN + NULL Handling (`General` -> NULL)
-- WHAT TO SAY: "778 general expenses have `asset_id = NULL` instead of a fake
-- 'General' asset row. `LEFT JOIN` keeps all 1,100 expenses while enriching
-- the 322 asset-linked expenses with Car/Bike/Laptop/AC/Smartphone details."
-- ----------------------------------------------------------------------------
SELECT
  CASE WHEN e.asset_id IS NULL THEN 'General (asset_id IS NULL)' ELSE 'Asset-Linked' END AS expense_link_type,
  COUNT(*) AS tx_count,
  ROUND(SUM(e.amount_inr), 2) AS total_amount_inr
FROM expenses e
LEFT JOIN assets a ON e.asset_id = a.asset_id
GROUP BY expense_link_type;

-- ----------------------------------------------------------------------------
-- [DEMO 11] Payment Mode Distribution Including Unspecified NULLs
-- WHAT TO SAY: "UPI dominates with 492 transactions (Rs. 10.58 Lakh), while
-- 27 rows with omitted payment mode are cleanly preserved as SQL NULL."
-- ----------------------------------------------------------------------------
SELECT
  COALESCE(payment_mode, 'Unspecified (NULL)') AS payment_mode,
  COUNT(*) AS tx_count,
  ROUND(SUM(amount_inr), 2) AS volume_inr
FROM expenses
GROUP BY payment_mode
ORDER BY tx_count DESC;

-- ----------------------------------------------------------------------------
-- [DEMO 12] Subquery — Correlated Above-Owner-Average Spending
-- WHAT TO SAY: "This correlated subquery compares every expense dynamically
-- against that specific owner's personal transaction average."
-- ----------------------------------------------------------------------------
SELECT
  e.record_id,
  u.user_name,
  e.expense_date,
  e.description,
  e.amount_inr,
  ROUND((SELECT AVG(e2.amount_inr) FROM expenses e2 WHERE e2.user_id = e.user_id), 2) AS owner_avg_inr
FROM expenses e
INNER JOIN users u ON e.user_id = u.user_id
WHERE e.amount_inr > (
  SELECT AVG(e2.amount_inr)
  FROM expenses e2
  WHERE e2.user_id = e.user_id
)
ORDER BY e.amount_inr DESC
LIMIT 10;

-- ----------------------------------------------------------------------------
-- [DEMO 13] EXISTS Subquery — Users With Actionable Overdue Payments
-- WHAT TO SAY: "Instead of joining and deduplicating, `EXISTS` efficiently
-- finds users who currently have at least one `Overdue` bill."
-- ----------------------------------------------------------------------------
SELECT user_id, user_name, city, occupation
FROM users u
WHERE EXISTS (
  SELECT 1
  FROM expenses e
  WHERE e.user_id = u.user_id
    AND e.payment_status = 'Overdue'
)
ORDER BY user_id;

-- ----------------------------------------------------------------------------
-- [DEMO 14] View Query — Reconstructing Derived Columns Dynamically
-- WHAT TO SAY: "In Phase 3 we removed 9 derived CSV snapshot columns from
-- base tables. Here `vw_user_expenses` computes fiscal quarter, `income_spent_pct`,
-- and `days_to_due` on the fly with zero update anomalies."
-- ----------------------------------------------------------------------------
SELECT
  record_id,
  user_name,
  fiscal_quarter,
  category_name,
  amount_inr,
  income_spent_pct,
  days_to_due
FROM vw_user_expenses
ORDER BY amount_inr DESC
LIMIT 10;

-- ----------------------------------------------------------------------------
-- [DEMO 15] Date-Based Analysis — Expiring Documents Using CURDATE()
-- WHAT TO SAY: "Our `vw_expiring_documents` view evaluates live validity against
-- today's date (`CURDATE()`), avoiding stale CSV status columns."
-- ----------------------------------------------------------------------------
SELECT
  live_document_status,
  COUNT(*) AS document_count
FROM vw_expiring_documents
GROUP BY live_document_status;

-- ----------------------------------------------------------------------------
-- [DEMO 16] Database Constraints Metadata Audit (`INFORMATION_SCHEMA`)
-- WHAT TO SAY: "All 7 Primary Keys, 7 Foreign Keys, 2 Unique Keys, and 15
-- CHECK constraints live inside MySQL metadata — not just application JS."
-- ----------------------------------------------------------------------------
SELECT
  constraint_type,
  COUNT(*) AS enforced_constraints
FROM information_schema.table_constraints
WHERE table_schema = 'lifedesk_presentation_db'
GROUP BY constraint_type
ORDER BY enforced_constraints DESC;

-- ----------------------------------------------------------------------------
-- [DEMO 17] 50/30/20 Essential vs Non-Essential Budget Ratio (CASE)
-- WHAT TO SAY: "Joined through normalized `expense_categories`, Essential
-- needs represent 77.45% (Rs. 19.67 Lakh) vs 22.55% Non-Essential."
-- ----------------------------------------------------------------------------
SELECT
  c.need_type,
  COUNT(e.record_id) AS tx_count,
  ROUND(SUM(e.amount_inr), 2) AS total_spent_inr,
  ROUND((SUM(e.amount_inr) * 100.0) / (SELECT SUM(amount_inr) FROM expenses), 2) AS pct_share
FROM expenses e
INNER JOIN expense_categories c ON e.category_id = c.category_id
GROUP BY c.need_type;

-- ----------------------------------------------------------------------------
-- [DEMO 18] Advanced MySQL 8.0 Query — CTE + Window Ranking (`RANK()`)
-- WHAT TO SAY: "Finally, a Common Table Expression paired with MySQL 8.0's
-- `RANK()` and `DENSE_RANK()` window functions ranks our top spending users."
-- ----------------------------------------------------------------------------
WITH user_spend AS (
  SELECT
    u.user_id,
    u.user_name,
    u.occupation,
    ROUND(SUM(e.amount_inr), 2) AS total_spent_inr
  FROM users u
  INNER JOIN expenses e ON u.user_id = e.user_id
  GROUP BY u.user_id, u.user_name, u.occupation
)
SELECT
  RANK() OVER (ORDER BY total_spent_inr DESC) AS spend_rank,
  DENSE_RANK() OVER (ORDER BY total_spent_inr DESC) AS dense_rank_pos,
  user_id,
  user_name,
  occupation,
  total_spent_inr
FROM user_spend
ORDER BY spend_rank ASC
LIMIT 10;
