-- ============================================================================
-- LifeDesk – Your Personal Management System
-- File: 12_views.sql
-- Purpose: Creates 4 dynamic reporting views replacing the 9 excluded derived
--          CSV columns and demonstrates live SELECT queries against each view.
-- ============================================================================

USE lifedesk_presentation_db;

-- ----------------------------------------------------------------------------
-- VIEW 1: vw_user_expenses
-- What it does: Combines expenses, users, expense_categories, and optional
--               assets/asset_types while computing month, weekday, Indian
--               fiscal quarter, income_spent_pct, and days_to_due dynamically.
-- Practical use: Powers unified transaction tables & PowerShell reports
--                without storing duplicate text or stale formula snapshots.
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
-- What it does: Pre-aggregates count, total, avg, min, max across all 15
--               categories using LEFT JOIN to keep even zero-spend categories.
-- Practical use: Instant budget dashboard and Need/Want breakdown reporting.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_category_spending AS
SELECT
  c.category_id,
  c.category_name,
  c.need_type,
  c.is_recurring,
  COUNT(e.record_id) AS transaction_count,
  COALESCE(ROUND(SUM(e.amount_inr), 2), 0.00) AS total_spent_inr,
  COALESCE(ROUND(AVG(e.amount_inr), 2), 0.00) AS avg_amount_inr,
  COALESCE(MIN(e.amount_inr), 0.00) AS min_amount_inr,
  COALESCE(MAX(e.amount_inr), 0.00) AS max_amount_inr
FROM expense_categories c
LEFT JOIN expenses e ON c.category_id = e.category_id
GROUP BY c.category_id, c.category_name, c.need_type, c.is_recurring;

-- ----------------------------------------------------------------------------
-- VIEW 3: vw_asset_details
-- What it does: Enriches all 95 assets with owner info, asset category, and
--               real-time warranty countdown against CURDATE().
-- Practical use: Eliminates stale snapshot warranty_status fields and prevents
--                flat-CSV sum inflation by querying the 95-row entity directly.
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
-- What it does: Joins documents with users and computes remaining days to
--               expiry dynamically against CURDATE() using a 90-day alert window.
-- Practical use: Compliance & document renewal alert widget.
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

-- ============================================================================
-- VERIFY & RETRIEVE DATA FROM ALL 4 VIEWS
-- ============================================================================

-- Retrieve sample enriched expenses from vw_user_expenses
SELECT
  record_id,
  user_name,
  expense_date,
  fiscal_quarter,
  category_name,
  amount_inr,
  income_spent_pct,
  linked_asset_name,
  days_to_due
FROM vw_user_expenses
ORDER BY amount_inr DESC
LIMIT 15;

-- Retrieve full category budget summary from vw_category_spending
SELECT * FROM vw_category_spending ORDER BY total_spent_inr DESC;

-- Retrieve warranty countdown breakdown from vw_asset_details
SELECT live_warranty_status, COUNT(*) AS asset_count, ROUND(SUM(asset_purchase_price_inr), 2) AS total_value_inr
FROM vw_asset_details
GROUP BY live_warranty_status;

-- Retrieve urgent documents (`Expired` or `Expiring Soon`) from vw_expiring_documents
SELECT document_id, user_name, document_type, document_expiry_date, days_to_document_expiry, live_document_status
FROM vw_expiring_documents
WHERE live_document_status IN ('Expired', 'Expiring Soon')
ORDER BY document_expiry_date ASC
LIMIT 20;
