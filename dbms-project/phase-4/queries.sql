-- ============================================================================
-- LifeDesk – Your Personal Management System
-- Phase 4: Comprehensive SQL Queries (queries.sql)
-- Engine: MySQL 8.0+ (ONLY_FULL_GROUP_BY compliant)
-- Includes 32 organized queries across Sections A through F + EXPLAIN checks.
-- ============================================================================

USE lifedesk_db;

-- ============================================================================
-- SECTION A: BASIC SELECT QUERIES
-- ============================================================================

-- Query 1: Display all users
-- Explanation: Retrieves all 25 registered user profiles and monthly incomes.
-- Expected Result: 25 rows with user_id, user_name, age_group, city, occupation, monthly_income_inr.
SELECT user_id, user_name, age_group, city, occupation, monthly_income_inr
FROM users
ORDER BY user_id;

-- Query 2: Display first 20 expenses
-- Explanation: Lists sample expense transactions ordered chronologically.
-- Expected Result: 20 expense rows ordered by expense_date, record_id.
SELECT record_id, user_id, category_id, asset_id, expense_date, amount_inr, payment_mode, payment_status
FROM expenses
ORDER BY expense_date ASC, record_id ASC
LIMIT 20;

-- Query 3: Display all assets
-- Explanation: Lists all 95 normalized user-owned assets.
-- Expected Result: 95 asset rows ordered by asset_id.
SELECT asset_id, user_id, asset_type_id, asset_purchase_date, asset_purchase_price_inr, asset_condition, warranty_end_date
FROM assets
ORDER BY asset_id
LIMIT 25;

-- Query 4: Display all documents
-- Explanation: Lists tracked documents sorted by upcoming expiry date.
-- Expected Result: Document rows ordered by document_expiry_date ascending.
SELECT document_id, user_id, document_type, document_issue_date, document_expiry_date
FROM documents
ORDER BY document_expiry_date ASC
LIMIT 25;

-- Query 5: Display expenses above ₹10,000
-- Explanation: Filters high-value transactions exceeding ₹10,000.00.
-- Expected Result: Filtered subset of high-value expenses sorted descending.
SELECT record_id, user_id, expense_date, merchant, amount_inr, payment_status
FROM expenses
WHERE amount_inr > 10000.00
ORDER BY amount_inr DESC;

-- Query 6: Display expenses with non-Paid payment status ('Pending' or 'Overdue')
-- Explanation: Identifies unsettled payment obligations requiring immediate action.
-- Expected Result: 32 unsettled rows (24 Overdue + 8 Pending).
SELECT record_id, user_id, expense_date, due_date, amount_inr, payment_status
FROM expenses
WHERE payment_status IN ('Pending', 'Overdue')
ORDER BY due_date ASC;

-- ============================================================================
-- SECTION B: WHERE, ORDER BY, AND DISTINCT QUERIES
-- ============================================================================

-- Query 7: Find expenses belonging to the 'Rent' category
-- Explanation: Filters expenses matching the 'Rent' category using a join or lookup.
-- Expected Result: 40 Rent expense rows ordered by date.
SELECT e.record_id, e.user_id, e.expense_date, e.merchant, e.amount_inr, e.payment_status
FROM expenses e
INNER JOIN expense_categories c ON e.category_id = c.category_id
WHERE c.category_name = 'Rent'
ORDER BY e.expense_date DESC;

-- Query 8: Display expenses within Q1 2026 ('2026-01-01' to '2026-03-31')
-- Explanation: Performs a date-range scan benefiting from idx_expenses_date.
-- Expected Result: Expenses occurring in Jan-Mar 2026.
SELECT record_id, user_id, expense_date, amount_inr, payment_mode
FROM expenses
WHERE expense_date BETWEEN '2026-01-01' AND '2026-03-31'
ORDER BY expense_date ASC;

-- Query 9: List distinct payment modes (excluding NULL)
-- Explanation: Returns all unique payment channels recorded in expenses.
-- Expected Result: 5 distinct payment modes (Cash, Credit Card, Debit Card, Net Banking, UPI).
SELECT DISTINCT payment_mode
FROM expenses
WHERE payment_mode IS NOT NULL
ORDER BY payment_mode;

-- Query 10: Display the top 10 highest-value expenses
-- Explanation: Ranks transactions by monetary amount descending.
-- Expected Result: Top 10 rows with highest amount_inr.
SELECT record_id, user_id, expense_date, description, merchant, amount_inr
FROM expenses
ORDER BY amount_inr DESC
LIMIT 10;

-- Query 11: Display top 15 assets ordered by purchase price descending
-- Explanation: Lists the highest-value personal assets in the normalized assets table.
-- Expected Result: Top 15 assets ordered by asset_purchase_price_inr DESC.
SELECT a.asset_id, a.user_id, t.reference_asset, a.asset_purchase_date, a.asset_purchase_price_inr, a.asset_condition
FROM assets a
INNER JOIN asset_types t ON a.asset_type_id = t.asset_type_id
ORDER BY a.asset_purchase_price_inr DESC
LIMIT 15;

-- ============================================================================
-- SECTION C: AGGREGATE FUNCTIONS (COUNT, SUM, AVG, MAX, MIN)
-- ============================================================================

-- Query 12: Calculate overall expense summary statistics
-- Explanation: Computes total count, total spend, average, minimum, and maximum expense.
-- Expected Result: Single summary row across all 1,100 transactions.
SELECT
  COUNT(*) AS total_transactions,
  SUM(amount_inr) AS total_spent_inr,
  ROUND(AVG(amount_inr), 2) AS avg_transaction_inr,
  MIN(amount_inr) AS min_transaction_inr,
  MAX(amount_inr) AS max_transaction_inr
FROM expenses;

-- Query 13: Calculate true unique asset portfolio value (without flat-CSV duplication)
-- Explanation: Sums asset_purchase_price_inr across the 95 normalized asset rows.
-- Expected Result: Single row showing 95 assets and their true combined portfolio value.
SELECT
  COUNT(*) AS total_unique_assets,
  SUM(asset_purchase_price_inr) AS true_portfolio_value_inr,
  ROUND(AVG(asset_purchase_price_inr), 2) AS avg_asset_price_inr,
  MIN(asset_purchase_price_inr) AS min_asset_price_inr,
  MAX(asset_purchase_price_inr) AS max_asset_price_inr
FROM assets;

-- Query 14: Count expenses with vs without linked assets (NULL handling check)
-- Explanation: Verifies 322 asset-linked expenses vs 778 NULL ('General') expenses.
-- Expected Result: Single row breaking down linked vs general counts.
SELECT
  COUNT(*) AS total_expenses,
  COUNT(asset_id) AS asset_linked_expenses,
  SUM(CASE WHEN asset_id IS NULL THEN 1 ELSE 0 END) AS general_unlinked_expenses
FROM expenses;

-- Query 15: Count expenses by category
-- Explanation: Counts transactions per category using COUNT().
-- Expected Result: 15 rows sorted by transaction count descending.
SELECT c.category_name, COUNT(e.record_id) AS tx_count
FROM expense_categories c
LEFT JOIN expenses e ON c.category_id = e.category_id
GROUP BY c.category_id, c.category_name
ORDER BY tx_count DESC;

-- Query 16: Calculate total and average spending by each user
-- Explanation: Aggregates total and average spending per user across all 25 users.
-- Expected Result: 25 rows ordered by total spending descending.
SELECT u.user_id, u.user_name, u.city, COUNT(e.record_id) AS tx_count,
       SUM(e.amount_inr) AS total_spent_inr, ROUND(AVG(e.amount_inr), 2) AS avg_spent_inr
FROM users u
INNER JOIN expenses e ON u.user_id = e.user_id
GROUP BY u.user_id, u.user_name, u.city
ORDER BY total_spent_inr DESC;

-- ============================================================================
-- SECTION D: GROUP BY AND HAVING QUERIES
-- ============================================================================

-- Query 17: Category-wise total spending exceeding ₹150,000
-- Explanation: Uses GROUP BY and HAVING to isolate major spending categories.
-- Expected Result: High-spend categories with total > ₹150,000.
SELECT c.category_name, c.need_type, COUNT(e.record_id) AS tx_count, SUM(e.amount_inr) AS total_spent_inr
FROM expense_categories c
INNER JOIN expenses e ON c.category_id = e.category_id
GROUP BY c.category_id, c.category_name, c.need_type
HAVING SUM(e.amount_inr) > 150000.00
ORDER BY total_spent_inr DESC;

-- Query 18: Monthly expense totals (chronological cashflow trend)
-- Explanation: Groups expenses by YYYY-MM dynamically from expense_date.
-- Expected Result: 13 monthly buckets (2025-10 through 2026-10).
SELECT DATE_FORMAT(expense_date, '%Y-%m') AS expense_month,
       COUNT(*) AS tx_count,
       SUM(amount_inr) AS monthly_spend_inr
FROM expenses
GROUP BY DATE_FORMAT(expense_date, '%Y-%m')
ORDER BY expense_month ASC;

-- Query 19: Users whose total spending exceeds ₹110,000
-- Explanation: Filters aggregated user totals via HAVING threshold.
-- Expected Result: Subset of higher-spending users.
SELECT u.user_id, u.user_name, u.occupation, u.monthly_income_inr,
       SUM(e.amount_inr) AS total_spent_inr
FROM users u
INNER JOIN expenses e ON u.user_id = e.user_id
GROUP BY u.user_id, u.user_name, u.occupation, u.monthly_income_inr
HAVING SUM(e.amount_inr) > 110000.00
ORDER BY total_spent_inr DESC;

-- Query 20: Number and volume of expenses per payment mode (including NULL)
-- Explanation: Groups transactions by payment channel, labeling NULL as 'Unspecified'.
-- Expected Result: 6 groups (5 modes + Unspecified for 27 NULL rows).
SELECT COALESCE(payment_mode, 'Unspecified') AS payment_channel,
       COUNT(*) AS tx_count,
       SUM(amount_inr) AS channel_volume_inr
FROM expenses
GROUP BY COALESCE(payment_mode, 'Unspecified')
ORDER BY tx_count DESC;

-- ============================================================================
-- SECTION E: JOIN QUERIES (INNER JOIN, LEFT JOIN, RIGHT JOIN)
-- ============================================================================

-- Query 21: Display expense details along with user names and cities (INNER JOIN)
-- Explanation: Joins expenses with users on user_id.
-- Expected Result: Sample 20 enriched expense rows with user metadata.
SELECT e.record_id, u.user_name, u.city, e.expense_date, e.amount_inr, e.payment_status
FROM expenses e
INNER JOIN users u ON e.user_id = u.user_id
ORDER BY e.record_id
LIMIT 20;

-- Query 22: Display expenses with category names and need_type (INNER JOIN)
-- Explanation: Resolves normalized category_id FK back to category_name and need_type.
-- Expected Result: 20 expense rows with Essential/Non-Essential classification.
SELECT e.record_id, e.expense_date, c.category_name, c.need_type, c.is_recurring, e.amount_inr
FROM expenses e
INNER JOIN expense_categories c ON e.category_id = c.category_id
ORDER BY e.record_id
LIMIT 20;

-- Query 23: Display assets with their owners and asset types (Multi-table INNER JOIN)
-- Explanation: Combines assets, users, and asset_types in one normalized query.
-- Expected Result: Top 20 asset ownership records with owner name and asset category.
SELECT a.asset_id, u.user_name, atp.reference_asset, atp.asset_category,
       a.asset_purchase_date, a.asset_purchase_price_inr, a.asset_condition
FROM assets a
INNER JOIN users u ON a.user_id = u.user_id
INNER JOIN asset_types atp ON a.asset_type_id = atp.asset_type_id
ORDER BY a.asset_id
LIMIT 20;

-- Query 24: Display documents with user information (INNER JOIN)
-- Explanation: Joins documents with users on user_id.
-- Expected Result: 20 document records with owner name and expiry date.
SELECT d.document_id, u.user_name, u.city, d.document_type, d.document_issue_date, d.document_expiry_date
FROM documents d
INNER JOIN users u ON d.user_id = u.user_id
ORDER BY d.document_expiry_date ASC
LIMIT 20;

-- Query 25: Display expenses optionally linked to assets (LEFT JOIN)
-- Explanation: Uses LEFT JOIN so all expenses (both 322 asset-linked and 778 NULL) appear.
-- Expected Result: 20 rows showing linked asset name or 'General (NULL)'.
SELECT e.record_id, u.user_name, c.category_name,
       COALESCE(atp.reference_asset, 'General (NULL)') AS linked_asset,
       e.amount_inr
FROM expenses e
INNER JOIN users u ON e.user_id = u.user_id
INNER JOIN expense_categories c ON e.category_id = c.category_id
LEFT JOIN assets a ON e.asset_id = a.asset_id
LEFT JOIN asset_types atp ON a.asset_type_id = atp.asset_type_id
ORDER BY e.record_id
LIMIT 20;

-- Query 26: Identify assets with zero linked expenses (RIGHT JOIN demonstration)
-- Explanation: Right-joins expenses to assets to compare linked expense counts per asset.
-- Expected Result: Summary of all 95 assets and how many expenses each incurred.
SELECT a.asset_id, a.user_id, atp.reference_asset, COUNT(e.record_id) AS linked_expense_count,
       COALESCE(SUM(e.amount_inr), 0.00) AS linked_spend_inr
FROM expenses e
RIGHT JOIN assets a ON e.asset_id = a.asset_id
INNER JOIN asset_types atp ON a.asset_type_id = atp.asset_type_id
GROUP BY a.asset_id, a.user_id, atp.reference_asset
ORDER BY linked_expense_count ASC, a.asset_id ASC
LIMIT 20;

-- ============================================================================
-- SECTION F: ADVANCED QUERIES (SUBQUERIES, EXISTS, IN, CASE, CTE, WINDOW, VIEWS, EXPLAIN)
-- ============================================================================

-- Query 27: Correlated Subquery — Expenses exceeding their owner's average transaction amount
-- Explanation: Compares each expense amount against the user's own average via correlated subquery.
-- Expected Result: Top 20 above-average personal transactions.
SELECT e.record_id, e.user_id, e.expense_date, e.amount_inr
FROM expenses e
WHERE e.amount_inr > (
  SELECT AVG(e2.amount_inr)
  FROM expenses e2
  WHERE e2.user_id = e.user_id
)
ORDER BY e.amount_inr DESC
LIMIT 20;

-- Query 28: EXISTS — Users who have at least one 'Overdue' expense
-- Explanation: Uses EXISTS semi-join to find users with overdue obligations.
-- Expected Result: Distinct users with overdue bills.
SELECT u.user_id, u.user_name, u.city
FROM users u
WHERE EXISTS (
  SELECT 1
  FROM expenses e
  WHERE e.user_id = u.user_id
    AND e.payment_status = 'Overdue'
)
ORDER BY u.user_id;

-- Query 29: IN + CASE — Essential vs Non-Essential 50/30/20 spending split
-- Explanation: Summarizes spending across Essential and Non-Essential tiers with percentage share.
-- Expected Result: 2 rows (Essential vs Non-Essential) with total INR and % share.
SELECT
  c.need_type,
  COUNT(e.record_id) AS tx_count,
  SUM(e.amount_inr) AS total_spent_inr,
  ROUND(SUM(e.amount_inr) * 100.0 / (SELECT SUM(amount_inr) FROM expenses), 2) AS spend_share_pct,
  CASE
    WHEN c.need_type = 'Essential' THEN 'Core Needs (Target 50-80%)'
    ELSE 'Discretionary Wants (Target <=30%)'
  END AS budget_tier_note
FROM expenses e
INNER JOIN expense_categories c ON e.category_id = c.category_id
WHERE c.need_type IN ('Essential', 'Non-Essential')
GROUP BY c.need_type;

-- Query 30: CTE + Window Function (RANK / DENSE_RANK) — Rank users by total spending
-- Explanation: Uses a Common Table Expression (WITH) and DENSE_RANK() window function.
-- Expected Result: Top 10 ranked users with spend-to-annual-income context.
WITH user_totals AS (
  SELECT u.user_id, u.user_name, u.occupation, u.monthly_income_inr,
         SUM(e.amount_inr) AS total_spent_inr
  FROM users u
  INNER JOIN expenses e ON u.user_id = e.user_id
  GROUP BY u.user_id, u.user_name, u.occupation, u.monthly_income_inr
)
SELECT
  DENSE_RANK() OVER (ORDER BY total_spent_inr DESC) AS spend_rank,
  user_id,
  user_name,
  occupation,
  monthly_income_inr,
  total_spent_inr
FROM user_totals
ORDER BY spend_rank ASC
LIMIT 10;

-- Query 31: Window Function (SUM OVER PARTITION) — Top 2 expenses per category
-- Explanation: Uses ROW_NUMBER() partitioned by category_name to pick the top 2 transactions per category.
-- Expected Result: Up to 30 rows (2 highest transactions per category across 15 categories).
WITH ranked_cat_tx AS (
  SELECT
    c.category_name,
    e.record_id,
    e.user_id,
    e.expense_date,
    e.amount_inr,
    ROW_NUMBER() OVER (PARTITION BY c.category_id ORDER BY e.amount_inr DESC, e.record_id ASC) AS rn
  FROM expenses e
  INNER JOIN expense_categories c ON e.category_id = c.category_id
)
SELECT category_name, rn AS rank_in_category, record_id, user_id, expense_date, amount_inr
FROM ranked_cat_tx
WHERE rn <= 2
ORDER BY category_name ASC, rn ASC;

-- Query 32: Querying Database Views + EXPLAIN Performance Check
-- Explanation: Queries vw_pending_reminders and inspects index usage via EXPLAIN on expenses.
-- Expected Result: Pending/Overdue reminder rows + EXPLAIN plan showing idx_expenses_user_date.
SELECT reminder_id, record_id, user_name, category_name, amount_inr, due_date, payment_status, reminder_priority, reminder_status
FROM vw_pending_reminders
ORDER BY due_date ASC
LIMIT 15;

EXPLAIN
SELECT record_id, expense_date, amount_inr
FROM expenses
WHERE user_id = 'U001'
  AND expense_date BETWEEN '2026-01-01' AND '2026-06-30';
