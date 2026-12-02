# LifeDesk – Database Validation Report (Phase 4)

**Project:** LifeDesk – Your Personal Management System  
**Course:** Database Management Systems (SC2110) — Phase 4: MySQL Implementation  
**Database Name:** `lifedesk_db`  
**Engine Tested:** MySQL Community Server `8.0.46` (`InnoDB`, `utf8mb4` / `utf8mb4_unicode_ci`)  
**Source Dataset:** `public/data/lifedesk_dataset.csv` (`1,100` rows, `40` columns)  

---

## 1. Execution Environment & Scope

All SQL deliverables (`schema.sql`, `data.sql`, `views.sql`, `queries.sql`, `transactions.sql`) and automated negative constraint tests were executed directly against an isolated **MySQL 8.0.46** (`Win64 on x86_64`) server instance initialized in `InnoDB` mode with strict SQL constraints enforced.

* **Server Binary:** `mysqld.exe Ver 8.0.46 for Win64 on x86_64`
* **Client Binary:** `mysql.exe Ver 8.0.46`
* **Storage Engine Check (`INFORMATION_SCHEMA.TABLES`):**
  * All **7 base tables** (`users`, `expense_categories`, `asset_types`, `assets`, `documents`, `expenses`, `reminders`) verified `ENGINE = InnoDB`.
  * All **6 views** (`vw_user_expenses`, `vw_category_spending`, `vw_asset_details`, `vw_expiring_documents`, `vw_pending_reminders`, `vw_user_financial_summary`) verified `ENGINE = NULL` (`VIEW`).

---

## 2. Script Execution Summary

| Script / Step | Result | Exit Code | Notes |
| :--- | :---: | :---: | :--- |
| `schema.sql` | **PASS** | `0` | Created `lifedesk_db`, 7 tables, 7 PKs, 7 FKs, 2 UQs, 15 CHECKs, 16 secondary indexes |
| `import_dataset.py` | **PASS** | `0` | Parsed 1,100 CSV rows cleanly; `skipped: []` (0 dropped rows) |
| `data.sql` | **PASS** | `0` | Loaded all normalized parent, lookup, and child rows deterministically |
| `views.sql` | **PASS** | `0` | Created all 6 dynamic views replacing the 9 excluded derived CSV columns |
| `queries.sql` | **PASS** | `0` | Executed all 32 queries (Sections A–F) + `EXPLAIN` plan check cleanly |
| `transactions.sql` | **PASS** | `0` | Demonstrated `START TRANSACTION`, `ROLLBACK`, `SAVEPOINT`, `ROLLBACK TO SAVEPOINT`, and `COMMIT` cleanly |
| Negative Constraint Tests (7 cases) | **PASS** | `1` *(expected rejection)* | All 7 intentional invalid operations rejected with exact SQLSTATE/MySQL error codes |

---

## 3. Data Migration & Row-Count Reconciliation (`CSV` vs `lifedesk_db`)

`import_dataset.py` reads `public/data/lifedesk_dataset.csv` (`1,100` rows) and emits idempotent, dependency-ordered `INSERT` batches into `data.sql` wrapped inside an explicit transaction. Every entity group matches the expected counts derived in Phases 1–3:

| Target Table | Expected Count (Phases 1–3) | Observed `COUNT(*)` in MySQL 8.0.46 | Match Status |
| :--- | :---: | :---: | :---: |
| `users` | `25` | **`25`** | **PASS** |
| `expense_categories` | `15` | **`15`** | **PASS** |
| `asset_types` | `6` | **`6`** | **PASS** |
| `assets` | `95` | **`95`** | **PASS** |
| `documents` | `125` | **`125`** | **PASS** |
| `expenses` | `1,100` | **`1,100`** | **PASS** |
| `reminders` | `1,100` | **`1,100`** | **PASS** |

### Aggregate Monetary & Asset Portfolio Reconciliation

| Metric | Observed MySQL Result | Interpretation |
| :--- | :---: | :--- |
| Total Expense Transactions (`COUNT(*)`) | `1,100` | Zero records lost during normalization |
| Total Expense Spend (`SUM(amount_inr)`) | `₹2,540,288.79` | Exact match to source CSV total |
| Average / Min / Max Expense | `₹2,309.35` / `₹106.41` / `₹21,950.00` | Matches EDA distribution |
| True Unique Asset Portfolio (`COUNT(*)`, `SUM(asset_purchase_price_inr)`) | `95` assets / `₹18,783,700.00` | Eliminates the flat-CSV asset inflation anomaly |
| Asset Average / Min / Max Price | `₹197,723.16` / `₹1,700.00` / `₹1,798,400.00` | Computed without join fan-out duplication |

---

## 4. NULL Value & Sentinel Normalization Validation

During migration, the CSV sentinel string `'General'` in `reference_asset` was mapped cleanly to SQL `NULL` in `expenses.asset_id`, and empty strings in optional columns were preserved as SQL `NULL` rather than empty strings:

| Column Checked | Observed `NULL` Count | Non-NULL Count | Semantic Explanation |
| :--- | :---: | :---: | :--- |
| `expenses.asset_id` | **`778`** | `322` | `778` general expenses mapped from CSV `'General'` -> `NULL`; `322` linked to assets |
| `expenses.description` | **`34`** | `1,066` | Optional expense note omitted in source rows |
| `expenses.merchant` | **`15`** | `1,085` | Optional payee/merchant omitted in source rows |
| `expenses.payment_mode` | **`27`** | `1,073` | Unspecified payment modes (`₹56,262.46`) stored as `NULL` instead of invalid enum labels |

---

## 5. View Validation Results

Every view in `views.sql` executed cleanly and returned exact row counts matching its normalized driving relation:

| View Name | Observed Row Count | Verified Function |
| :--- | :---: | :--- |
| `vw_user_expenses` | `1,100` | Reconstructs flat-CSV analytics dynamically (`expense_month`, `weekday`, `fiscal_quarter`, `income_spent_pct`, `days_to_due`, `linked_asset_name`) |
| `vw_category_spending` | `15` | Aggregates transaction count, sum, avg, min, max across all 15 categories |
| `vw_asset_details` | `95` | Joins `assets` -> `users` & `asset_types`, computes `days_to_warranty_expiry` & `live_warranty_status` |
| `vw_expiring_documents` | `125` | Joins `documents` -> `users`, computes `days_to_document_expiry` & `live_document_status` (`<= 90` days threshold) |
| `vw_pending_reminders` | `32` | Filters non-completed reminders (`24` Open/Pending + `8` Overdue = `32`) |
| `vw_user_financial_summary` | `25` | Correlated subqueries avoiding many-to-many join fan-out across `expenses`, `assets`, and `documents` |

---

## 6. Constraint Enforcement & Negative Testing

Seven adversarial DML statements were executed directly against `lifedesk_db` to prove that MySQL 8.0.46 actively enforces Primary Key, Foreign Key, Unique Key, `NOT NULL`, `CHECK`, and `ON DELETE RESTRICT` rules at the storage engine layer:

| Test # | Constraint Category | Adversarial Operation Tested | Observed Result & Exact Error Code |
| :---: | :--- | :--- | :--- |
| **1** | Primary Key (`pk_users`) | `INSERT INTO users` with duplicate `user_id = 'U001'` | **Rejected (`exit=1`)** — `ERROR 1062 (23000): Duplicate entry 'U001' for key 'users.PRIMARY'` |
| **2** | Foreign Key (`fk_expenses_user`) | `INSERT INTO expenses` referencing non-existent `user_id = 'U999'` | **Rejected (`exit=1`)** — `ERROR 1452 (23000): Cannot add or update a child row: a foreign key constraint fails (\`lifedesk_db\`.\`expenses\`, CONSTRAINT \`fk_expenses_user\` ...)` |
| **3** | Unique Key (`uq_expense_categories_name`) | `INSERT INTO expense_categories` with duplicate `category_name = 'Rent'` | **Rejected (`exit=1`)** — `ERROR 1062 (23000): Duplicate entry 'Rent' for key 'expense_categories.uq_expense_categories_name'` |
| **4** | `NOT NULL` (`users.user_name`) | `INSERT INTO users` passing `NULL` into `user_name` | **Rejected (`exit=1`)** — `ERROR 1048 (23000): Column 'user_name' cannot be null` |
| **5** | Domain `CHECK` (`chk_expenses_amount_pos`) | `INSERT INTO expenses` with negative `amount_inr = -500.00` | **Rejected (`exit=1`)** — `ERROR 3819 (HY000): Check constraint 'chk_expenses_amount_pos' is violated.` |
| **6** | Date `CHECK` (`chk_documents_dates`) | `INSERT INTO documents` with `document_expiry_date <= document_issue_date` | **Rejected (`exit=1`)** — `ERROR 3819 (HY000): Check constraint 'chk_documents_dates' is violated.` |
| **7** | Referential Action (`ON DELETE RESTRICT`) | `DELETE FROM users WHERE user_id = 'U001'` while child records exist | **Rejected (`exit=1`)** — `ERROR 1451 (23000): Cannot delete or update a parent row: a foreign key constraint fails (\`lifedesk_db\`.\`assets\`, CONSTRAINT \`fk_assets_user\` ...)` |

---

## 7. Transaction & ACID Validation (`transactions.sql`)

`transactions.sql` verified atomic multi-table operations (`expenses` + linked `reminders`) under InnoDB and restored the dataset cleanly afterward:

1. **Rollback Verification (Demo 1 — `E9001`):**
   * `count_before_demo1 = 1100`
   * Inserted expense `E9001` (`₹1,500.00`, `Paid`), executed `ROLLBACK` -> `count_after_demo1_rollback = 1100` (atomicity proven).
2. **Savepoint & Commit Verification (Demo 2 — `E9002`):**
   * Inserted `E9002` (`₹999.00`, `Pending`) + linked `Open` reminder, updated both to `Paid` / `Completed`, created `SAVEPOINT sp_after_settlement`.
   * Applied erroneous update `amount_inr = 99999.00`, executed `ROLLBACK TO SAVEPOINT sp_after_settlement` -> cleanly reverted `amount_inr` back to `999.00` without losing the earlier settlement updates.
   * Executed `COMMIT` -> verified `999.00 / Paid / Completed` persisted.
   * Executed cleanup transaction deleting `E9002` (cascading cleanly to `reminders` via `ON DELETE CASCADE`) -> `final_expenses_count = 1100`, `final_reminders_count = 1100`.

---

## 8. Query Plan & Index Validation (`EXPLAIN`)

`EXPLAIN` analysis on `SELECT record_id, expense_date, description, amount_inr FROM expenses WHERE user_id = 'U001' AND expense_date >= '2026-01-01'` confirmed active B-Tree index utilization:

* **Access Type:** `ref`
* **Selected Key:** `idx_expenses_user_id` (`key_len = 82`, `ref = const`)
* **Possible Keys:** `idx_expenses_user_id`, `idx_expenses_date`, `idx_expenses_user_date`
* **Estimated Rows Examined:** `57` rows out of `1,100` (`filtered = 47.18%`, `Extra = Using where`) — avoiding a full-table scan.

---

## 9. Overall Validation Verdict

All Phase 4 deliverables passed end-to-end validation against MySQL 8.0.46 with **0 dropped rows**, **0 schema errors**, **7/7 expected constraint rejections**, **32/32 analytical & operational queries verified**, and **exact restoration of the 1,100-row baseline state** after transaction testing.
