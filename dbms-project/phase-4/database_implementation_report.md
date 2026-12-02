# Phase 4 – MySQL Database Implementation Report
## LifeDesk – Your Personal Management System

**Course:** Database Management Systems (`SC2110`)  
**Phase:** Phase 4 — Database Implementation using MySQL  
**Database Name:** `lifedesk_db`  
**Target RDBMS & Storage Engine:** MySQL Community Server `8.0.46` (`InnoDB`, `utf8mb4` / `utf8mb4_unicode_ci`)  
**Schema Blueprint:** Finalized Phase 3 BCNF Normalized Relational Schema (`7` Relations)  
**Source Dataset:** `public/data/lifedesk_dataset.csv` (`1,100` records, `40` attributes)  

---

## 1. Introduction & Project Continuity

**LifeDesk – Your Personal Management System** helps individuals track daily expenses, categorize recurring vs. non-recurring spending, manage personal assets and warranties, monitor government/personal documents, and track payment reminders.

Across the four-phase DBMS lifecycle, the design progressed systematically from a denormalized flat dataset to a production-grade relational database:

* **Phase 1 (Dataset Analysis):** Audited `public/data/lifedesk_dataset.csv` (`1,100` rows, `40` columns), discovered `9` formula/calendar-derived snapshot attributes, identified repeating entity groups (`25` users, `15` expense categories, `6` asset types, `95` unique user-owned assets, `125` unique documents, `1,100` expenses, `1,100` reminders), and documented functional dependencies (`FD1`–`FD12`).
* **Phase 2 (ER Modeling):** Designed the conceptual Entity-Relationship model with exact cardinality constraints, weak/strong entity distinctions, nullable optional asset links (`0..1`), and exclusion of unpopulated future modules (`BILL`, `MAINTENANCE`).
* **Phase 3 (Normalization):** Proved lossless-join, dependency-preserving decomposition from UNF through `1NF`, `2NF`, `3NF`, and **Boyce-Codd Normal Form (`BCNF`)**, yielding **`7` normalized base relations**.
* **Phase 4 (MySQL Implementation — This Report):** Converts the finalized Phase 3 BCNF schema into executable MySQL `8.0+` DDL (`schema.sql`), migrates all `1,100` records losslessly (`import_dataset.py` -> `data.sql`), replaces derived CSV snapshots with `6` live SQL views (`views.sql`), validates analytical & operational capabilities across `32` SQL queries (`queries.sql`), proves ACID reliability (`transactions.sql`), and documents full execution validation (`database_validation_report.md`).

---

## 2. Implementation Objectives

1. Enforce **Boyce-Codd Normal Form (`BCNF`)** physically using **MySQL `8.0.46`** and the **`InnoDB`** transactional storage engine.
2. Guarantee **Entity, Domain, and Referential Integrity** using explicit named constraints (`7` Primary Keys, `7` Foreign Keys, `2` Unique Keys, `15` `CHECK` constraints, and deliberate `ON DELETE` / `ON UPDATE` rules).
3. Eliminate redundant flat-CSV duplication (such as the `95` assets repeated across `322` asset-linked expense rows) and omit all `9` derived snapshot columns from physical storage.
4. Preserve **all `1,100` source transactions** without record loss while mapping sentinel values (`'General'` -> `NULL`) cleanly.
5. Accelerate common join, filter, and dashboard access patterns using **`16` explicit B-Tree secondary indexes**.
6. Dynamically reconstruct analytical metrics via **`6` SQL views** (`vw_user_expenses`, `vw_category_spending`, `vw_asset_details`, `vw_expiring_documents`, `vw_pending_reminders`, `vw_user_financial_summary`).
7. Prove **ACID compliance** (`ROLLBACK`, `SAVEPOINT`, `ROLLBACK TO SAVEPOINT`, `COMMIT`) and analyze execution plans with `EXPLAIN`.

---

## 3. MySQL Environment & Physical Configuration

All DDL, DML, views, queries, transactions, and negative constraint tests were executed on:

| Property | Verified Setting / Version |
| :--- | :--- |
| **Server Version** | MySQL Community Server `8.0.46` (`Win64 on x86_64`) |
| **Storage Engine** | `InnoDB` (verified via `INFORMATION_SCHEMA.TABLES` across all 7 base tables) |
| **Character Set & Collation** | `utf8mb4` / `utf8mb4_unicode_ci` |
| **SQL Mode** | Standard strict enforcement supporting MySQL 8.0.16+ active `CHECK` constraints |
| **Currency Precision** | `DECIMAL(12,2)` for all INR monetary attributes (`monthly_income_inr`, `asset_purchase_price_inr`, `amount_inr`) to avoid IEEE-754 floating-point rounding drift |
| **Reserved Word Safety** | Conceptual entity `USER` mapped cleanly to table `users` |

---

## 4. Database Architecture & Table Descriptions

`lifedesk_db` separates stable dimension/master entities, lookup taxonomies, and high-volume transactional/child entities:

```text
  users (25) ──┬──< assets (95) >── asset_types (6)
               │         │
               │         │ (nullable 0..N, ON DELETE SET NULL)
               │         ▼
               ├──< expenses (1,100) >── expense_categories (15)
               │         │
               │         │ (1:1 / 1:0..1, ON DELETE CASCADE)
               │         ▼
               │    reminders (1,100)
               │
               └──< documents (125)
```

### Summary of Implemented Tables (`schema.sql`)

| # | Table Name | Role | Primary Key | Foreign Keys | Migrated Rows |
| :---: | :--- | :--- | :--- | :--- | :---: |
| **1** | `users` | Master user profile & monthly income | `user_id` (`VARCHAR(20)`) | None | `25` |
| **2** | `expense_categories` | Normalized category taxonomy & 50/30/20 `need_type` | `category_id` (`INT AUTO_INCREMENT`) | None | `15` |
| **3** | `asset_types` | Normalized asset taxonomy (`reference_asset` -> `asset_category`) | `asset_type_id` (`INT AUTO_INCREMENT`) | None | `6` |
| **4** | `assets` | User-owned durable assets, condition, service & warranty dates | `asset_id` (`INT AUTO_INCREMENT`) | `user_id` -> `users`, `asset_type_id` -> `asset_types` | `95` |
| **5** | `documents` | User identity/compliance document validity tracking | `document_id` (`INT AUTO_INCREMENT`) | `user_id` -> `users` | `125` |
| **6** | `expenses` | Core daily expense ledger & billing status | `record_id` (`VARCHAR(20)`) | `user_id` -> `users`, `category_id` -> `expense_categories`, `asset_id` -> `assets` (Nullable) | `1,100` |
| **7** | `reminders` | Actionable alert state & priority linked to an expense | `reminder_id` (`INT AUTO_INCREMENT`) | `record_id` -> `expenses` | `1,100` |

### Detailed Column Structure

1. **`users`**: `user_id` (`VARCHAR(20)` PK), `user_name` (`VARCHAR(100)` `NOT NULL`), `age_group` (`VARCHAR(20)`), `city` (`VARCHAR(50)`), `occupation` (`VARCHAR(30)`), `monthly_income_inr` (`DECIMAL(12,2)`).
2. **`expense_categories`**: `category_id` (`INT AUTO_INCREMENT` PK), `category_name` (`VARCHAR(50)` `UNIQUE`), `need_type` (`VARCHAR(20)`), `is_recurring` (`BOOLEAN DEFAULT FALSE`).
3. **`asset_types`**: `asset_type_id` (`INT AUTO_INCREMENT` PK), `reference_asset` (`VARCHAR(50)` `UNIQUE`), `asset_category` (`VARCHAR(30)`).
4. **`assets`**: `asset_id` (`INT AUTO_INCREMENT` PK), `user_id` (`FK`), `asset_type_id` (`FK`), `asset_purchase_date` (`DATE`), `asset_purchase_price_inr` (`DECIMAL(12,2) DEFAULT 0.00`), `asset_condition` (`VARCHAR(20)`), `last_service_date` (`DATE NULL`), `warranty_period_months` (`SMALLINT`), `warranty_end_date` (`DATE`).
5. **`documents`**: `document_id` (`INT AUTO_INCREMENT` PK), `user_id` (`FK`), `document_type` (`VARCHAR(50)`), `document_issue_date` (`DATE`), `document_expiry_date` (`DATE`).
6. **`expenses`**: `record_id` (`VARCHAR(20)` PK), `user_id` (`FK`), `category_id` (`FK`), `asset_id` (`INT NULL FK`), `expense_date` (`DATE`), `description` (`VARCHAR(255) NULL`), `merchant` (`VARCHAR(150) NULL`), `amount_inr` (`DECIMAL(12,2)`), `payment_mode` (`VARCHAR(30) NULL`), `due_date` (`DATE`), `payment_status` (`VARCHAR(20) DEFAULT 'Paid'`).
7. **`reminders`**: `reminder_id` (`INT AUTO_INCREMENT` PK), `record_id` (`FK`), `reminder_priority` (`VARCHAR(20) DEFAULT 'Medium'`), `reminder_status` (`VARCHAR(20) DEFAULT 'Open'`).

---

## 5. Constraints & Referential Integrity Actions

`schema.sql` implements **`31` explicit named constraints**: `7` Primary Keys, `7` Foreign Keys, `2` Unique Keys, and `15` `CHECK` constraints.

### Foreign Key Referential Actions (`7` Relationships)

| Constraint Name | Child Table (`FK`) | Parent Table (`PK`) | `ON DELETE` | `ON UPDATE` | Architectural Rationale |
| :--- | :--- | :--- | :---: | :---: | :--- |
| `fk_assets_user` | `assets(user_id)` | `users(user_id)` | `RESTRICT` | `CASCADE` | Prevents accidental erasure of users who own tracked assets |
| `fk_assets_type` | `assets(asset_type_id)` | `asset_types(asset_type_id)` | `RESTRICT` | `CASCADE` | Protects referenced asset catalog categories from deletion |
| `fk_documents_user` | `documents(user_id)` | `users(user_id)` | `CASCADE` | `CASCADE` | Personal documents have no independent financial existence without owner |
| `fk_expenses_user` | `expenses(user_id)` | `users(user_id)` | `RESTRICT` | `CASCADE` | Preserves immutable financial ledger history when transactions exist |
| `fk_expenses_category` | `expenses(category_id)` | `expense_categories(category_id)` | `RESTRICT` | `CASCADE` | Prevents deleting an active spending category |
| `fk_expenses_asset` | `expenses(asset_id)` | `assets(asset_id)` | `SET NULL` | `CASCADE` | If an asset is disposed/deleted, historical expense amounts remain intact as unlinked (`NULL`) expenses |
| `fk_reminders_expense` | `reminders(record_id)` | `expenses(record_id)` | `CASCADE` | `CASCADE` | A reminder is existence-dependent on its parent expense (`record_id`) |

### `CHECK` & `UNIQUE` Constraints Summary (`2` UQ + `15` CHECK)

* **Unique Constraints:** `uq_expense_categories_name` (`expense_categories.category_name`), `uq_asset_types_ref` (`asset_types.reference_asset`).
* **Domain Value Checks:**
  * `chk_users_age_group`: `age_group IN ('18-24', '25-34', '35-44', '45-54', '55+')`
  * `chk_expense_categories_need`: `need_type IN ('Essential', 'Non-Essential')`
  * `chk_assets_condition`: `asset_condition IN ('Excellent', 'Good', 'Fair', 'Needs Repair')`
  * `chk_expenses_payment_mode`: `payment_mode IS NULL OR payment_mode IN ('UPI', 'Credit Card', 'Debit Card', 'Net Banking', 'Cash')`
  * `chk_expenses_payment_status`: `payment_status IN ('Paid', 'Pending', 'Overdue')`
  * `chk_reminders_priority`: `reminder_priority IN ('Low', 'Medium', 'High')`
  * `chk_reminders_status`: `reminder_status IN ('Completed', 'Open', 'Overdue')`
* **Numeric & Temporal Integrity Checks:**
  * `chk_users_income_pos` (`monthly_income_inr > 0`), `chk_expenses_amount_pos` (`amount_inr > 0`), `chk_assets_price_nonneg` (`asset_purchase_price_inr >= 0`), `chk_assets_warranty_months` (`warranty_period_months > 0`)
  * `chk_assets_warranty_dates` (`warranty_end_date >= asset_purchase_date`), `chk_assets_service_date` (`last_service_date IS NULL OR last_service_date >= asset_purchase_date`), `chk_documents_dates` (`document_expiry_date > document_issue_date`), `chk_expenses_due_date` (`due_date >= expense_date`).

---

## 6. Data Migration Process (`import_dataset.py` -> `data.sql`)

To migrate `public/data/lifedesk_dataset.csv` (`1,100` rows x `40` columns) cleanly into the `7`-table BCNF schema without manual copy-paste errors, `import_dataset.py` executes deterministic ETL transformation in dependency order:

1. **Deduplicate Parent & Lookup Entities:** Extracts unique `users` (`25`), `expense_categories` (`15`), `asset_types` (`6`, skipping sentinel `'General'`), `assets` (`95`, keyed cleanly by `(user_id, reference_asset)` to eliminate repeat-row inflation), and `documents` (`125`, keyed by `(user_id, document_type)`).
2. **Assign Deterministic Surrogate IDs:** Maps natural lookup keys (`category_name`, `reference_asset`, asset tuple, document tuple) to explicit sequential surrogate keys (`1..N`) so `data.sql` can load foreign keys deterministically without brittle subqueries.
3. **Clean Sentinel & Missing Values:** Converts CSV `'General'` -> `NULL` in `expenses.asset_id` (`778` rows `NULL`, `322` rows linked to valid `asset_id`), and converts blank optional strings in `description` (`34`), `merchant` (`15`), and `payment_mode` (`27`) to SQL `NULL`.
4. **Discard Derived Columns:** Drops all `9` derived snapshot attributes (`month`, `weekday`, `fiscal_quarter`, `income_spent_pct`, `days_to_due`, `days_to_warranty_expiry`, `warranty_status`, `days_to_document_expiry`, `document_status`) during base-table loading.
5. **Wrap in Transaction:** Wraps all `INSERT` statements in `START TRANSACTION; ... COMMIT;` inside `data.sql`.
6. **Zero Dropped Rows Verified:** Python script output confirmed `source_rows: 1100`, `skipped: []`, and `total_spend_inr = ₹2,540,288.79`.

---

## 7. SQL Queries & Analytical Insights (`queries.sql`)

`queries.sql` implements **`32` SQL queries** grouped cleanly into Sections A–F plus an `EXPLAIN` plan audit:

* **Section A (`Q1`–`Q6`) — Basic `SELECT` Queries:** Base table retrieval (`users`, first 20 `expenses`, `assets`, `documents`), high-value transactions (`> ₹10,000`), and non-`Paid` items (`Pending`/`Overdue`).
* **Section B (`Q7`–`Q11`) — Filtering, Ordering & `DISTINCT`:** `'Rent'` category filter, Q1 2026 range filter (`2026-01-01` to `2026-03-31`), `DISTINCT payment_mode`, top `10` largest expenses (led by `E0348 Hostel/PG fees` at `₹21,950.00`), and top `15` assets (led by `asset_id=66 Car` at `₹1,798,400.00`).
* **Section C (`Q12`–`Q16`) — Aggregates:** Overall spend (`₹2,540,288.79`, avg `₹2,309.35`, min `₹106.41`, max `₹21,950.00`), true unique asset portfolio (`95` assets totaling `₹18,783,700.00`), asset-linked vs. general expenses (`322` vs. `778`), category counts (`Groceries: 186`, `Dining Out: 122`, `Transport: 105`, etc.), and per-user totals across all `25` users.
* **Section D (`Q17`–`Q20`) — `GROUP BY` & `HAVING`:** `7` categories exceeding `₹150,000` (led by `Groceries: ₹483,554.50` and `Rent: ₹375,200.00`), 13-month chronological cashflow (`2025-10` to `2026-10`), `9` users spending above `₹110,000`, and payment-mode volume (`UPI: 492 tx / ₹1,058,865.30`, `Cash: 164 / ₹404,491.38`, `Credit Card: 164 / ₹352,987.63`, `Debit Card: 132 / ₹279,054.88`, `Net Banking: 121 / ₹388,627.14`, `Unspecified (NULL): 27 / ₹56,262.46`).
* **Section E (`Q21`–`Q26`) — Multi-Table Joins:** `INNER JOIN` views across `expenses`, `users`, `expense_categories`, `assets`, `asset_types`, `documents`; `LEFT JOIN` to retain unlinked general expenses; `RIGHT JOIN` pattern identifying zero-expense assets.
* **Section F (`Q27`–`Q32`) — Advanced SQL:** Correlated subquery (expenses above owner average), `EXISTS` (`Overdue` bill holders), `IN` + `CASE` 50/30/20 spending split (**`Essential`: `789` tx, `₹1,967,344.38` (`77.45%`)** vs. **`Non-Essential`: `311` tx, `₹572,944.41` (`22.55%`)**), CTE + `RANK()` / `DENSE_RANK()` leaderboard (`#1 U011 Kavita Rao ₹141,050.55`, `#2 U001 Rahul Sharma ₹140,184.69`), `SUM() OVER (PARTITION BY ...)` top-2 per category, view queries, and `EXPLAIN`.

---

## 8. Dynamic Database Views (`views.sql`)

To ensure derived temporal and financial attributes never go stale in normalized tables, `views.sql` exposes **`6` views**:

| View Name | Base Tables Joined | Key Derived / Computed Columns | Verified Output Count |
| :--- | :--- | :--- | :---: |
| `vw_user_expenses` | `expenses`, `users`, `expense_categories`, `assets` (LEFT), `asset_types` (LEFT) | `expense_month`, `weekday`, `fiscal_quarter` (`FY..-.. Q#`), `income_spent_pct`, `days_to_due`, `linked_asset_name` | `1,100` |
| `vw_category_spending` | `expense_categories`, `expenses` (LEFT) | `transaction_count`, `total_spent_inr`, `avg_amount_inr`, `min_amount_inr`, `max_amount_inr` | `15` |
| `vw_asset_details` | `assets`, `users`, `asset_types` | `days_to_warranty_expiry`, `live_warranty_status` (`Expired` / `Expiring Soon` `<=30d` / `Active`) | `95` |
| `vw_expiring_documents` | `documents`, `users` | `days_to_document_expiry`, `live_document_status` (`Expired` / `Expiring Soon` `<=90d` / `Active`) | `125` |
| `vw_pending_reminders` | `reminders`, `expenses`, `users`, `expense_categories` | Actionable non-completed queue (`reminder_status <> 'Completed'`) | `32` |
| `vw_user_financial_summary` | `users` + correlated subqueries | `expense_count`, `total_spent_inr`, `asset_count`, `total_asset_value_inr`, `document_count` (zero fan-out) | `25` |

---

## 9. Transaction Management & ACID Guarantees (`transactions.sql`)

Because LifeDesk modifies coupled records across `expenses` and `reminders`, `transactions.sql` proves `InnoDB` ACID compliance:

* **Atomicity (`START TRANSACTION` + `ROLLBACK`):** Demo 1 inserts expense `E9001` (`₹1,500.00`) and calls `ROLLBACK`, reverting row count strictly from `1,101` back to `1,100`.
* **Partial Recovery (`SAVEPOINT` + `ROLLBACK TO SAVEPOINT` + `COMMIT`):** Demo 2 inserts pending expense `E9002` (`₹999.00`) and linked reminder, settles both (`Paid` / `Completed`), creates `SAVEPOINT sp_after_settlement`, applies an erroneous `amount_inr = 99999.00` update, rolls back strictly to `sp_after_settlement` (restoring `999.00`), commits the valid settlement, and then cleans up `E9002` cleanly in a follow-up delete transaction (`ON DELETE CASCADE` removes the child reminder automatically, returning both tables to `1,100`).
* **Consistency & Isolation:** Every `CHECK`, `NOT NULL`, `UNIQUE`, and `FK` invariant is validated before commit under InnoDB MVCC (`REPEATABLE READ` default).

---

## 10. Indexing Strategy & `EXPLAIN` Performance Check

Besides primary-key clustered indexes (`7`) and unique indexes (`2`), `schema.sql` defines **`16` explicit B-Tree secondary indexes** covering foreign keys, date-range queries, warranty/expiry alerts, and reminder work queues:

* **`users`:** `idx_users_city`, `idx_users_occupation`
* **`assets`:** `idx_assets_user_id`, `idx_assets_type_id`, `idx_assets_warranty_end`
* **`documents`:** `idx_documents_user_id`, `idx_documents_expiry`, `idx_documents_type`
* **`expenses`:** `idx_expenses_user_id`, `idx_expenses_category_id`, `idx_expenses_asset_id`, `idx_expenses_date`, `idx_expenses_status`, composite `idx_expenses_user_date (user_id, expense_date)`
* **`reminders`:** `idx_reminders_record_id`, composite `idx_reminders_status_priority (reminder_status, reminder_priority)`

Running `EXPLAIN` on user-scoped chronological expense filtering (`WHERE user_id = 'U001' AND expense_date >= '2026-01-01'`) confirmed `type = ref`, `key = idx_expenses_user_id` (`key_len = 82`, `ref = const`), scanning `57` candidate rows (`filtered = 47.18%`) rather than scanning all `1,100` rows.

---

## 11. Validation & Negative Testing Highlights

Full test transcripts are recorded in `database_validation_report.md`. Summary of observed results:

* **7 / 7 Negative Constraint Tests Rejected Cleanly:** Duplicate PK (`ERROR 1062`), orphan FK (`ERROR 1452`), duplicate category `UNIQUE` (`ERROR 1062`), `NULL` `user_name` (`ERROR 1048`), negative `amount_inr` (`ERROR 3819` on `chk_expenses_amount_pos`), invalid document date order (`ERROR 3819` on `chk_documents_dates`), and parent delete blocked by `ON DELETE RESTRICT` (`ERROR 1451` on `fk_assets_user`).
* **100% Row & Sum Fidelity:** `users = 25`, `expense_categories = 15`, `asset_types = 6`, `assets = 95`, `documents = 125`, `expenses = 1,100`, `reminders = 1,100`; `SUM(amount_inr) = ₹2,540,288.79`; `SUM(asset_purchase_price_inr) = ₹18,783,700.00`.

---

## 12. Optional Application Integration Note (Academic MySQL vs. Existing Supabase PostgreSQL)

The live LifeDesk frontend (`src/js/`) currently connects to **Supabase (`PostgreSQL`)**, whose production DDL lives in `sql/database_schema.sql` and `sql/schema.sql`. In accordance with project scope, none of the production frontend or Supabase files were altered. Key structural contrasts documented for future full-stack unification include:

| Aspect | Academic MySQL (`lifedesk_db`, Phase 4) | Existing Supabase PostgreSQL App (`sql/`) |
| :--- | :--- | :--- |
| **Normal Form Target** | Strict `BCNF` across `7` normalized tables | Operational schema using text labels + Auth `UUID` foreign keys |
| **User Authentication** | Domain table `users(user_id VARCHAR(20))` | Supabase `auth.users` (`UUID`) -> `profiles` via `handle_new_user()` trigger + Row-Level Security (RLS) |
| **Normalized Lookup Tables** | Dedicated `expense_categories` & `asset_types` tables eliminating transitive FDs | Text columns directly on `expenses` & `assets` |
| **Derived / App Modules** | `bills` and `maintenance` excluded (not present in CSV); reminders coupled cleanly to `expenses.record_id` | Separate `bills` & `maintenance` tables active in UI (`src/js/modules/bills.js`, `maintenance.js`) |
| **Live Views** | `6` computed views replace CSV derived columns | Client-side JavaScript aggregation & Chart.js rendering |

If the academic MySQL backend is later wired to a Node.js/Express or FastAPI service layer, the API can bind `users.user_id` to JWT claims and query `vw_user_expenses`, `vw_user_financial_summary`, and `vw_pending_reminders` directly with zero client-side duplication logic.

---

## 13. Conclusion

Phase 4 successfully translates the finalized Phase 3 BCNF conceptual/logical design of **LifeDesk – Your Personal Management System** into a verified, constraint-enforced **MySQL 8.0.46 (`InnoDB`)** relational database. Every normalization guarantee proved theoretically in Phase 3—elimination of update anomalies, prevention of asset portfolio inflation, removal of derived snapshot columns, strict `CHECK`/FK validation, and ACID transaction safety—has been empirically demonstrated and validated against all `1,100` dataset records.
