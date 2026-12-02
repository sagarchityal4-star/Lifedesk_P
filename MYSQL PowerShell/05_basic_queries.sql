-- ============================================================================
-- LifeDesk – Your Personal Management System
-- File: 05_basic_queries.sql
-- Purpose: Beginner-friendly SELECT and basic projection/count queries for
--          the opening portion of the DBMS practical demonstration.
-- ============================================================================

USE lifedesk_presentation_db;

-- Query 1: Display all 25 users registered in LifeDesk
SELECT * FROM users ORDER BY user_id;

-- Query 2: Display the first 20 expense records chronologically
SELECT * FROM expenses ORDER BY expense_date, record_id LIMIT 20;

-- Query 3: Display the first 25 personal assets (sorted by purchase price)
SELECT * FROM assets ORDER BY asset_purchase_price_inr DESC LIMIT 25;

-- Query 4: Display the first 25 personal and compliance documents
SELECT * FROM documents ORDER BY user_id, document_expiry_date LIMIT 25;

-- Query 5: Display all 15 normalized expense categories (3NF lookup table)
SELECT * FROM expense_categories ORDER BY category_id;

-- Query 6: Display non-completed reminders (`Open` or `Overdue`) first
SELECT * FROM reminders
WHERE reminder_status <> 'Completed'
ORDER BY reminder_status DESC, reminder_priority, reminder_id;

-- Query 7: Column projection — display key fields from the expenses table
SELECT
  record_id,
  user_id,
  expense_date,
  merchant,
  amount_inr,
  payment_mode,
  payment_status
FROM expenses
ORDER BY expense_date DESC, record_id DESC
LIMIT 20;

-- Query 8: Find the total number of expense records (Expected: 1,100)
SELECT COUNT(*) AS total_expenses FROM expenses;

-- Query 9: Find the total number of registered users (Expected: 25)
SELECT COUNT(*) AS total_users FROM users;

-- Query 10: Display all distinct payment modes (including NULL count visibility)
SELECT DISTINCT payment_mode
FROM expenses
ORDER BY payment_mode;
