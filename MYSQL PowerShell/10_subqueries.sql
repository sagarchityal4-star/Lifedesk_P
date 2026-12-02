-- ============================================================================
-- LifeDesk – Your Personal Management System
-- File: 10_subqueries.sql
-- Purpose: Demonstrates single-row subqueries, multiple-row subqueries, IN,
--          EXISTS, NOT EXISTS, and correlated subqueries on real LifeDesk data.
-- ============================================================================

USE lifedesk_presentation_db;

-- Query 1 (Single-row Subquery): Find expenses strictly above the overall dataset average (Rs. 2,309.35)
SELECT
  record_id,
  user_id,
  expense_date,
  description,
  amount_inr,
  ROUND((SELECT AVG(amount_inr) FROM expenses), 2) AS overall_avg_inr
FROM expenses
WHERE amount_inr > (SELECT AVG(amount_inr) FROM expenses)
ORDER BY amount_inr DESC
LIMIT 20;

-- Query 2 (Multiple-row Subquery with IN): Users who have expenses exceeding Rs. 14,000
SELECT
  user_id,
  user_name,
  city,
  occupation,
  monthly_income_inr
FROM users
WHERE user_id IN (
  SELECT DISTINCT user_id
  FROM expenses
  WHERE amount_inr > 14000.00
)
ORDER BY user_id;

-- Query 3 (Correlated Subquery): Expenses exceeding each owner's personal average expense
SELECT
  e.record_id,
  e.user_id,
  e.expense_date,
  e.description,
  e.amount_inr
FROM expenses e
WHERE e.amount_inr > (
  SELECT AVG(e2.amount_inr)
  FROM expenses e2
  WHERE e2.user_id = e.user_id
)
ORDER BY e.user_id, e.amount_inr DESC
LIMIT 25;

-- Query 4 (Correlated Subquery): Highest single expense transaction for each of the 25 users
SELECT
  e.user_id,
  u.user_name,
  e.record_id,
  e.expense_date,
  e.description,
  e.amount_inr AS highest_user_expense_inr
FROM expenses e
INNER JOIN users u ON e.user_id = u.user_id
WHERE e.amount_inr = (
  SELECT MAX(e2.amount_inr)
  FROM expenses e2
  WHERE e2.user_id = e.user_id
)
ORDER BY e.amount_inr DESC;

-- Query 5 (EXISTS): Find all users who have at least one recorded expense
-- Expected Output: All 25 users.
SELECT
  u.user_id,
  u.user_name,
  u.city
FROM users u
WHERE EXISTS (
  SELECT 1
  FROM expenses e
  WHERE e.user_id = u.user_id
)
ORDER BY u.user_id;

-- Query 6 (EXISTS): Find users who currently have at least one 'Overdue' expense
SELECT
  u.user_id,
  u.user_name,
  u.city,
  u.occupation
FROM users u
WHERE EXISTS (
  SELECT 1
  FROM expenses e
  WHERE e.user_id = u.user_id
    AND e.payment_status = 'Overdue'
)
ORDER BY u.user_id;

-- Query 7 (NOT EXISTS): Check for categories with zero associated expenses
-- Expected Output: Empty set (0 rows) — confirms all 15 lookup categories are active.
SELECT
  c.category_id,
  c.category_name
FROM expense_categories c
WHERE NOT EXISTS (
  SELECT 1
  FROM expenses e
  WHERE e.category_id = c.category_id
);

-- Query 8 (NOT EXISTS): Check for assets with zero linked expenses
-- Expected Output: Empty set (0 rows) — confirms all 95 owned assets have >= 1 expense.
SELECT
  a.asset_id,
  a.user_id,
  t.reference_asset,
  a.asset_purchase_date
FROM assets a
INNER JOIN asset_types t ON a.asset_type_id = t.asset_type_id
WHERE NOT EXISTS (
  SELECT 1
  FROM expenses e
  WHERE e.asset_id = a.asset_id
);
