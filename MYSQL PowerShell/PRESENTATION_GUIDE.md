# LifeDesk – Live DBMS Classroom Presentation Guide

Follow this 11-step walkthrough to present **LifeDesk – Your Personal Management System** (`lifedesk_presentation_db`) confidently in front of your professor via Windows PowerShell + MySQL `8.0+`.

---

## Step 1: Introduce LifeDesk

**What to Say:**
> "Good morning/afternoon Sir/Ma'am. Our DBMS project is **LifeDesk – Your Personal Management System**. It helps individuals manage daily expenses, recurring bills, owned physical assets and warranties, compliance documents, and payment reminders in a normalized relational database. We started from a 40-column flat CSV containing **1,100 expense transactions across 25 users, 95 assets, and 125 documents**, normalized it step by step through **1NF, 2NF, 3NF, and BCNF**, and implemented the finalized **7-table schema** in **MySQL 8.0 (InnoDB)**."

---

## Step 2: Explain the Normalized Database Structure

**Command to Run (`mysql>`):**
```sql
USE lifedesk_presentation_db;
SHOW TABLES;
```
**Expected Output:** `asset_types`, `assets`, `documents`, `expense_categories`, `expenses`, `reminders`, `users` (`7` InnoDB tables).

**What to Say:**
> "Instead of one flat 40-column spreadsheet with massive repetition, LifeDesk has 7 BCNF tables: `users` (25), `expense_categories` (15), `asset_types` (6), `assets` (95), `documents` (125), `expenses` (1,100), and `reminders` (1,100). Notice we renamed conceptual `USER` to `users` to avoid MySQL's reserved keyword, and we removed all 9 derived CSV snapshot columns such as `month` and `days_to_due`, computing them live in Views."

---

## Step 3: Explain Primary Keys & Foreign Keys

**Command to Run (`mysql>`):**
```sql
DESCRIBE expenses;
```
**What Happens:** Displays all columns, types (`DECIMAL(12,2)` for INR precision, `DATE` for dates), `PRI` key (`record_id`), nullable `asset_id`, and `MUL` indexed foreign keys (`user_id`, `category_id`, `asset_id`).

**What to Say:**
> "`record_id` is the Primary Key of `expenses`. `user_id` and `category_id` are mandatory Foreign Keys referencing `users` and `expense_categories`. Crucially, `asset_id` is a **nullable Foreign Key**: in the flat CSV, general expenses had the text string `'General'`; instead of inserting a fake `'General'` asset, we converted those 778 rows cleanly to SQL `NULL`."

---

## Step 4: Explain Relationships & Referential Integrity Rules

**Command to Run (`mysql>`):**
```sql
SELECT constraint_name, table_name, referenced_table_name, delete_rule, update_rule
FROM information_schema.referential_constraints
WHERE constraint_schema = 'lifedesk_presentation_db';
```
**Expected Output:** `7` Foreign Keys showing intentional delete rules (`RESTRICT`, `SET NULL`, and `CASCADE`).

**What to Say:**
> "We did not blindly put `ON DELETE CASCADE` everywhere. Deleting a user who still has `expenses` or `assets` is blocked with `ON DELETE RESTRICT` to protect financial audit history. Deleting an asset uses `ON DELETE SET NULL` on `expenses` so historical spend totals remain accurate. Only truly existence-dependent child rows (`documents` and `reminders`) use `ON DELETE CASCADE`."

---

## Step 5: Demonstrate Normalization Proofs (Why BCNF Matters)

**Command to Run (`mysql>`):**
```sql
SELECT COUNT(*) AS unique_assets, ROUND(SUM(asset_purchase_price_inr), 2) AS true_portfolio_inr FROM assets;
```
**Expected Output:** `95` assets, `₹18,783,700.00` (₹1.878 Crore).

**What to Say:**
> "In the flat unnormalized CSV, those same 95 assets were repeated across hundreds of unrelated rows, inflating naive asset sums by ~29x. After 3NF/BCNF decomposition into `assets` and `asset_types`, summing `assets` gives the exact unique portfolio value of **₹1,87,83,700.00** with zero update or deletion anomalies."

---

## Step 6: Demonstrate SQL Queries & Filtering (`05`–`06`)

**Command to Run (`mysql>`):**
```sql
SOURCE 16_presentation_demo.sql;
```
*(Or show single queries from `06_filtering_sorting_queries.sql`, e.g., Top 10 highest expenses `ORDER BY amount_inr DESC LIMIT 10`.)*

**What Happens:** Displays top ticket transactions led by `E0348 Hostel/PG fees (₹21,950.00)` and null-aware filtering (`WHERE asset_id IS NULL` → `778` rows).

---

## Step 7: Explain Aggregate Functions, `GROUP BY` & `HAVING` (`07`–`08`)

**Command to Run (`mysql>`):**
```sql
SELECT c.category_name, c.need_type, COUNT(e.record_id) AS tx_count, ROUND(SUM(e.amount_inr), 2) AS total_spent_inr
FROM expense_categories c
INNER JOIN expenses e ON c.category_id = e.category_id
GROUP BY c.category_id, c.category_name, c.need_type
HAVING SUM(e.amount_inr) > 150000.00
ORDER BY total_spent_inr DESC;
```
**Expected Output:** Top `7` categories exceeding `₹1,50,000` (led by `Groceries: ₹4,83,554.50` and `Rent: ₹3,75,200.00`).

**What to Say:**
> "`WHERE` filters individual rows before grouping, whereas `HAVING` filters summarized groups after `GROUP BY`."

---

## Step 8: Explain `JOIN` Operations (`09_join_queries.sql`)

**Command to Run (`mysql>`):**
```sql
SELECT
  CASE WHEN e.asset_id IS NULL THEN 'General (NULL)' ELSE 'Asset-Linked' END AS link_type,
  COUNT(*) AS tx_count, ROUND(SUM(e.amount_inr), 2) AS total_inr
FROM expenses e LEFT JOIN assets a ON e.asset_id = a.asset_id
GROUP BY link_type;
```
**Expected Output:** `General (NULL) = 778`, `Asset-Linked = 322` (total `1,100` preserved!).

**What to Say:**
> "Had we used an `INNER JOIN` between `expenses` and `assets`, all 778 general expenses would silently disappear. Using `LEFT JOIN` preserves the complete ₹25,40,288.79 ledger while attaching asset details whenever `asset_id` is present."

---

## Step 9: Demonstrate Constraints Safely (`13_constraints_demonstration.sql`)

**Command to Run (`mysql>`):**
```sql
SOURCE 13_constraints_demonstration.sql;
```
**What Happens:** Executes safe `DEFAULT` tests in a rolled-back transaction, then runs all 7 negative tests (`PK`, `FK`, `NOT NULL`, `UNIQUE`, `CHECK` amount, `CHECK` dates, `ON DELETE RESTRICT`) inside a handler procedure and prints all `REJECTED (PASS)` codes (`1062`, `1452`, `1048`, `3819`, `1451`).

**What to Say:**
> "Data integrity is enforced directly at the MySQL storage layer so invalid data—like negative amounts, orphan foreign keys, or expiry dates before issue dates—can never corrupt the database."

---

## Step 10: Demonstrate ACID Transactions (`14_transactions.sql`)

**Command to Run (`mysql>`):**
```sql
SOURCE 14_transactions.sql;
```
**What Happens:** Proves `ROLLBACK` (`1100 -> 1101 -> 1100`), `SAVEPOINT sp_after_settlement`, partial `ROLLBACK TO SAVEPOINT` (reverting an erroneous `99,999.00` update back to `999.00` without losing payment settlement), `COMMIT`, and clean deletion restoring `1,100` rows.

**What to Say:**
> "All tables run on InnoDB, giving full ACID compliance. Using `SAVEPOINT`, we can undo a single accidental edit inside an active workflow without discarding earlier valid updates."

---

## Step 11: Explain Indexes & `EXPLAIN` Performance (`15_indexes_and_performance.sql`)

**Command to Run (`mysql>`):**
```sql
SOURCE 15_indexes_and_performance.sql;
```
**What Happens:** Runs `EXPLAIN` before and after creating B-Tree index `idx_expenses_amount`, proving the optimizer shifts from a full table scan (`type = ALL`, `rows = 1100`) to a fast B-Tree range scan (`type = range`, `key = idx_expenses_amount`).

**What to Say:**
> "Indexes store sorted B-Tree pointers to row keys so queries filter thousands or millions of expense rows by `user_id`, `expense_date`, or `amount_inr` without scanning the whole table sequentially."
