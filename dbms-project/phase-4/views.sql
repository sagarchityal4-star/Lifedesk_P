-- ============================================================================
-- LifeDesk – Your Personal Management System
-- Phase 4: Dynamic Database Views (views.sql)
-- Purpose: Dynamically computes derived attributes (month, weekday, fiscal_quarter,
--          income_spent_pct, days_to_due, warranty_status, document_status)
--          from current normalized base data without storing stale snapshot values.
-- ============================================================================

USE lifedesk_db;

-- ----------------------------------------------------------------------------
-- VIEW 1: vw_user_expenses
-- Enriches expenses with user details, category metadata, optional asset type,
-- and dynamic derived temporal/ratio attributes.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_user_expenses AS
SELECT
  e.record_id,
  e.user_id,
  u.user_name,
  u.city,
  u.occupation,
  e.expense_date,
  DATE_FORMAT(e.expense_date, '%Y-%m') AS expense_month,
  DAYNAME(e.expense_date) AS weekday,
  CONCAT(
    'FY',
    IF(MONTH(e.expense_date) >= 4, YEAR(e.expense_date), YEAR(e.expense_date) - 1),
    '-',
    LPAD((IF(MONTH(e.expense_date) >= 4, YEAR(e.expense_date), YEAR(e.expense_date) - 1) + 1) % 100, 2, '0'),
    ' Q',
    CASE
      WHEN MONTH(e.expense_date) BETWEEN 4 AND 6 THEN 1
      WHEN MONTH(e.expense_date) BETWEEN 7 AND 9 THEN 2
      WHEN MONTH(e.expense_date) BETWEEN 10 AND 12 THEN 3
      ELSE 4
    END
  ) AS fiscal_quarter,
  c.category_name,
  c.need_type,
  c.is_recurring,
  e.description,
  e.merchant,
  e.amount_inr,
  u.monthly_income_inr,
  ROUND((e.amount_inr / u.monthly_income_inr) * 100, 2) AS income_spent_pct,
  e.payment_mode,
  atp.reference_asset AS linked_asset_name,
  e.due_date,
  DATEDIFF(e.due_date, e.expense_date) AS days_to_due,
  e.payment_status
FROM expenses e
INNER JOIN users u ON e.user_id = u.user_id
INNER JOIN expense_categories c ON e.category_id = c.category_id
LEFT JOIN assets a ON e.asset_id = a.asset_id
LEFT JOIN asset_types atp ON a.asset_type_id = atp.asset_type_id;

-- ----------------------------------------------------------------------------
-- VIEW 2: vw_category_spending
-- Aggregates total spending, transaction count, average, min, max, and share %
-- across all 15 categories.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_category_spending AS
SELECT
  c.category_id,
  c.category_name,
  c.need_type,
  c.is_recurring,
  COUNT(e.record_id) AS transaction_count,
  COALESCE(SUM(e.amount_inr), 0.00) AS total_spent_inr,
  ROUND(COALESCE(AVG(e.amount_inr), 0.00), 2) AS avg_amount_inr,
  COALESCE(MIN(e.amount_inr), 0.00) AS min_amount_inr,
  COALESCE(MAX(e.amount_inr), 0.00) AS max_amount_inr
FROM expense_categories c
LEFT JOIN expenses e ON c.category_id = e.category_id
GROUP BY c.category_id, c.category_name, c.need_type, c.is_recurring;

-- ----------------------------------------------------------------------------
-- VIEW 3: vw_asset_details
-- Joins assets with owners and asset_types, computing live warranty countdowns
-- and status dynamically against CURDATE() (standardized 30-day app rule;
-- note: Phase 1 documented 90-day snapshot threshold in CSV).
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_asset_details AS
SELECT
  a.asset_id,
  a.user_id,
  u.user_name,
  u.city,
  atp.reference_asset,
  atp.asset_category,
  a.asset_purchase_date,
  a.asset_purchase_price_inr,
  a.asset_condition,
  a.last_service_date,
  a.warranty_period_months,
  a.warranty_end_date,
  DATEDIFF(a.warranty_end_date, CURDATE()) AS days_to_warranty_expiry,
  CASE
    WHEN a.warranty_end_date < CURDATE() THEN 'Expired'
    WHEN DATEDIFF(a.warranty_end_date, CURDATE()) <= 30 THEN 'Expiring Soon'
    ELSE 'Active'
  END AS live_warranty_status
FROM assets a
INNER JOIN users u ON a.user_id = u.user_id
INNER JOIN asset_types atp ON a.asset_type_id = atp.asset_type_id;

-- ----------------------------------------------------------------------------
-- VIEW 4: vw_expiring_documents
-- Computes dynamic document validity status and remaining days relative to CURDATE().
-- Uses <= 90 days here to surface upcoming renewals cleanly alongside Expired docs.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_expiring_documents AS
SELECT
  d.document_id,
  d.user_id,
  u.user_name,
  d.document_type,
  d.document_issue_date,
  d.document_expiry_date,
  DATEDIFF(d.document_expiry_date, CURDATE()) AS days_to_document_expiry,
  CASE
    WHEN d.document_expiry_date < CURDATE() THEN 'Expired'
    WHEN DATEDIFF(d.document_expiry_date, CURDATE()) <= 90 THEN 'Expiring Soon'
    ELSE 'Active'
  END AS live_document_status
FROM documents d
INNER JOIN users u ON d.user_id = u.user_id;

-- ----------------------------------------------------------------------------
-- VIEW 5: vw_pending_reminders
-- Surfaces non-completed reminders joined with expense, category, and user details.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_pending_reminders AS
SELECT
  r.reminder_id,
  r.record_id,
  u.user_id,
  u.user_name,
  c.category_name,
  e.merchant,
  e.amount_inr,
  e.due_date,
  e.payment_status,
  r.reminder_priority,
  r.reminder_status
FROM reminders r
INNER JOIN expenses e ON r.record_id = e.record_id
INNER JOIN users u ON e.user_id = u.user_id
INNER JOIN expense_categories c ON e.category_id = c.category_id
WHERE r.reminder_status <> 'Completed';

-- ----------------------------------------------------------------------------
-- VIEW 6: vw_user_financial_summary
-- Per-user executive summary combining spend, asset portfolio value (without
-- flat-file duplication), asset count, and document count.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_user_financial_summary AS
SELECT
  u.user_id,
  u.user_name,
  u.city,
  u.occupation,
  u.monthly_income_inr,
  (SELECT COUNT(*) FROM expenses e WHERE e.user_id = u.user_id) AS expense_count,
  (SELECT COALESCE(SUM(e.amount_inr), 0.00) FROM expenses e WHERE e.user_id = u.user_id) AS total_spent_inr,
  (SELECT COUNT(*) FROM assets a WHERE a.user_id = u.user_id) AS asset_count,
  (SELECT COALESCE(SUM(a.asset_purchase_price_inr), 0.00) FROM assets a WHERE a.user_id = u.user_id) AS total_asset_value_inr,
  (SELECT COUNT(*) FROM documents d WHERE d.user_id = u.user_id) AS document_count
FROM users u;
