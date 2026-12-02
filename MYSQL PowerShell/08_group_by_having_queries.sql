-- ============================================================================
-- LifeDesk – Your Personal Management System
-- File: 08_group_by_having_queries.sql
-- Purpose: Demonstrates GROUP BY and HAVING clauses with aggregation across
--          categories, payment modes, users, months, and payment statuses.
-- ============================================================================

USE lifedesk_presentation_db;

-- Query 1: Category-wise total expenses and transaction count
SELECT
  c.category_name,
  c.need_type,
  COUNT(e.record_id) AS tx_count,
  ROUND(SUM(e.amount_inr), 2) AS total_spent_inr
FROM expense_categories c
INNER JOIN expenses e ON c.category_id = e.category_id
GROUP BY c.category_id, c.category_name, c.need_type
ORDER BY total_spent_inr DESC;

-- Query 2: Category-wise average, minimum, and maximum expense amount
SELECT
  c.category_name,
  COUNT(e.record_id) AS tx_count,
  ROUND(AVG(e.amount_inr), 2) AS avg_expense_inr,
  MIN(e.amount_inr) AS min_expense_inr,
  MAX(e.amount_inr) AS max_expense_inr
FROM expense_categories c
INNER JOIN expenses e ON c.category_id = e.category_id
GROUP BY c.category_id, c.category_name
ORDER BY avg_expense_inr DESC;

-- Query 3: Number of expenses and total volume per payment mode (including NULL group)
SELECT
  COALESCE(payment_mode, 'Unspecified (NULL)') AS payment_mode_label,
  COUNT(*) AS tx_count,
  ROUND(SUM(amount_inr), 2) AS total_volume_inr,
  ROUND(AVG(amount_inr), 2) AS avg_ticket_inr
FROM expenses
GROUP BY payment_mode
ORDER BY tx_count DESC;

-- Query 4: User-wise total spending, transaction count, and average spend
SELECT
  u.user_id,
  u.user_name,
  u.city,
  COUNT(e.record_id) AS tx_count,
  ROUND(SUM(e.amount_inr), 2) AS total_spent_inr,
  ROUND(AVG(e.amount_inr), 2) AS avg_spent_inr
FROM users u
INNER JOIN expenses e ON u.user_id = e.user_id
GROUP BY u.user_id, u.user_name, u.city
ORDER BY total_spent_inr DESC;

-- Query 5: Chronological monthly spending across the 13 dataset months (2025-10 to 2026-10)
SELECT
  DATE_FORMAT(expense_date, '%Y-%m') AS expense_month,
  COUNT(*) AS tx_count,
  ROUND(SUM(amount_inr), 2) AS monthly_total_inr
FROM expenses
GROUP BY DATE_FORMAT(expense_date, '%Y-%m')
ORDER BY expense_month ASC;

-- Query 6: Payment-status-wise expense count and financial exposure
-- Expected: Paid=1068, Overdue=24, Pending=8
SELECT
  payment_status,
  COUNT(*) AS tx_count,
  ROUND(SUM(amount_inr), 2) AS total_amount_inr
FROM expenses
GROUP BY payment_status
ORDER BY tx_count DESC;

-- Query 7: HAVING — High-spend categories where total spending exceeds Rs. 1,50,000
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

-- Query 8: HAVING — High-spending users whose total spending exceeds Rs. 1,10,000
SELECT
  u.user_id,
  u.user_name,
  u.occupation,
  u.monthly_income_inr,
  COUNT(e.record_id) AS tx_count,
  ROUND(SUM(e.amount_inr), 2) AS total_spent_inr
FROM users u
INNER JOIN expenses e ON u.user_id = e.user_id
GROUP BY u.user_id, u.user_name, u.occupation, u.monthly_income_inr
HAVING SUM(e.amount_inr) > 110000.00
ORDER BY total_spent_inr DESC;
