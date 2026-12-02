# LifeDesk – Phase 4: MySQL Database Implementation

This folder contains the complete **Phase 4: MySQL Database Implementation** deliverables for the B.Tech CSE DBMS Integrated Project **"LifeDesk – Your Personal Management System"** (`SC2110`).

All tables, columns, keys, constraints, and relationships strictly implement the finalized **Phase 3 BCNF Normalized Relational Schema** (`7` relations in `lifedesk_db`).

---

## Folder Contents

| File | Description |
| :--- | :--- |
| [`schema.sql`](./schema.sql) | DDL script creating `lifedesk_db` (`InnoDB`, `utf8mb4`), all `7` BCNF tables, `7` PKs, `7` FKs, `2` UQs, `15` `CHECK` constraints, and `16` secondary indexes |
| [`import_dataset.py`](./import_dataset.py) | Deterministic Python generator that reads `../../public/data/lifedesk_dataset.csv` (`1,100` rows) and produces normalized `data.sql` |
| [`data.sql`](./data.sql) | Transaction-wrapped DML dataset script loading `25` users, `15` categories, `6` asset types, `95` assets, `125` documents, `1,100` expenses, and `1,100` reminders |
| [`views.sql`](./views.sql) | Defines `6` dynamic SQL views replacing the `9` excluded derived snapshot columns from the flat CSV |
| [`queries.sql`](./queries.sql) | `32` verified SQL queries across Sections A–F (Basic `SELECT`, Filtering/`ORDER BY`, Aggregates, `GROUP BY`/`HAVING`, `JOIN`s, Subqueries/`EXISTS`/Window Functions/CTEs, plus `EXPLAIN`) |
| [`transactions.sql`](./transactions.sql) | ACID transaction demonstrations (`START TRANSACTION`, `ROLLBACK`, `SAVEPOINT`, `ROLLBACK TO SAVEPOINT`, `COMMIT`) with clean state restoration |
| [`database_validation_report.md`](./database_validation_report.md) | Complete MySQL `8.0.46` execution verification log, row-count reconciliation, and `7` negative constraint test results |
| [`database_implementation_report.md`](./database_implementation_report.md) | Comprehensive academic Phase 4 project report (Markdown) |
| [`database_implementation_report.docx`](./database_implementation_report.docx) | Submission-ready Word report |
| [`database_implementation_report.pdf`](./database_implementation_report.pdf) | Submission-ready PDF report |

---

## Recommended Execution Order

Run the SQL scripts strictly in dependency order:

1. `schema.sql` — creates `lifedesk_db`, tables, constraints, and indexes.
2. `data.sql` — populates all `7` tables (`1,100` expense records and normalized parent/lookup entities).
3. `views.sql` — creates the `6` dynamic reporting views.
4. `queries.sql` — runs all `32` analytical and verification queries (`Sections A–F` + `EXPLAIN`).
5. `transactions.sql` — demonstrates `ROLLBACK`, `SAVEPOINT`, and `COMMIT` cleanly while restoring `1,100` baseline rows.

---

## Option A: Running via MySQL CLI

From the project root (`Lifedesk_P`):

```powershell
# (Optional) Regenerate data.sql directly from public/data/lifedesk_dataset.csv
python dbms-project/phase-4/import_dataset.py

# Execute Phase 4 scripts in sequence (adjust -u / -p for your local MySQL server)
mysql -u root -p < dbms-project/phase-4/schema.sql
mysql -u root -p lifedesk_db < dbms-project/phase-4/data.sql
mysql -u root -p lifedesk_db < dbms-project/phase-4/views.sql
mysql -u root -p lifedesk_db < dbms-project/phase-4/queries.sql
mysql -u root -p lifedesk_db < dbms-project/phase-4/transactions.sql
```

*(Note: `schema.sql`, `data.sql`, `views.sql`, `queries.sql`, and `transactions.sql` each include `USE lifedesk_db;` after database creation so they can also run standalone once `schema.sql` has been executed.)*

---

## Option B: Running via MySQL Workbench

1. Open **MySQL Workbench** and connect to your local **MySQL 8.0+** instance.
2. Open and execute `dbms-project/phase-4/schema.sql` (`Ctrl+Shift+Enter`).
3. Refresh the **Schemas** navigator to confirm `lifedesk_db` and all `7` tables appear.
4. Open and execute `dbms-project/phase-4/data.sql`.
5. Open and execute `dbms-project/phase-4/views.sql`.
6. Open `dbms-project/phase-4/queries.sql` and run sections selectively (or all at once) to inspect result grids and `EXPLAIN` output.
7. Open `dbms-project/phase-4/transactions.sql` and execute it to observe `ROLLBACK`, `SAVEPOINT`, and `COMMIT` outputs.

---

## Key Implementation Notes

* **Strict Phase 3 Alignment:** Implements the exact `7` BCNF relations (`users`, `expense_categories`, `asset_types`, `assets`, `documents`, `expenses`, `reminders`). Optional app-only modules (`bills`, `maintenance`) remain excluded from the academic MySQL schema as finalized in Phases 2–3.
* **No Redundant Derived Attributes:** CSV derived columns (`month`, `weekday`, `fiscal_quarter`, `income_spent_pct`, `days_to_due`, `days_to_warranty_expiry`, `warranty_status`, `days_to_document_expiry`, `document_status`) are never stored in base tables; `views.sql` computes them dynamically.
* **Sentinel Handling:** `'General'` asset placeholders from `lifedesk_dataset.csv` (`778` rows) are mapped cleanly to `NULL` in `expenses.asset_id`.
* **Application Backend Distinction:** The live frontend application under `src/` continues using **Supabase / PostgreSQL** (`sql/database_schema.sql`). None of the existing frontend, Supabase, or Phase 1–3 files were modified in Phase 4.
