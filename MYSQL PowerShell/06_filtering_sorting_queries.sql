-- ============================================================================
-- LifeDesk – Your Personal Management System
-- File: 06_filtering_sorting_queries.sql
-- Purpose: Demonstrates WHERE, AND, OR, NOT, BETWEEN, IN, LIKE, IS NULL,
--          IS NOT NULL, ORDER BY, LIMIT, and DISTINCT using real LifeDesk data.
-- ============================================================================

USE lifedesk_presentation_db;

-- Query 1: Find high-value expenses strictly above Rs. 5,000 (WHERE + ORDER BY)
SELECT record_id, user_id, expense_date, description, merchant, amount_inr
FROM expenses
WHERE amount_inr > 5000.00
ORDER BY amount_inr DESC
LIMIT 20;

-- Query 2: Find expenses between Rs. 1,000 and Rs. 10,000 paid via UPI (BETWEEN + AND)
SELECT record_id, user_id, expense_date, description, amount_inr, payment_mode
FROM expenses
WHERE amount_inr BETWEEN 1000.00 AND 10000.00
  AND payment_mode = 'UPI'
ORDER BY amount_inr DESC
LIMIT 20;

-- Query 3: Find expenses paid by either Credit Card or Net Banking (IN)
SELECT record_id, user_id, expense_date, merchant, amount_inr, payment_mode
FROM expenses
WHERE payment_mode IN ('Credit Card', 'Net Banking')
ORDER BY expense_date DESC
LIMIT 20;

-- Query 4: Find unpaid bills that are Pending OR Overdue (OR / NOT)
SELECT record_id, user_id, expense_date, due_date, amount_inr, payment_status
FROM expenses
WHERE payment_status = 'Pending' OR payment_status = 'Overdue'
ORDER BY due_date ASC;

-- Same logic shown using NOT
SELECT record_id, user_id, expense_date, due_date, amount_inr, payment_status
FROM expenses
WHERE NOT payment_status = 'Paid'
ORDER BY due_date ASC;

-- Query 5: Find Q1 2026 expenses within an exact date range (BETWEEN dates)
SELECT record_id, user_id, expense_date, description, amount_inr
FROM expenses
WHERE expense_date BETWEEN '2026-01-01' AND '2026-03-31'
ORDER BY expense_date ASC
LIMIT 25;

-- Query 6: Find expenses with NO linked asset ('General' mapped to NULL -> IS NULL)
SELECT record_id, user_id, category_id, expense_date, description, amount_inr
FROM expenses
WHERE asset_id IS NULL
ORDER BY expense_date DESC
LIMIT 20;

-- Query 7: Find expenses that ARE linked to a tracked personal asset (IS NOT NULL)
SELECT record_id, user_id, asset_id, expense_date, description, amount_inr
FROM expenses
WHERE asset_id IS NOT NULL
ORDER BY amount_inr DESC
LIMIT 20;

-- Query 8: Find high-value assets purchased for >= Rs. 1,00,000
SELECT asset_id, user_id, asset_type_id, asset_purchase_date, asset_purchase_price_inr, asset_condition
FROM assets
WHERE asset_purchase_price_inr >= 100000.00
ORDER BY asset_purchase_price_inr DESC;

-- Query 9: Display the top 10 highest-value expenses across all 1,100 rows (ORDER BY + LIMIT)
SELECT record_id, user_id, expense_date, description, merchant, amount_inr, payment_status
FROM expenses
ORDER BY amount_inr DESC
LIMIT 10;

-- Query 10: Find all users located in Pune or Mumbai (WHERE + IN + ORDER BY)
SELECT user_id, user_name, city, occupation, monthly_income_inr
FROM users
WHERE city IN ('Pune', 'Mumbai')
ORDER BY city, monthly_income_inr DESC;

-- Query 11: Pattern search on merchant names using LIKE (e.g., Airtel, HDFC, BigBasket, Amazon)
SELECT DISTINCT merchant
FROM expenses
WHERE merchant LIKE '%Airtel%'
   OR merchant LIKE '%Amazon%'
   OR merchant LIKE '%BigBasket%'
   OR merchant LIKE '%Electricity%'
ORDER BY merchant;

-- Query 12: List distinct cities and occupations represented by LifeDesk users
SELECT DISTINCT city, occupation
FROM users
ORDER BY city, occupation;
