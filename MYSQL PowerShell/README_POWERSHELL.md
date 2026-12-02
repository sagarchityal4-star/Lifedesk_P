# LifeDesk – Windows PowerShell & MySQL Execution Guide

This guide explains how to set up and run the **LifeDesk – Your Personal Management System** DBMS practical and live classroom demonstration using **Windows PowerShell** and your local **MySQL 8.0+** installation.

> **Safe Isolation:** Every script in this folder operates exclusively on `lifedesk_presentation_db`. It will **never** overwrite or alter `lifedesk_db` (Phase 4) or your Supabase/PostgreSQL application database (`sql/`).

---

## Step 1: Open Windows PowerShell & Navigate to the Folder

Press `Win + X` → **Windows PowerShell** (or Terminal), then run:

```powershell
cd "d:\FSD - EDADV - DBMS Combined Project\Lifedesk_P"
cd "MYSQL PowerShell"
```

Verify all 21 files are present:

```powershell
Get-ChildItem
```

---

## Step 2: Check / Connect to Local MySQL

Test whether `mysql` is on your Windows `PATH`:

```powershell
mysql --version
```

Connect interactively to your local MySQL server (replace `root` if your MySQL username differs):

```powershell
mysql -u root -p
```

*(If `mysql` is not recognized, invoke the full executable path instead — see Troubleshooting Step 7.1.)*

---

## Step 3: How to Execute `.sql` Files Safely in Windows PowerShell

> **Important PowerShell Compatibility Note:** Standard Unix/CMD input redirection (`mysql -u root -p < 01_database_setup.sql`) **fails** in Windows PowerShell with:
> `The '<' operator is reserved for future use.`

Use **any of the three safe methods below** instead:

### Method A — Interactive `SOURCE` Command Inside MySQL (Recommended for Live Presentation)

1. Connect once inside PowerShell (enter your password only once!):
   ```powershell
   mysql -u root -p
   ```
2. Inside the `mysql>` prompt, run scripts using **forward slashes (`/`)** (no quotes needed even when the folder name contains spaces, or wrap if needed):
   ```sql
   SOURCE D:/FSD - EDADV - DBMS Combined Project/Lifedesk_P/MYSQL PowerShell/01_database_setup.sql;
   ```
   *(Tip: If you start `mysql -u root -p` after `cd "MYSQL PowerShell"`, you can run relative filenames directly:)*
   ```sql
   SOURCE 01_database_setup.sql;
   SOURCE 02_create_tables.sql;
   ```

### Method B — PowerShell Pipeline (`Get-Content -Raw | mysql`)

From PowerShell outside `mysql>`:

```powershell
Get-Content "01_database_setup.sql" -Raw | mysql -u root -p
```

### Method C — Command Prompt Sub-Shell (`cmd /c`)

```powershell
cmd /c "mysql -u root -p < 01_database_setup.sql"
```

---

## Step 4: Execute the Complete Database in Exact Order

### Phase A: Required Setup Sequence (`01` → `04`)

Run these four files first inside your interactive `mysql>` session (after `cd "MYSQL PowerShell"` then `mysql -u root -p`):

```sql
SOURCE 01_database_setup.sql;
SOURCE 02_create_tables.sql;
SOURCE 03_insert_complete_dataset.sql;
SOURCE 04_verify_database.sql;
```

Or run them one by one from PowerShell using `Get-Content`:

```powershell
Get-Content "01_database_setup.sql" -Raw | mysql -u root -p
Get-Content "02_create_tables.sql" -Raw | mysql -u root -p
Get-Content "03_insert_complete_dataset.sql" -Raw | mysql -u root -p
Get-Content "04_verify_database.sql" -Raw | mysql -u root -p
```

### Phase B: Topic-by-Topic Query & Feature Demonstrations (`05` → `16`)

Run any demonstration file in sequence inside `mysql>`:

```sql
SOURCE 05_basic_queries.sql;
SOURCE 06_filtering_sorting_queries.sql;
SOURCE 07_aggregate_queries.sql;
SOURCE 08_group_by_having_queries.sql;
SOURCE 09_join_queries.sql;
SOURCE 10_subqueries.sql;
SOURCE 11_advanced_queries.sql;
SOURCE 12_views.sql;
SOURCE 13_constraints_demonstration.sql;
SOURCE 14_transactions.sql;
SOURCE 15_indexes_and_performance.sql;
SOURCE 16_presentation_demo.sql;
```

> **Wait — What about `17_reset_database.sql`?**  
> Do **NOT** execute `17_reset_database.sql` during normal setup or before your evaluation. It drops `lifedesk_presentation_db` completely and is meant only when you intentionally want to wipe and rebuild from `01_database_setup.sql`.

---

## Step 5: Run Individual Query Files Without Prompts Every Time (PowerShell Tip)

To avoid typing `-p` password 12 times in batch PowerShell commands during practice, set `MYSQL_PWD` temporarily for the current PowerShell window only (clear it afterward with `Remove-Item Env:MYSQL_PWD`):

```powershell
$env:MYSQL_PWD = "your_mysql_password"
01..04 | ForEach-Object {
  $file = Get-ChildItem ("{0:D2}_*.sql" -f $_)
  Write-Host "Running $($file.Name)..." -ForegroundColor Cyan
  Get-Content $file.FullName -Raw | mysql -u root
}
```

And to run your final 18-query presentation demo cleanly:

```powershell
Get-Content "16_presentation_demo.sql" -Raw | mysql -u root -t
```

*(The `-t` flag forces formatted ASCII box tables even when piped in PowerShell!)*

---

## Step 6: Inspecting Database State Interactively

Inside `mysql>`:

```sql
SHOW DATABASES;
USE lifedesk_presentation_db;
SHOW TABLES;
DESCRIBE users;
DESCRIBE expenses;
SELECT * FROM users LIMIT 10;
SELECT COUNT(*) FROM expenses;
```

---

## Step 7: Troubleshooting Common Windows PowerShell & MySQL Errors

| Error / Issue | Cause | Safe Fix |
| :--- | :--- | :--- |
| `'mysql' is not recognized as the name of a cmdlet` | MySQL `bin\` folder is not in Windows `PATH` | Run `& "C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe" -u root -p` (or add that `bin` path to Windows Environment Variables → `Path`) |
| `The '<' operator is reserved for future use` | PowerShell blocks bash-style `<` input redirection | Use `Get-Content "file.sql" -Raw \| mysql -u root -p -t`, `cmd /c "mysql -u root -p < file.sql"`, or interactive `SOURCE file.sql;` |
| `ERROR 1045 (28000): Access denied for user 'root'@'localhost'` | Wrong MySQL password or MySQL service stopped | Check Windows Services (`MySQL80` is Running), verify your root password, or pass `-P 3306` / your configured port |
| `ERROR 1049 (42000): Unknown database 'lifedesk_presentation_db'` | Ran `02..16` before `01_database_setup.sql` | Run `01_database_setup.sql` first |
| `ERROR 1050 (42S01): Table '...' already exists` | Table creation rerun on partial state | `02_create_tables.sql` drops child-to-parent cleanly; re-run `02_create_tables.sql` followed by `03_insert_complete_dataset.sql` |
| `ERROR 1452 / 1451: Cannot add/delete... foreign key constraint fails` | Expected protection during invalid manual inserts/deletes or out-of-order loads | Always execute `03_insert_complete_dataset.sql` cleanly in full (`users` → `categories`/`asset_types` → `assets` → `documents` → `expenses` → `reminders`) |
| `ERROR 1062 (23000): Duplicate entry ...` | Re-running `03_insert_complete_dataset.sql` without recreating tables | Run `02_create_tables.sql` first, then `03_insert_complete_dataset.sql` |
| `ERROR 1064 (42000): You have an error in your SQL syntax` | Missing semicolon `;` or PowerShell string quoting issue | Inside `mysql>`, terminate interactive statements with `;` and run `.sql` files with `-Raw` (`Get-Content file.sql -Raw \| mysql ...`) |
| `Failed to open file ...` in `SOURCE` | Backslashes or wrong current working directory | Run PowerShell `cd "...\MYSQL PowerShell"` before launching `mysql`, or use forward slashes `SOURCE D:/.../01_database_setup.sql;` |
