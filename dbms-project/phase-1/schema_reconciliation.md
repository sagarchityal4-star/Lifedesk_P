# Phase 1 — Existing PostgreSQL Schema vs. Dataset Reconciliation

**Course:** Database Management Systems (`SC2110`)  
**Project:** LifeDesk — Your Personal Management System  
**Phase:** Phase 1 — Dataset Analysis & Database Requirement Identification  
**Scope Note:** Compares the existing PostgreSQL/Supabase DDL files (`sql/database_schema.sql`, `sql/schema.sql`, `sql/database_migration_existing.sql`, `sql/database_rls_policies.sql`, `sql/database_verification.sql`) against the 40-column `lifedesk_dataset.csv`. The existing SQL schema serves only as an application reference and does **not** override academic normalization or full dataset preservation requirements for Phase 2–4.

---

## 1. Summary of Existing SQL Files Inspected

| SQL File | Primary Key Style | Key Differences Inside `sql/` |
| :--- | :--- | :--- |
| `sql/database_schema.sql` | Table-specific UUID PKs (`asset_id`, `document_id`, `expense_id`, `bill_id`, `reminder_id`, `maintenance_id`; `profiles.id`) | **Active frontend-aligned schema** (`src/js/modules/*.js` filter by `*_id`). Omits `profiles.email`, `expenses.is_recurring`, and `'Overdue'` in `bills.status`. Omits `documents.file_path/file_name/file_type` used in `documents.js`. |
| `sql/schema.sql` | Generic `id` UUID PK on all 7 tables | Includes `profiles.email`, `expenses.is_recurring`, and `bills.status IN ('Pending', 'Paid', 'Overdue')`. Incompatible with current JS `.eq('expense_id', id)` and `maintenance` join `assets(asset_id, asset_name)`. |
| `sql/database_migration_existing.sql` | Preserves existing `*_id` PKs | Safely adds `notes`, `type`, `payment_mode`, `category`, `updated_at`, grants, RLS, 11 indexes, and `handle_new_user()` trigger. |
| `sql/database_rls_policies.sql` | Same as `database_schema.sql` | Standalone `GRANT`s + `ENABLE ROW LEVEL SECURITY` + 7 user-isolation policies (`auth.uid() = user_id` / `id`). |
| `sql/database_verification.sql` | Expects `*_id` PKs | Read-only check verifying columns, RLS enabled, 7 policies, and `authenticated` privileges. |

---

## 2. Dataset-to-PostgreSQL Reconciliation Table (All 40 CSV Attributes)

| # | Dataset Attribute | Existing SQL Table | Existing SQL Column | Match Status | Remarks |
| :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | `record_id` | `expenses` | `expense_id` (or `id` in `schema.sql`) | **Type / Format Difference** | CSV uses string `E0001..E1100`; SQL uses `UUID DEFAULT gen_random_uuid()`. |
| 2 | `user_id` | `profiles` / all 6 tables | `id` (`profiles`), `user_id` (others) | **Type / Format Difference** | CSV uses string `U001..U025`; SQL uses `UUID REFERENCES auth.users(id)`. |
| 3 | `user_name` | `profiles` | `full_name` | **Naming Match (Different Column Name)** | `user_name` maps semantically to `profiles.full_name` (`TEXT`). |
| 4 | `age_group` | — | *None* | **Missing in SQL** | Present in CSV (`5` brackets); absent from all PostgreSQL tables. |
| 5 | `city` | — | *None* | **Missing in SQL** | Present in CSV (`10` cities); absent from all PostgreSQL tables. |
| 6 | `occupation` | — | *None* | **Missing in SQL** | Present in CSV (`5` occupations); absent from all PostgreSQL tables. |
| 7 | `expense_date` | `expenses` | `expense_date` | **Exact Match** | Both `DATE` (`YYYY-MM-DD`). |
| 8 | `month` | — | *None* | **Derived (Not Stored in SQL)** | Deterministically derived from `expense_date` (`YYYY-MM`). Should **not** be stored as a physical base column. |
| 9 | `category` | `expenses` / `bills` | `category` | **Exact Match** | `TEXT NOT NULL` in `expenses`; `15` categories in CSV (slightly differs from UI dropdown list of `12` categories). |
| 10 | `description` | `expenses` / `maintenance` | `note` (`expenses`), `description` (`maintenance`) | **Naming Difference** | Maps to `expenses.note` (nullable `TEXT`) or `maintenance.description` (`NOT NULL`). |
| 11 | `merchant` | — | *None* | **Missing in SQL** | Present in CSV (`67` unique merchants, `15` nulls); absent from `expenses` table (UI placeholder mentions merchant in search bar, stored in `note` if at all). |
| 12 | `amount_inr` | `expenses` / `bills` | `amount` | **Naming Match** | `NUMERIC(12,2) NOT NULL CHECK (amount > 0)`. CSV uses `amount_inr` (`DECIMAL(12,2)`). |
| 13 | `payment_mode` | `expenses` | `payment_mode` | **Exact Match (Nullability Difference)** | SQL allows NULL with `DEFAULT 'UPI'`; CSV has `27` empty values across `5` modes. |
| 14 | `is_recurring` | `expenses` *(only in `schema.sql`)* | `is_recurring` *(only in `schema.sql`)* | **Partial / Schema Drift** | Exists as `BOOLEAN DEFAULT false` in `sql/schema.sql`, missing in `sql/database_schema.sql` and frontend JS. CSV uses `'Yes'/'No'`. |
| 15 | `need_type` | — | *None* | **Missing in SQL (Lookup Attribute)** | Present in CSV (`Essential`, `Non-Essential`), functionally determined by `category`. Candidate for `ExpenseCategory` lookup entity. |
| 16 | `linked_asset` | `maintenance` | `asset_id` | **Structural & Naming Difference** | CSV stores string name (or `'General'`) on *every* expense row (`322` asset-linked across `7` categories); SQL stores nullable `asset_id UUID FK` only on `maintenance`, not on `expenses`. |
| 17 | `payment_status` | `bills` | `status` | **Partial / Constraint Drift** | `database_schema.sql` allows `('Pending', 'Paid')`; `schema.sql` allows `('Pending', 'Paid', 'Overdue')`; CSV uses `('Paid', 'Pending', 'Overdue')`. |
| 18 | `due_date` | `bills` / `reminders` | `due_date` | **Exact Match (Entity Separation)** | Present on `bills` and `reminders` in SQL (`DATE NOT NULL`); absent on `expenses`. |
| 19 | `reminder_priority` | `reminders` | `priority` | **Naming Match** | `CHECK (priority IN ('Low', 'Medium', 'High'))` matches CSV values exactly. |
| 20 | `reminder_status` | `reminders` | `status` | **Domain Vocabulary Difference** | SQL uses `('Pending', 'Completed')`; CSV uses `('Completed', 'Open', 'Overdue')`. |
| 21 | `weekday` | — | *None* | **Derived (Not Stored in SQL)** | Derived from `expense_date`. Should be computed dynamically. |
| 22 | `fiscal_quarter` | — | *None* | **Derived (Not Stored in SQL)** | Derived from `expense_date` (Indian FY). Should be computed dynamically. |
| 23 | `monthly_income_inr` | — | *None* | **Missing in SQL** | CSV stores monthly income as a user attribute; SQL models `Income` as individual transactions (`expenses.type = 'Income'`). |
| 24 | `income_spent_pct` | — | *None* | **Derived (Not Stored in SQL)** | Derived ratio `(amount_inr / monthly_income_inr) * 100`. Should not be persisted statically. |
| 25 | `days_to_due` | — | *None* | **Derived (Not Stored in SQL)** | Derived difference `due_date - expense_date`. Computed dynamically in JS (`daysFromToday()`). |
| 26 | `reference_asset` | `assets` | `asset_name` | **Naming Match** | CSV stores generic type names (`Bike`, `Car`, etc.); SQL stores free-text `asset_name NOT NULL`. |
| 27 | `asset_category` | `assets` | `category` | **Naming / Value Difference** | CSV uses `'Appliance'`; SQL/UI uses `'Home Appliance'`. |
| 28 | `asset_purchase_date` | `assets` | `purchase_date` | **Naming Match** | Both `DATE`. |
| 29 | `asset_purchase_price_inr` | `assets` | `purchase_price` | **Naming Match** | SQL uses `NUMERIC(12,2) CHECK (purchase_price >= 0)`. |
| 30 | `asset_condition` | — | *None* | **Missing in SQL** | Present in CSV (`Excellent`, `Good`, `Fair`, `Needs Repair`); absent from `assets` table. |
| 31 | `last_service_date` | `maintenance` | `service_date` | **Structural Difference** | CSV stores only the *most recent* service date on each asset row; SQL models a 1:N `maintenance` history table with `service_date`, `description`, `cost`. |
| 32 | `warranty_period_months` | — | *None* | **Missing in SQL** | Present in CSV (`12, 24, 36, 60, 120` months); SQL stores only `warranty_end_date`. |
| 33 | `warranty_end_date` | `assets` | `warranty_end_date` | **Exact Match** | Both `DATE`. (In CSV, derived from `asset_purchase_date` + `warranty_period_months`). |
| 34 | `warranty_status` | — | *None* | **Derived (Not Stored in SQL)** | Computed dynamically in JS (`getExpiryBadge()` using 30-day rule vs CSV's 90-day snapshot rule). |
| 35 | `days_to_warranty_expiry` | — | *None* | **Derived (Not Stored in SQL)** | Computed dynamically in JS (`daysFromToday()`). |
| 36 | `document_type` | `documents` | `document_name` / `category` | **Semantic Difference** | CSV uses `document_type` for specific types (`Passport`, `Driving Licence`, `PUC Certificate`, etc.); SQL separates `document_name` and `category` (`Identity`, `Travel`, `Vehicle`, `Insurance`, `Academic`, `Other`). |
| 37 | `document_issue_date` | `documents` | `issue_date` | **Naming Match** | Both `DATE`. |
| 38 | `document_expiry_date` | `documents` | `expiry_date` | **Naming Match** | Both `DATE`. |
| 39 | `document_status` | — | *None* | **Derived (Not Stored in SQL)** | Computed dynamically in JS (`getExpiryBadge()`). |
| 40 | `days_to_document_expiry` | — | *None* | **Derived (Not Stored in SQL)** | Computed dynamically in JS (`daysFromToday()`). |

---

## 3. SQL Schema Attributes Absent from the CSV Dataset

The existing PostgreSQL schema contains application-level attributes and tables not present in `lifedesk_dataset.csv`:
- **`auth.users` & `profiles`:** `email`, `created_at`, `updated_at` (`handle_new_user()` trigger).
- **`expenses`:** `type` (`'Expense' | 'Income'`—the CSV only models expenses; income is a user-level `monthly_income_inr` column).
- **`assets`:** `notes`.
- **`documents`:** `notes`, plus `file_path`, `file_name`, `file_type` (used by `src/js/modules/documents.js` for Supabase Storage attachments, though omitted from `sql/` DDL).
- **`bills`:** `bill_name`, `category`, `notes` (CSV embeds bill status/due_date directly on expense rows without a separate `bill_name`).
- **`reminders`:** `title`, `notes`.
- **`maintenance`:** `maintenance_id`, `description` (independent of `expenses.note`), `cost` (in CSV, maintenance costs are recorded as `expenses` rows with `category = 'Maintenance'`).
- **System / Security Metadata:** `created_at TIMESTAMPTZ` on all tables, RLS policies (`auth.uid() = user_id`), and `11` performance indexes.

---

## 4. Key Takeaways for Phase 2–4 (MySQL Academic Design)

1. **Preserve Complete CSV Data:** Attributes present in the CSV but missing in PostgreSQL (`age_group`, `city`, `occupation`, `monthly_income_inr`, `merchant`, `is_recurring`, `need_type`, `asset_condition`, `warranty_period_months`, plus asset linking on expenses) **must** be accommodated in the Phase 2–4 MySQL design so the full `1,100`-row dataset can be inserted losslessly.
2. **Avoid Storing Stale Derived Columns as Base Data:** `month`, `weekday`, `fiscal_quarter`, `income_spent_pct`, `days_to_due`, `warranty_status`, `days_to_warranty_expiry`, `document_status`, and `days_to_document_expiry` are derived attributes. In Phase 3/4, they should be excluded from base normalized tables (or exposed via SQL `VIEW`s / generated columns).
3. **Separate Lookup/Independent Entities Cleanly:** `category → need_type, is_recurring` and `reference_asset → asset_category` reveal clear transitive dependencies that will guide 3NF/BCNF decomposition in Phase 3.
