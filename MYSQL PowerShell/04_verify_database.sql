-- ============================================================================
-- LifeDesk – Your Personal Management System
-- File: 04_verify_database.sql
-- Purpose: Post-import audit verifying all table counts, keys, NULL hygiene,
--          referential integrity, and aggregate financial reconciliation.
-- ============================================================================

USE lifedesk_presentation_db;

-- 1. Display all tables and storage engine metadata
-- Expected: 7 BASE TABLE rows, all ENGINE = InnoDB
SELECT table_name, engine, table_rows
FROM information_schema.tables
WHERE table_schema = 'lifedesk_presentation_db'
ORDER BY table_name;

-- 2–8. Exact table row-count reconciliation against lifedesk_dataset.csv
-- Expected: users=25, expense_categories=15, asset_types=6, assets=95,
--           documents=125, expenses=1100, reminders=1100
SELECT 'users'              AS table_name, COUNT(*) AS actual_rows, 25   AS expected_rows FROM users
UNION ALL
SELECT 'expense_categories' AS table_name, COUNT(*) AS actual_rows, 15   AS expected_rows FROM expense_categories
UNION ALL
SELECT 'asset_types'        AS table_name, COUNT(*) AS actual_rows, 6    AS expected_rows FROM asset_types
UNION ALL
SELECT 'assets'             AS table_name, COUNT(*) AS actual_rows, 95   AS expected_rows FROM assets
UNION ALL
SELECT 'documents'          AS table_name, COUNT(*) AS actual_rows, 125  AS expected_rows FROM documents
UNION ALL
SELECT 'expenses'           AS table_name, COUNT(*) AS actual_rows, 1100 AS expected_rows FROM expenses
UNION ALL
SELECT 'reminders'          AS table_name, COUNT(*) AS actual_rows, 1100 AS expected_rows FROM reminders;

-- 9. Check for duplicate primary keys (should return 0 rows)
SELECT user_id, COUNT(*) AS dup_cnt FROM users GROUP BY user_id HAVING COUNT(*) > 1;
SELECT record_id, COUNT(*) AS dup_cnt FROM expenses GROUP BY record_id HAVING COUNT(*) > 1;

-- 10. Check for orphan foreign-key references across all child tables (Expected: 0 for every check)
SELECT
  (SELECT COUNT(*) FROM assets a LEFT JOIN users u ON a.user_id = u.user_id WHERE u.user_id IS NULL) AS orphan_assets_user,
  (SELECT COUNT(*) FROM assets a LEFT JOIN asset_types t ON a.asset_type_id = t.asset_type_id WHERE t.asset_type_id IS NULL) AS orphan_assets_type,
  (SELECT COUNT(*) FROM documents d LEFT JOIN users u ON d.user_id = u.user_id WHERE u.user_id IS NULL) AS orphan_documents_user,
  (SELECT COUNT(*) FROM expenses e LEFT JOIN users u ON e.user_id = u.user_id WHERE u.user_id IS NULL) AS orphan_expenses_user,
  (SELECT COUNT(*) FROM expenses e LEFT JOIN expense_categories c ON e.category_id = c.category_id WHERE c.category_id IS NULL) AS orphan_expenses_cat,
  (SELECT COUNT(*) FROM expenses e WHERE e.asset_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM assets a WHERE a.asset_id = e.asset_id)) AS orphan_expenses_asset,
  (SELECT COUNT(*) FROM reminders r LEFT JOIN expenses e ON r.record_id = e.record_id WHERE e.record_id IS NULL) AS orphan_reminders_expense;

-- 11. Verify NULL handling and 'General' sentinel conversion on expenses
-- Expected: null_asset_id=778 (General -> NULL), linked_asset=322,
--           null_description=34, null_merchant=15, null_payment_mode=27
SELECT
  COUNT(*) AS total_expenses,
  SUM(CASE WHEN asset_id IS NULL THEN 1 ELSE 0 END) AS general_null_asset_count,
  SUM(CASE WHEN asset_id IS NOT NULL THEN 1 ELSE 0 END) AS asset_linked_count,
  SUM(CASE WHEN description IS NULL THEN 1 ELSE 0 END) AS null_description_count,
  SUM(CASE WHEN merchant IS NULL THEN 1 ELSE 0 END) AS null_merchant_count,
  SUM(CASE WHEN payment_mode IS NULL THEN 1 ELSE 0 END) AS null_payment_mode_count
FROM expenses;

-- 12. Verify category relationships across all 15 categories
SELECT
  c.category_id,
  c.category_name,
  c.need_type,
  c.is_recurring,
  COUNT(e.record_id) AS expense_count,
  ROUND(SUM(e.amount_inr), 2) AS category_total_inr
FROM expense_categories c
LEFT JOIN expenses e ON c.category_id = e.category_id
GROUP BY c.category_id, c.category_name, c.need_type, c.is_recurring
ORDER BY expense_count DESC;

-- 13. Verify asset relationships by asset type (confirming no fake 'General' asset exists)
SELECT
  t.asset_type_id,
  t.reference_asset,
  t.asset_category,
  COUNT(DISTINCT a.asset_id) AS unique_assets,
  COUNT(e.record_id) AS linked_expense_rows
FROM asset_types t
LEFT JOIN assets a ON t.asset_type_id = a.asset_type_id
LEFT JOIN expenses e ON a.asset_id = e.asset_id
GROUP BY t.asset_type_id, t.reference_asset, t.asset_category
ORDER BY unique_assets DESC;

-- 14. Reconcile total expense spend & true unique asset portfolio value
-- Expected: total_spend_inr = 2540288.79 | true_asset_portfolio_inr = 18783700.00
SELECT
  (SELECT COUNT(*) FROM expenses) AS total_expense_records,
  (SELECT ROUND(SUM(amount_inr), 2) FROM expenses) AS total_spend_inr,
  (SELECT COUNT(*) FROM assets) AS unique_assets,
  (SELECT ROUND(SUM(asset_purchase_price_inr), 2) FROM assets) AS true_asset_portfolio_inr;
