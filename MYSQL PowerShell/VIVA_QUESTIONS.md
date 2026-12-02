# LifeDesk – DBMS Viva Questions & Answers (45 Questions)

Prepared specifically for your B.Tech CSE DBMS practical and viva examination on **LifeDesk – Your Personal Management System** (`lifedesk_presentation_db`).

---

### Section 1: DBMS & RDBMS Fundamentals

**1. What is a DBMS, and how does an RDBMS differ from a file system?**  
A Database Management System (DBMS) is software that stores, retrieves, and secures structured data. An RDBMS (like MySQL) stores data in related tables (relations) linked by Primary and Foreign Keys and enforces ACID transactions and integrity constraints—solving file-system issues like data redundancy, inconsistency, and lack of concurrency control.

**2. Which RDBMS and storage engine does LifeDesk's practical database use, and why?**  
**MySQL 8.0+** with the **`InnoDB`** storage engine. InnoDB is required because it supports Foreign Key referential integrity constraints, row-level locking, MVCC isolation, and ACID transactions (`COMMIT` / `ROLLBACK` / `SAVEPOINT`), unlike `MyISAM`.

**3. What character set and collation did you configure in `01_database_setup.sql`?**  
`utf8mb4` with `utf8mb4_unicode_ci` so all Unicode characters, Indian text, and symbols store cleanly without truncation.

**4. Why is `DECIMAL(12,2)` used for `amount_inr` and `monthly_income_inr` instead of `FLOAT` or `DOUBLE`?**  
`FLOAT` and `DOUBLE` use binary floating-point approximation, which introduces rounding errors in currency sums (`0.1 + 0.2 != 0.3`). `DECIMAL(12,2)` stores exact fixed-point base-10 paise precision up to `9,999,999,999.99`.

**5. Why did you name the user table `users` instead of `user`?**  
`USER` is a reserved keyword/function context in SQL and MySQL (`USER()`). Naming the physical table `users` avoids quoting conflicts while preserving clean alignment with conceptual entity `USER`.

---

### Section 2: Keys, Entities & ER Modeling

**6. What is a Primary Key (PK)? List the Primary Keys in LifeDesk.**  
A PK uniquely identifies every tuple in a table and cannot be `NULL` or duplicated. LifeDesk PKs: `users.user_id`, `expense_categories.category_id`, `asset_types.asset_type_id`, `assets.asset_id`, `documents.document_id`, `expenses.record_id`, and `reminders.reminder_id`.

**7. What is a Candidate Key? Give an example from LifeDesk.**  
A Candidate Key is any minimal superkey capable of uniquely identifying rows. In `expense_categories`, both `{category_id}` (chosen as PK) and `{category_name}` (enforced via `UNIQUE`) are candidate keys. Similarly in `asset_types`, `{asset_type_id}` and `{reference_asset}` are candidate keys.

**8. Why did you choose NOT to make `users.user_name` a Candidate Key even though all 25 sample names are unique?**  
Because real-world users can share identical names (`Rahul Sharma`). Uniqueness in a 25-user sample is accidental, whereas `user_id` is a true invariant identifier.

**9. What is a Surrogate Key vs. a Natural Key in LifeDesk?**  
`expenses.record_id` (`E0001..E1100`) and `users.user_id` (`U001..U025`) are domain IDs carried from the dataset, whereas `category_id`, `asset_type_id`, `asset_id`, `document_id`, and `reminder_id` are integer `AUTO_INCREMENT` surrogate PKs introduced to compact joins and avoid composite-key anomalies.

**10. What is a Foreign Key (FK), and how many FKs exist in `lifedesk_presentation_db`?**  
A Foreign Key is an attribute in a child table referencing a Primary/Candidate Key in a parent table to enforce referential integrity. LifeDesk has **7 Foreign Keys** (`assets`→`users`, `assets`→`asset_types`, `documents`→`users`, `expenses`→`users`, `expenses`→`expense_categories`, `expenses`→`assets`, and `reminders`→`expenses`).

**11. Why did you separate `BILL` and `MAINTENANCE` out of the core MySQL schema?**  
In Phases 1–3, inspection of `lifedesk_dataset.csv` proved zero separate bill/maintenance entities existed in the dataset (utility payments and maintenance expenses are stored inside `expenses` with `is_recurring` / `category_name='Maintenance'`). We kept only entities grounded in real data.

**12. Explain the cardinality and participation constraints in LifeDesk's ER model.**  
- `USER` (1) to `EXPENSE` (`N`): Mandatory on `EXPENSE` (`NOT NULL user_id`).  
- `ASSET` (0..1) to `EXPENSE` (`N`): **Optional participation** (`expenses.asset_id` is nullable because `778` general expenses have no linked asset).  
- `USER` (1) to `DOCUMENT` (`N`) & `ASSET` (`N`): Mandatory owner (`NOT NULL user_id`).  
- `EXPENSE` (1) to `REMINDER` (`1` / `N`): Mandatory parent (`NOT NULL record_id`).

---

### Section 3: Normalization & Functional Dependencies

**13. What is a Functional Dependency (FD)? Give two verified FDs from LifeDesk.**  
An FD `X -> Y` means whenever two rows agree on determinant `X`, they must agree on `Y`. Examples: `user_id -> {user_name, age_group, city, occupation, monthly_income_inr}` (`25` users) and `category_name -> {need_type, is_recurring}` (`15` categories).

**14. Why was the original `lifedesk_dataset.csv` unnormalized (UNF / poor relational design)?**  
Although every cell is atomic (technically satisfying 1NF), the flat 40-column file packs 7 distinct entity themes into one table: `25` users repeat across `1,100` rows, `95` assets repeat across rows inflating asset sums, `125` documents repeat needlessly, and `9` derived snapshot fields are materialized inline.

**15. What specific data anomalies existed before normalizing LifeDesk?**  
- **Insertion Anomaly:** Could not add a new user or document without creating a dummy expense.  
- **Update Anomaly:** Changing `U001`'s city or monthly income required updating all `57` expense rows.  
- **Deletion Anomaly:** Deleting a user's expenses erased their profile, assets, and documents.

**16. Explain 1NF, 2NF, 3NF, and BCNF in your project.**  
- **1NF:** All `44,000` cells are atomic, zero repeating column groups, unique `record_id`; `9` derived columns excluded.  
- **2NF:** Because single-attribute `{record_id}` has no proper subset, no partial dependency exists on `LIFEDESK_1NF`. (Decomposing `assets` with surrogate `asset_id` also prevents `reference_asset -> asset_category` partial dependency.)  
- **3NF:** Removed transitive FDs (`record_id -> user_id -> user_attrs`, `record_id -> category -> category_attrs`, `asset_id -> reference_asset -> asset_category`, plus separating `DOCUMENT` and `REMINDER`).  
- **BCNF:** Verified that every determinant of every non-trivial FD across all **7 final tables** is a superkey.

**17. How did you prove Lossless Join and Dependency Preservation?**  
Every decomposition step retains a superkey of one of the two resulting fragments (`Heath's Theorem`), e.g., `user_id`, `category_id`, `asset_type_id`, `record_id`. Using `LEFT JOIN` on nullable `expenses.asset_id` reconstructs all `1,100` expenses with zero spurious rows. All core FDs (`FD1`–`FD7`) are locally enforceable inside individual tables.

**18. Why were `month`, `weekday`, `fiscal_quarter`, `income_spent_pct`, and `days_to_due` excluded from base tables?**  
They are mathematically derived from `expense_date`, `due_date`, `amount_inr`, and `monthly_income_inr`. Storing derived values violates normalization principles by risking stale snapshot data whenever an amount or date changes; `12_views.sql` computes them dynamically.

**19. How did you handle `'General'` in `reference_asset` during CSV-to-MySQL migration?**  
`import_dataset` logic treats `'General'` (`778` rows) as a placeholder rather than a real asset, setting `expenses.asset_id = NULL` and excluding `'General'` from `asset_types` (`6` real types) and `assets` (`95` real assets).

---

### Section 4: SQL Sublanguages (DDL, DML, DQL, TCL)

**20. Differentiate DDL, DML, DQL, DCL, and TCL with examples from your scripts.**  
- **DDL (Data Definition):** `CREATE DATABASE`, `CREATE TABLE`, `CREATE INDEX`, `CREATE VIEW`, `DROP DATABASE` (`01`, `02`, `12`, `15`, `17`).  
- **DML (Data Manipulation):** `INSERT`, `UPDATE`, `DELETE` (`03`, `13`, `14`).  
- **DQL (Data Query):** `SELECT` (`04`–`11`, `16`).  
- **TCL (Transaction Control):** `START TRANSACTION`, `COMMIT`, `ROLLBACK`, `SAVEPOINT` (`14`).  
- **DCL (Data Control):** `GRANT`, `REVOKE` (user privilege administration).

**21. What is the difference between `DELETE`, `TRUNCATE`, and `DROP`?**  
`DELETE` removes specific rows (`WHERE`), fires FK/triggers, and can be rolled back inside a transaction (`14_transactions.sql`). `TRUNCATE` resets an entire table rapidly (restricted if referenced by FKs). `DROP` removes the entire table structure/database definition (`17_reset_database.sql`).

---

### Section 5: Joins, Grouping, Subqueries & Window Functions

**22. Explain the difference between `INNER JOIN`, `LEFT JOIN`, and `RIGHT JOIN` using LifeDesk.**  
`INNER JOIN` (`expenses` ↔ `users`) returns only matching pairs (`1,100` rows). `LEFT JOIN` (`expenses` ⟕ `assets`) keeps all `1,100` expenses even when `asset_id IS NULL` (`778` general rows). `RIGHT JOIN` (`expenses` ⟖ `expense_categories`) keeps all `15` categories even if one has zero expenses.

**23. When is a `SELF JOIN` useful in LifeDesk?**  
Joining `users u1` to `users u2` on `u1.city = u2.city AND u1.user_id < u2.user_id` identifies peer users living in the same city without pairing a user with themselves or duplicating mirror pairs.

**24. What is the difference between `WHERE` and `HAVING`?**  
`WHERE` filters individual rows *before* grouping (`WHERE amount_inr > 5000`), cannot contain aggregates like `SUM()`. `HAVING` filters grouped summaries *after* `GROUP BY` (`HAVING SUM(amount_inr) > 150000`).

**25. How do `COUNT(*)` and `COUNT(column_name)` behave differently in `07_aggregate_queries.sql`?**  
`COUNT(*)` counts every row (`1,100` in `expenses`), whereas `COUNT(asset_id)` ignores `NULL`s and returns `322`, `COUNT(payment_mode)` returns `1,073`, and `COUNT(merchant)` returns `1,085`.

**26. What is a correlated subquery vs. an uncorrelated subquery?**  
An uncorrelated subquery (`WHERE amount_inr > (SELECT AVG(amount_inr) FROM expenses)`) runs once independently. A correlated subquery (`WHERE e.amount_inr > (SELECT AVG(e2.amount_inr) FROM expenses e2 WHERE e2.user_id = e.user_id)`) references the outer row `e.user_id` for each candidate row.

**27. Why prefer `EXISTS` over `IN` when checking if a user has overdue bills?**  
`EXISTS` short-circuits and returns `TRUE` on the first matching `Overdue` row per user without materializing/deduplicating a large subquery list.

**28. Explain the difference between `ROW_NUMBER()`, `RANK()`, and `DENSE_RANK()`.**  
All three number rows over a window (`OVER (ORDER BY ...)`): `ROW_NUMBER()` gives strict `1,2,3,4` even on ties; `RANK()` skips numbers after ties (`1,2,2,4`); `DENSE_RANK()` leaves no gaps after ties (`1,2,2,3`).

**29. What is a CTE (`WITH` clause), and why use it in `11_advanced_queries.sql`?**  
A Common Table Expression defines a named temporary result set scoped to one query, making multi-step aggregations (like per-user totals fed into `RANK()`) far cleaner than deeply nested inline subqueries.

---

### Section 6: Constraints, Views, Indexes & Transactions

**30. Explain all 6 constraint types demonstrated in `13_constraints_demonstration.sql`.**  
1. `PRIMARY KEY` (unique, non-null entity ID)  
2. `FOREIGN KEY` (validates parent existence & `RESTRICT`/`SET NULL`/`CASCADE` behavior)  
3. `NOT NULL` (forbids missing values on mandatory columns like `user_name`)  
4. `UNIQUE` (prevents duplicate category/asset names like `'Rent'`)  
5. `CHECK` (enforces domain rules like `amount_inr > 0` and `document_expiry_date > document_issue_date`)  
6. `DEFAULT` (supplies defaults like `payment_status = 'Paid'` and `reminder_status = 'Open'`)

**31. Why did you mix `RESTRICT`, `SET NULL`, and `CASCADE` across Foreign Keys?**  
- `RESTRICT` on `users`→`expenses`/`assets` and `expense_categories`→`expenses` protects financial history from accidental parent deletion.  
- `SET NULL` on `assets`→`expenses` lets a disposed asset be removed without erasing past expenses.  
- `CASCADE` on `users`→`documents` and `expenses`→`reminders` removes dependent metadata automatically when its sole owner is deleted.

**32. How did you execute negative constraint tests safely in `13_constraints_demonstration.sql` without stopping the script?**  
Inside a stored procedure using `DECLARE CONTINUE HANDLER FOR SQLEXCEPTION` and `GET DIAGNOSTICS`, catching MySQL error codes (`1062`, `1452`, `1048`, `3819`, `1451`) cleanly and restoring state without touching the `1,100` baseline rows.

**33. What is a View (`12_views.sql`), and does it store duplicate data on disk?**  
A View is a saved virtual table backed by a `SELECT` definition (`CREATE OR REPLACE VIEW`), not a separate physical copy of data (in standard MySQL views). Querying `vw_user_expenses` or `vw_expiring_documents` always reflects live base-table values.

**34. What is an Index (`15_indexes_and_performance.sql`), and what data structure does MySQL InnoDB use?**  
An index is a lookup structure—a **B+Tree** in InnoDB—that keeps sorted key pointers so the optimizer avoids full table scans (`type = ALL`) and jumps directly to matching rows (`ref` / `range`).

**35. What trade-offs do indexes introduce?**  
Indexes drastically speed up `SELECT`, `JOIN`, `WHERE`, and `ORDER BY` queries, but consume extra disk space and add tiny overhead on `INSERT`/`UPDATE`/`DELETE` because B-Trees must be updated too. That is why we avoid duplicate or unused indexes.

**36. How do you verify whether MySQL is actually using your index?**  
By prepending `EXPLAIN` to the `SELECT` query (`15_indexes_and_performance.sql`) and checking `type` (`ref`/`range` instead of `ALL`), `key`, and reduced estimated `rows`.

**37. Explain the 4 ACID properties demonstrated in `14_transactions.sql`.**  
- **Atomicity:** All statements inside `START TRANSACTION` commit together or undo together (`ROLLBACK`).  
- **Consistency:** Constraints remain valid before and after every transaction.  
- **Isolation:** Concurrent users cannot see uncommitted edits under InnoDB's default `REPEATABLE READ`.  
- **Durability:** Once `COMMIT` succeeds, changes are permanently flushed via redo logs.

**38. What is the difference between `ROLLBACK` and `ROLLBACK TO SAVEPOINT`?**  
`ROLLBACK` aborts and undoes the *entire* open transaction from `START TRANSACTION`, whereas `ROLLBACK TO SAVEPOINT sp_name` undoes only statements executed after that named checkpoint while keeping earlier updates intact (`E9802` settlement demo).

---

### Section 7: LifeDesk Dataset & PowerShell Practical Specifics

**39. What are the exact record counts across all 7 tables in `lifedesk_presentation_db`?**  
`users = 25`, `expense_categories = 15`, `asset_types = 6`, `assets = 95`, `documents = 125`, `expenses = 1,100`, `reminders = 1,100`.

**40. What is the total spending and 50/30/20 Essential vs. Non-Essential split in the dataset?**  
Total spend across `1,100` transactions is **`₹2,540,288.79`**. `Essential` categories account for `789` transactions / `₹1,967,344.38` (**`77.45%`**), and `Non-Essential` categories account for `311` transactions / `₹572,944.41` (**`22.55%`**).

**41. Which payment mode is most used in LifeDesk, and how many rows have NULL payment mode?**  
**`UPI`** leads with `492` transactions (`₹1,058,865.30`), followed by `Cash` (`164`), `Credit Card` (`164`), `Debit Card` (`132`), and `Net Banking` (`121`); **`27` rows** have `NULL` payment mode (`₹56,262.46`).

**42. Why shouldn't you use `<` redirection directly in Windows PowerShell to run `.sql` files?**  
Windows PowerShell reserves `<` for future operator expansion. You must use `Get-Content file.sql -Raw | mysql -u root -p`, `cmd /c "mysql -u root -p < file.sql"`, or MySQL's interactive `SOURCE file.sql;` command.

**43. Why is `lifedesk_presentation_db` kept separate from `lifedesk_db` and Supabase?**  
So live classroom demonstrations—including constraint failure tests, index creation, and `17_reset_database.sql`—can run safely without risking Phase 4 validation archives or production web app records.

**44. How do `vw_expiring_documents` and `vw_asset_details` avoid stale snapshot bugs?**  
They compute `DATEDIFF(expiry_date, CURDATE())` live at query time instead of freezing static CSV columns (`document_status`, `warranty_status`) written months earlier.

**45. If LifeDesk's frontend (currently Supabase/PostgreSQL) later moves to a custom Node/Python API on MySQL, what changes are needed?**  
Add authentication mapping (binding JWT user identity to `users.user_id`), optional `bills` / `maintenance` tables if UI workflows expand beyond `expenses` & `reminders`, and query `vw_user_expenses` / `vw_expiring_documents` directly from parameterized backend API endpoints.
