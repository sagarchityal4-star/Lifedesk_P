-- ============================================================================
-- LifeDesk – Your Personal Management System
-- Phase 4: Transaction Management & ACID Demonstration (transactions.sql)
-- Purpose: Safely demonstrates START TRANSACTION, SAVEPOINT, ROLLBACK,
--          and COMMIT on lifedesk_db (InnoDB) without corrupting imported data.
-- ============================================================================

USE lifedesk_db;

-- Verify InnoDB is active (supports full ACID transactions & row-level locking)
SELECT TABLE_NAME, ENGINE
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = 'lifedesk_db'
ORDER BY TABLE_NAME;

-- ============================================================================
-- DEMONSTRATION 1: ATOMICITY & ROLLBACK (All-or-Nothing Expense + Reminder)
-- Scenario: Insert a new expense ('E9001') and an invalid reminder or cancel
--           the operation via ROLLBACK so zero partial changes persist.
-- ============================================================================
SELECT COUNT(*) AS count_before_demo1 FROM expenses;

START TRANSACTION;

INSERT INTO expenses (
  record_id, user_id, category_id, asset_id, expense_date,
  description, merchant, amount_inr, payment_mode, due_date, payment_status
)
VALUES (
  'E9001', 'U001',
  (SELECT category_id FROM expense_categories WHERE category_name = 'Maintenance'),
  (SELECT asset_id FROM assets WHERE user_id = 'U001' LIMIT 1),
  '2026-10-20', 'Test Brake Servicing', 'Authorized Center',
  1500.00, 'UPI', '2026-10-20', 'Paid'
);

INSERT INTO reminders (record_id, reminder_priority, reminder_status)
VALUES ('E9001', 'Medium', 'Completed');

-- Verify visible inside current transaction before rollback
SELECT record_id, amount_inr, payment_status FROM expenses WHERE record_id = 'E9001';

-- Roll back the entire transaction atomically
ROLLBACK;

-- Confirm original count is untouched (Atomicity verified)
SELECT COUNT(*) AS count_after_demo1_rollback FROM expenses;

-- ============================================================================
-- DEMONSTRATION 2: SAVEPOINT & PARTIAL ROLLBACK + COMMIT
-- Scenario: Update a pending bill's status to 'Paid' and complete its reminder,
--           create a SAVEPOINT, test an accidental modification, roll back ONLY
--           to the SAVEPOINT, and finally COMMIT (then cleanly revert test row
--           or use a temporary record so original dataset remains 1,100 rows).
-- ============================================================================
START TRANSACTION;

-- Insert temporary test expense E9002
INSERT INTO expenses (
  record_id, user_id, category_id, asset_id, expense_date,
  description, merchant, amount_inr, payment_mode, due_date, payment_status
)
VALUES (
  'E9002', 'U001',
  (SELECT category_id FROM expense_categories WHERE category_name = 'Internet'),
  NULL,
  '2026-10-20', 'Temp Broadband Test', 'Jio Fiber',
  999.00, 'UPI', '2026-10-25', 'Pending'
);

INSERT INTO reminders (record_id, reminder_priority, reminder_status)
VALUES ('E9002', 'High', 'Open');

SAVEPOINT sp_after_pending_insert;

-- Simulate settling the bill
UPDATE expenses SET payment_status = 'Paid' WHERE record_id = 'E9002';
UPDATE reminders SET reminder_status = 'Completed' WHERE record_id = 'E9002';

SAVEPOINT sp_after_settlement;

-- Simulate an accidental wrong amount update
UPDATE expenses SET amount_inr = 99999.00 WHERE record_id = 'E9002';
SELECT record_id, amount_inr, payment_status FROM expenses WHERE record_id = 'E9002';

-- Undo ONLY the accidental update back to sp_after_settlement
ROLLBACK TO SAVEPOINT sp_after_settlement;
SELECT record_id, amount_inr, payment_status FROM expenses WHERE record_id = 'E9002';

-- Commit the verified settlement (then clean up temporary E9002 in its own txn)
COMMIT;

-- Verify committed E9002 persisted (Durability)
SELECT e.record_id, e.amount_inr, e.payment_status, r.reminder_status
FROM expenses e
JOIN reminders r ON e.record_id = r.record_id
WHERE e.record_id = 'E9002';

-- Clean up temporary test row E9002 (ON DELETE CASCADE removes its reminder too)
START TRANSACTION;
DELETE FROM expenses WHERE record_id = 'E9002';
COMMIT;

-- Final count verification: original 1,100 expenses & 1,100 reminders preserved
SELECT
  (SELECT COUNT(*) FROM expenses) AS final_expenses_count,
  (SELECT COUNT(*) FROM reminders) AS final_reminders_count;
