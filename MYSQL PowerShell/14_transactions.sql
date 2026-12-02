-- ============================================================================
-- LifeDesk – Your Personal Management System
-- File: 14_transactions.sql
-- Purpose: Demonstrates ACID properties (Atomicity, Consistency, Isolation,
--          Durability) and Transaction Control Language (TCL) commands:
--          START TRANSACTION, COMMIT, ROLLBACK, SAVEPOINT, ROLLBACK TO SAVEPOINT.
--
-- ACID Explanation:
--   A - Atomicity   : Coupled inserts/updates across `expenses` and `reminders`
--                     succeed together or abort completely via ROLLBACK.
--   C - Consistency : All PK, FK, NOT NULL, UNIQUE, and CHECK rules stay valid.
--   I - Isolation   : Uncommitted changes in this session are hidden from
--                     other concurrent sessions under InnoDB REPEATABLE READ.
--   D - Durability  : Committed updates survive server restarts via redo logs.
-- ============================================================================

USE lifedesk_presentation_db;

-- Confirm transactional storage engine (`ENGINE = InnoDB`)
SHOW TABLE STATUS WHERE Name IN ('expenses', 'reminders', 'users');

-- Baseline row counts before demos (Expected: 1100 expenses, 1100 reminders)
SELECT
  (SELECT COUNT(*) FROM expenses) AS expenses_before,
  (SELECT COUNT(*) FROM reminders) AS reminders_before;

-- ============================================================================
-- DEMO 1: ATOMICITY & FULL ROLLBACK
-- Scenario: Begin inserting a test expense, inspect uncommitted state, then
--           ROLLBACK cleanly so the database returns to exact 1,100-row state.
-- ============================================================================
START TRANSACTION;

INSERT INTO expenses (
  record_id, user_id, category_id, asset_id, expense_date,
  description, merchant, amount_inr, payment_mode, due_date, payment_status
) VALUES (
  'E9801', 'U001', 6, NULL, '2026-10-20',
  'Demo rollback grocery test', 'D-Mart', 1500.00, 'UPI', '2026-10-20', 'Paid'
);

-- Uncommitted visibility inside current session (Expected: 1101)
SELECT COUNT(*) AS count_inside_open_txn FROM expenses;

ROLLBACK;

-- Verified reverted back to exact 1,100 baseline rows
SELECT COUNT(*) AS count_after_full_rollback FROM expenses;

-- ============================================================================
-- DEMO 2: SAVEPOINT, PARTIAL ROLLBACK, COMMIT & CLEANUP
-- Scenario: Add pending expense E9802 + reminder, mark both Paid/Completed,
--           save SAVEPOINT `sp_after_settlement`, simulate an accidental amount
--           corruption (99999.00), undo ONLY that error via ROLLBACK TO SAVEPOINT,
--           COMMIT the valid change, then cleanly remove the temporary test record.
-- ============================================================================
START TRANSACTION;

INSERT INTO expenses (
  record_id, user_id, category_id, asset_id, expense_date,
  description, merchant, amount_inr, payment_mode, due_date, payment_status
) VALUES (
  'E9802', 'U004', 9, NULL, '2026-10-20',
  'Fiber broadband demo bill', 'Airtel Xstream', 999.00, 'UPI', '2026-10-25', 'Pending'
);

INSERT INTO reminders (record_id, reminder_priority, reminder_status)
VALUES ('E9802', 'High', 'Open');

-- Settle both expense and reminder cleanly
UPDATE expenses SET payment_status = 'Paid' WHERE record_id = 'E9802';
UPDATE reminders SET reminder_status = 'Completed' WHERE record_id = 'E9802';

SAVEPOINT sp_after_settlement;

-- Simulate accidental data-entry error on amount
UPDATE expenses SET amount_inr = 99999.00 WHERE record_id = 'E9802';
SELECT record_id, amount_inr AS corrupted_amount FROM expenses WHERE record_id = 'E9802';

-- Partial rollback restores 999.00 while preserving the Paid / Completed updates!
ROLLBACK TO SAVEPOINT sp_after_settlement;

SELECT
  e.record_id,
  e.amount_inr AS restored_amount,
  e.payment_status,
  r.reminder_status
FROM expenses e
INNER JOIN reminders r ON e.record_id = r.record_id
WHERE e.record_id = 'E9802';

COMMIT;

-- Verify persisted committed record, then remove temporary test row cleanly
-- (`ON DELETE CASCADE` deletes linked reminder row automatically!)
START TRANSACTION;
DELETE FROM expenses WHERE record_id = 'E9802';
COMMIT;

-- Final clean baseline confirmation (Expected: 1100 expenses, 1100 reminders)
SELECT
  (SELECT COUNT(*) FROM expenses) AS final_expenses_count,
  (SELECT COUNT(*) FROM reminders) AS final_reminders_count;
