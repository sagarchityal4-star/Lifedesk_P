-- ============================================================================
-- LifeDesk – Your Personal Management System
-- File: 15_indexes_and_performance.sql
-- Purpose: Demonstrates SHOW INDEX, UNIQUE INDEX inspection, EXPLAIN plan
--          analysis BEFORE and AFTER CREATE INDEX, and composite B-Tree use.
-- Note: Avoids duplicate indexes on columns already indexed in 02_create_tables.sql.
-- ============================================================================

USE lifedesk_presentation_db;

-- 1. Inspect existing Primary, Unique (Non_unique = 0), and Secondary Indexes
SHOW INDEX FROM expense_categories;
SHOW INDEX FROM asset_types;
SHOW INDEX FROM expenses;

-- 2. EXPLAIN query ALREADY covered by composite index `idx_expenses_user_date (user_id, expense_date)`
-- Expected: Uses `idx_expenses_user_id` or `idx_expenses_user_date` (avoiding 1,100-row scan)
EXPLAIN
SELECT record_id, expense_date, description, amount_inr
FROM expenses
WHERE user_id = 'U001'
  AND expense_date >= '2026-01-01';

-- 3. EXPLAIN high-value filter BEFORE creating an index on `amount_inr`
-- Expected BEFORE index: type = ALL, key = NULL, rows ~ 1100 (Full Table Scan)
EXPLAIN
SELECT record_id, user_id, expense_date, merchant, amount_inr
FROM expenses
WHERE amount_inr >= 10000.00
ORDER BY amount_inr DESC;

-- 4. Create a new non-duplicate B-Tree index on `expenses(amount_inr)`
--    (Idempotent check ensures re-running this script in a demo never throws Duplicate Key)
SET @idx_exists := (
  SELECT COUNT(*)
  FROM information_schema.statistics
  WHERE table_schema = 'lifedesk_presentation_db'
    AND table_name = 'expenses'
    AND index_name = 'idx_expenses_amount'
);
SET @create_idx_sql := IF(
  @idx_exists = 0,
  'CREATE INDEX idx_expenses_amount ON expenses (amount_inr)',
  'SELECT ''idx_expenses_amount already exists'' AS index_status'
);
PREPARE stmt FROM @create_idx_sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- Refresh table optimizer statistics so EXPLAIN immediately uses the new B-Tree
ANALYZE TABLE expenses;

-- 5. EXPLAIN high-value filter AFTER creating `idx_expenses_amount`
-- Expected AFTER index: type = range, key = idx_expenses_amount, dramatically fewer rows examined!
EXPLAIN
SELECT record_id, user_id, expense_date, merchant, amount_inr
FROM expenses
WHERE amount_inr >= 10000.00
ORDER BY amount_inr DESC;

-- 6. Demonstrate CREATE UNIQUE INDEX cleanly on a temporary reference lookup example
--    (Shows how UNIQUE INDEX guarantees zero duplicate lookup codes at the storage layer)
DROP TEMPORARY TABLE IF EXISTS tmp_payment_channels;
CREATE TEMPORARY TABLE tmp_payment_channels (
  channel_id   INT PRIMARY KEY,
  channel_code VARCHAR(20) NOT NULL
);
CREATE UNIQUE INDEX uq_tmp_channel_code ON tmp_payment_channels (channel_code);
SHOW INDEX FROM tmp_payment_channels;
DROP TEMPORARY TABLE IF EXISTS tmp_payment_channels;

-- 7. Verify updated index catalog on `expenses`
SHOW INDEX FROM expenses;
