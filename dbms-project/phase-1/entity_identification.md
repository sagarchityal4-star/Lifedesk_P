# Phase 1 — Entity Identification & Candidate Key Analysis

**Course:** Database Management Systems (`SC2110`)  
**Project:** LifeDesk — Your Personal Management System  
**Phase:** Phase 1 — Dataset Analysis & Database Requirement Identification  
**Scope Note:** This document identifies business entities and analyzes primary/candidate keys strictly for Phase 1 requirement discovery. Final ER modeling (Phase 2) and normalization decomposition (Phase 3) are intentionally deferred.

---

## 1. Entity Identification Methodology

An entity must represent a distinct, meaningful real-world business object or event—not merely a raw CSV column. Each candidate entity below was evaluated using:
1. **Empirical grouping in `lifedesk_dataset.csv`** (`1,100` rows, `40` columns).
2. **Conceptual cohesion** (attributes that describe the same real-world object or event).
3. **Application domain context** from the existing LifeDesk PostgreSQL schema (`sql/database_schema.sql`, `sql/schema.sql`) and frontend modules (`src/js/modules/*.js`).

---

## 2. Entity Classification Summary

| Entity | Classification | Confirmation Status | Purpose | Attributes (from CSV) | Potential Primary Key | Potential Foreign Keys |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **User** | Strong Entity | **Confirmed** | Represents an individual LifeDesk user and their demographic/income profile | `user_id`, `user_name`, `age_group`, `city`, `occupation`, `monthly_income_inr` | `user_id` | None |
| **Expense / Transaction** | Strong (Event) Entity | **Confirmed** | Represents each recorded financial expenditure (`1,100` records) | `record_id`, `expense_date`, `category`, `description`, `merchant`, `amount_inr`, `payment_mode`, `is_recurring`, `need_type` *(derived/lookup candidates noted)*, `linked_asset` | `record_id` | `user_id` → User; `linked_asset` (mapped to `asset_id`, nullable) → Asset; optional `category` → ExpenseCategory |
| **Asset** | Strong Entity (or Weak under User if composite-keyed) | **Confirmed** | Represents personal belongings owned by a user (`95` distinct user-asset instances across `25` users) | `reference_asset`, `asset_category`, `asset_purchase_date`, `asset_purchase_price_inr`, `asset_condition`, `last_service_date`, `warranty_period_months`, `warranty_end_date` | Surrogate `asset_id` (recommended) or composite `(user_id, reference_asset)` in current sample | `user_id` → User |
| **Document** | Strong Entity (or Weak under User if composite-keyed) | **Confirmed** | Represents official/personal documents tracked per user (`125` distinct user-document pairs) | `document_type`, `document_issue_date`, `document_expiry_date` *(plus derived `document_status`, `days_to_document_expiry`)* | Surrogate `document_id` (recommended) or composite `(user_id, document_type)` in current sample | `user_id` → User |
| **Bill / Payment Obligation** | Strong Entity / Role of Transaction | **Proposed (Requires Phase 2 Validation)** | Represents recurring or scheduled payment obligations with due dates and settlement status (`264` recurring rows; `1,100` rows carry `due_date`/`payment_status`) | `due_date`, `payment_status`, `is_recurring`, `amount_inr`, `category`, `merchant` *(and derived `days_to_due`)* | Surrogate `bill_id` (or unified with `record_id` if 1:1 with Transaction) | `user_id` → User; optional `record_id` → Expense/Transaction |
| **Reminder** | Strong Entity / Role of Transaction | **Proposed (Requires Phase 2 Validation)** | Represents deadline reminders and priority flags coupled to obligations (`1,100` rows carry `reminder_priority` & `reminder_status`) | `due_date`, `reminder_priority`, `reminder_status`, `description` | Surrogate `reminder_id` (or unified/linked 1:1 with Transaction/Bill in dataset) | `user_id` → User; optional `record_id` / `bill_id` |
| **Expense Category (Lookup)** | Lookup / Reference Entity | **Proposed (Optional Lookup)** | Standardizes `15` transaction categories and their `need_type` (`Essential` / `Non-Essential`) and `is_recurring` (`Yes` / `No`) classification | `category`, `need_type`, `is_recurring` | `category` (or `category_id`) | None |
| **Asset Maintenance** | Associative / Event Entity | **Proposed (Partially Represented in CSV)** | Tracks servicing events on assets. In the CSV, `last_service_date` is a single summary attribute on Asset, while `64` rows in `category = 'Maintenance'` record service expenses linked to assets | `last_service_date` (on Asset); `record_id`, `expense_date`, `description`, `amount_inr`, `linked_asset` (for Maintenance category rows) | Surrogate `maintenance_id` (if modeled separately as in application SQL) | `user_id` → User; `asset_id` → Asset |

---

## 3. Detailed Evidence & Distinction (Confirmed vs. Proposed)

### 3.1 Confirmed Entities (Directly Supported by Unique Keys & Attribute Clusters in CSV)
1. **User (`25` instances):**
   - `user_id` (`U001`–`U025`) uniquely determines `user_name`, `age_group`, `city`, `occupation`, and `monthly_income_inr` across all `1,100` rows (`0` violations).
   - Entity Type: **Strong Entity** (exists independently of transactions, assets, or documents).
2. **Expense / Transaction (`1,100` instances):**
   - `record_id` (`E0001`–`E1100`) is 100% unique and non-null across all `1,100` rows.
   - Each row captures a concrete financial event with `expense_date`, `category`, `amount_inr`, optional `description`, `merchant`, `payment_mode`, and optional `linked_asset` (`322` asset-linked, `778` `'General'`).
   - Entity Type: **Strong Entity** (uniquely identified by `record_id`).
3. **Asset (`95` distinct `(user_id, reference_asset)` instances):**
   - Across `25` users and `6` generic asset types (`Bike`, `Car`, `Laptop`, `Smartphone`, `Home Wi-Fi Router`, `Air Conditioner`), there are `95` distinct user-owned assets (`25` of `25` users own multiple assets).
   - `(user_id, reference_asset)` uniquely determines `asset_category`, `asset_purchase_date`, `asset_purchase_price_inr`, `asset_condition`, `last_service_date`, `warranty_period_months`, and `warranty_end_date` (`0` violations).
   - Entity Type: **Weak Entity** if keyed by `(user_id, reference_asset)` (because `reference_asset` alone is non-unique across users); **Strong Entity** if assigned a surrogate key `asset_id` in Phase 2/4.
4. **Document (`125` distinct `(user_id, document_type)` instances):**
   - Across `25` users and `7` document types (`Driving Licence`, `Passport`, `Health Insurance Policy`, `PUC Certificate`, `Vehicle Insurance Policy`, `Student ID Card`, `Rent Agreement`), there are `125` distinct user-document records.
   - `(user_id, document_type)` uniquely determines `document_issue_date` and `document_expiry_date` (`0` violations).
   - Entity Type: **Weak Entity** if keyed by `(user_id, document_type)`; **Strong Entity** if assigned a surrogate key `document_id`.

### 3.2 Proposed Entities (Require Phase 2 Design Decision)
1. **Bill / Payment Obligation & Reminder:**
   - In the CSV, `payment_status` and `reminder_status` have a **strict 1:1 mapping** (`Paid` ↔ `Completed`: `1,068`; `Overdue` ↔ `Overdue`: `24`; `Pending` ↔ `Open`: `8`), and non-recurring rows (`836`) always have `due_date = expense_date` (`days_to_due = 0`) and `payment_status = 'Paid'`. Only recurring rows (`264`) have `due_date > expense_date` (`days_to_due` from `5` to `20`), including all `24` `Overdue` and `8` `Pending` rows.
   - Therefore, in the CSV alone, Bills and Reminders do **not** have their own independent IDs (`bill_id` / `reminder_id`) or independent life cycles—they are embedded 1:1 with each `record_id` row. However, in the **LifeDesk application domain** (`sql/database_schema.sql`), Bills and Reminders are distinct entities (`bills`, `reminders`). Phase 2 must decide whether to model them as separate entities seeded from the dataset or as optional 1:0..1 extensions of Transaction.
2. **Expense Category (Lookup Entity):**
   - Empirically, `category` (`15` distinct values) uniquely determines both `need_type` and `is_recurring` (`0` violations). Modeling `ExpenseCategory` as a **Lookup/Reference Entity** eliminates transitive dependency in Phase 3.
3. **Maintenance (Event / Associative Entity):**
   - In the CSV, `last_service_date` is a single date per `(user_id, reference_asset)`, while `64` rows in `expenses` have `category = 'Maintenance'` (all linked to `Air Conditioner`, `Bike`, `Car`, `Laptop`, or `Smartphone`). Thus, `Maintenance` is partially represented as a subset of `Expense` rows plus `last_service_date` on `Asset`.

---

## 4. Relational Key Terminology

- **Super Key:** Any attribute or set of attributes that uniquely identifies every tuple in a relation (e.g., `{record_id}`, `{record_id, user_id}`, `{user_id, user_name}` in the Users relation).
- **Candidate Key:** A minimal super key—no proper subset of attributes can be removed without losing uniqueness (e.g., `{record_id}` for Transactions; `{user_id}` for Users; `{user_id, reference_asset}` for Assets in the dataset).
- **Primary Key (PK):** The single candidate key chosen by the database designer to uniquely identify tuples in a table (`record_id`, `user_id`, etc.). Must be `NOT NULL`, unique, and immutable.
- **Alternate Key:** Any candidate key not selected as the primary key (e.g., `user_name` would be an alternate key *only if* a business rule guaranteed unique names—which is **not** valid in real systems).
- **Composite Key:** A primary or candidate key consisting of two or more attributes combined (e.g., `(user_id, reference_asset)` or `(user_id, document_type)`).
- **Foreign Key (FK):** An attribute (or attribute set) in one relation that references the primary key (or candidate key) of another (or same) relation to enforce referential integrity (e.g., `user_id` in Transactions referencing `Users(user_id)`).

---

## 5. Candidate Key & Primary Key Analysis Table

| Entity / Record Type | Candidate Key | Unique in CSV? | NULL Present? | Suitable as PK? | Reason |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Flat Dataset Row / Transaction** | `record_id` | **Yes** (`1,100 / 1,100`) | No (`0`) | **Yes** | Unique, non-null, stable sequential ID (`E0001`–`E1100`) for every transaction row. |
| **User** | `user_id` | **Yes** (`25 / 25` users; repeats across `1,100` flat rows) | No (`0`) | **Yes** (for `Users` entity) | Uniquely and stably identifies each of the `25` users (`U001`–`U025`); not unique in the unnormalized flat CSV. |
| **User** | `user_name` | **Empirically Yes** (`25 / 25` in sample) | No (`0`) | **No** | Empirical uniqueness in a 25-user sample is **not** a valid business constraint; real users can have identical names, and names can change. |
| **Asset** | `reference_asset` | **No** (`6` unique values across `95` asset instances) | No (`0`) | **No** | Generic labels (`Bike`, `Car`, `Laptop`, etc.) are shared across multiple users with different purchase dates and prices. |
| **Asset** | `linked_asset` | **No** (`7` unique values; `778` `'General'`) | No (`0` string `'General'` used) | **No** | Not an asset identifier; `'General'` is a placeholder for unlinked transactions (`778` rows). |
| **Asset** | `(user_id, reference_asset)` | **Yes** (`95 / 95` distinct user-asset instances) | No (`0`) | **Conditionally Yes** (Surrogate `asset_id` preferred) | Uniquely identifies all `95` user-owned assets in the CSV, **assuming** one asset per generic type per user. A surrogate `asset_id` is safer for real-world multi-bike/multi-laptop support. |
| **Document** | `document_type` | **No** (`7` unique values across `125` user documents) | No (`0`) | **No** | Generic document type names repeat across all `25` users. |
| **Document** | `(user_id, document_type)` | **Yes** (`125 / 125` distinct user-document instances) | No (`0`) | **Conditionally Yes** (Surrogate `document_id` preferred) | Uniquely identifies all `125` user-owned documents in the CSV, **assuming** at most one active document per type per user. Surrogate `document_id` supports renewals/multiple policies. |
| **Expense Category** | `category` | **Yes** (`15 / 15` distinct categories) | No (`0`) | **Yes** (or surrogate `category_id`) | Uniquely identifies each category (`Groceries`, `Rent`, etc.) and determines `need_type` and `is_recurring` in the dataset. |
