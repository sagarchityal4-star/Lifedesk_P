-- ============================================================================
-- LifeDesk – Your Personal Management System
-- File: 09_join_queries.sql
-- Purpose: Demonstrates INNER JOIN, LEFT JOIN, RIGHT JOIN, multi-table JOIN,
--          and meaningful SELF JOIN with careful NULL asset handling.
-- ============================================================================

USE lifedesk_presentation_db;

-- Query 1 (INNER JOIN): Display user names and cities alongside their expenses
-- Tables: expenses e, users u | Condition: e.user_id = u.user_id
-- Purpose: Recombines normalized transaction records with owner identity.
-- Expected Output: First 25 expense rows enriched with user_name and city.
SELECT
  e.record_id,
  e.expense_date,
  u.user_name,
  u.city,
  e.description,
  e.amount_inr
FROM expenses e
INNER JOIN users u ON e.user_id = u.user_id
ORDER BY e.expense_date DESC, e.record_id DESC
LIMIT 25;

-- Query 2 (INNER JOIN): Display expenses with category name, need_type, and recurring flag
-- Tables: expenses e, expense_categories c | Condition: e.category_id = c.category_id
-- Purpose: Demonstrates 3NF lookup join eliminating stored transitive dependencies.
SELECT
  e.record_id,
  e.expense_date,
  c.category_name,
  c.need_type,
  c.is_recurring,
  e.merchant,
  e.amount_inr
FROM expenses e
INNER JOIN expense_categories c ON e.category_id = c.category_id
ORDER BY e.amount_inr DESC
LIMIT 25;

-- Query 3 (Multi-table INNER JOIN): Display all 95 assets with owner name and asset type
-- Tables: assets a, users u, asset_types t
-- Conditions: a.user_id = u.user_id AND a.asset_type_id = t.asset_type_id
-- Expected Output: 25 highest-value owned assets with owner & generic classification.
SELECT
  a.asset_id,
  u.user_name,
  t.reference_asset,
  t.asset_category,
  a.asset_purchase_date,
  a.asset_purchase_price_inr,
  a.asset_condition
FROM assets a
INNER JOIN users u ON a.user_id = u.user_id
INNER JOIN asset_types t ON a.asset_type_id = t.asset_type_id
ORDER BY a.asset_purchase_price_inr DESC
LIMIT 25;

-- Query 4 (INNER JOIN): Display documents with owner details
-- Tables: documents d, users u | Condition: d.user_id = u.user_id
SELECT
  d.document_id,
  u.user_name,
  u.city,
  d.document_type,
  d.document_issue_date,
  d.document_expiry_date
FROM documents d
INNER JOIN users u ON d.user_id = u.user_id
ORDER BY d.document_expiry_date ASC
LIMIT 25;

-- Query 5 (Multi-table INNER JOIN): Display expenses strictly linked to specific assets
-- Tables: expenses e, users u, assets a, asset_types t
-- Purpose: Filters out NULL asset links automatically to analyze asset maintenance/spend.
SELECT
  e.record_id,
  u.user_name,
  t.reference_asset,
  e.expense_date,
  e.description,
  e.amount_inr
FROM expenses e
INNER JOIN users u ON e.user_id = u.user_id
INNER JOIN assets a ON e.asset_id = a.asset_id
INNER JOIN asset_types t ON a.asset_type_id = t.asset_type_id
ORDER BY e.amount_inr DESC
LIMIT 25;

-- Query 6 (LEFT JOIN — Nullable FK Handling): All expenses showing linked asset OR 'General'
-- Tables: expenses e LEFT JOIN assets a LEFT JOIN asset_types t
-- Purpose: Preserves all 1,100 expenses even when e.asset_id IS NULL (778 rows).
SELECT
  e.record_id,
  e.expense_date,
  e.description,
  e.amount_inr,
  COALESCE(t.reference_asset, 'General (No Linked Asset)') AS asset_context
FROM expenses e
LEFT JOIN assets a ON e.asset_id = a.asset_id
LEFT JOIN asset_types t ON a.asset_type_id = t.asset_type_id
ORDER BY e.record_id ASC
LIMIT 25;

-- Query 7 (LEFT JOIN): Display ALL users (including any with zero expenses) and totals
-- Tables: users u LEFT JOIN expenses e | Condition: u.user_id = e.user_id
-- Expected Output: 25 users; COALESCE ensures any hypothetical 0-expense user prints 0.00.
SELECT
  u.user_id,
  u.user_name,
  u.city,
  COUNT(e.record_id) AS expense_count,
  COALESCE(ROUND(SUM(e.amount_inr), 2), 0.00) AS total_spent_inr
FROM users u
LEFT JOIN expenses e ON u.user_id = e.user_id
GROUP BY u.user_id, u.user_name, u.city
ORDER BY total_spent_inr DESC;

-- Query 8 (RIGHT JOIN): Display all categories and associated expense summaries
-- Tables: expenses e RIGHT JOIN expense_categories c
-- Purpose: Guarantees all 15 lookup categories appear even if one had 0 transactions.
SELECT
  c.category_id,
  c.category_name,
  c.need_type,
  COUNT(e.record_id) AS linked_expenses,
  COALESCE(ROUND(SUM(e.amount_inr), 2), 0.00) AS total_amount_inr
FROM expenses e
RIGHT JOIN expense_categories c ON e.category_id = c.category_id
GROUP BY c.category_id, c.category_name, c.need_type
ORDER BY linked_expenses DESC;

-- Query 9 (Meaningful SELF JOIN): Pairs of users living in the same city for peer comparison
-- Tables: users u1 JOIN users u2 | Condition: u1.city = u2.city AND u1.user_id < u2.user_id
-- Purpose: Demonstrates SELF JOIN without duplicate mirror pairs or self-pairing.
SELECT
  u1.city,
  u1.user_id AS user_1_id,
  u1.user_name AS user_1_name,
  u2.user_id AS user_2_id,
  u2.user_name AS user_2_name
FROM users u1
INNER JOIN users u2
  ON u1.city = u2.city
 AND u1.user_id < u2.user_id
ORDER BY u1.city, u1.user_id;
