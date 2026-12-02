# Phase 2 — Database Design Decisions, Assumptions & Unresolved Questions

**Project Title:** LifeDesk – Your Personal Management System  
**Course:** Database Management Systems (DBMS)  
**Phase:** Phase 2 — ER Diagram and Database Design  
**Dataset Reference:** `lifedesk_dataset.csv` (`1,100` records, `40` attributes, `25` users, `95` assets, `125` documents)

---

## 1. Core Model Summary

- **Finalized Core Entities (7):** `USER`, `EXPENSE_CATEGORY`, `EXPENSE`, `ASSET_TYPE`, `ASSET`, `DOCUMENT`, `REMINDER`
- **Excluded Optional Extensions (2):** `BILL`, `MAINTENANCE` *(supported in the existing Supabase web application, but excluded from the core dataset-driven ER model due to insufficient independent attributes/identifiers in the CSV)*
- **Finalized Core Relationships (7):**
  1. `USER` — `records` → `EXPENSE` (`1:N`)
  2. `EXPENSE_CATEGORY` — `classifies` → `EXPENSE` (`1:N`)
  3. `USER` — `owns` → `ASSET` (`1:N`)
  4. `ASSET_TYPE` — `categorizes` → `ASSET` (`1:N`)
  5. `ASSET` — `incurs` → `EXPENSE` (`1:N`, optional on `EXPENSE` via nullable `asset_id`)
  6. `USER` — `holds` → `DOCUMENT` (`1:N`)
  7. `EXPENSE` — `triggers` → `REMINDER` (`1:N`)

---

## 2. Detailed Database Design Decisions (12 Core Decisions)

### Decision 1: Why `USER` is a Separate Entity
- **Observation:** In `lifedesk_dataset.csv`, `25` unique users (`U001`–`U025`) repeat across `1,100` rows (`1,075` duplicate repetitions of `user_name`, `age_group`, `city`, `occupation`, and `monthly_income_inr`).
- **Decision:** Extract `USER` as a strong independent entity with `user_id` as Primary Key.
- **Justification:** Storing user demographics and income on every expense row causes severe **insertion, update, and deletion anomalies** (e.g., changing a user's city or monthly income requires updating `35`–`60` rows; a new user with zero expenses cannot be registered). Also, `user_name` is explicitly **rejected** as a candidate key because uniqueness across 25 synthetic users is only an empirical sample artifact—real-world names are non-unique and mutable.

### Decision 2: Why `EXPENSE` is a Separate Entity
- **Observation:** Each of the `1,100` rows represents a distinct financial event uniquely identified by `record_id` (`E0001`–`E1100`).
- **Decision:** Model `EXPENSE` as the central transaction entity keyed by `record_id`, referencing `USER` (`user_id`), `EXPENSE_CATEGORY` (`category_id`), and optionally `ASSET` (`asset_id`).
- **Justification:** Separates transaction-level attributes (`expense_date`, `description`, `merchant`, `amount_inr`, `payment_mode`, `due_date`, `payment_status`) from static user, asset, and document attributes.

### Decision 3: Why `EXPENSE_CATEGORY` is Separated from `EXPENSE`
- **Observation:** Phase 1 verified the functional dependency `category → {need_type, is_recurring}` across all `15` categories with `0` violations (`Internet`, `Rent`, `Mobile Recharge`, `Insurance`, `Electricity` are always `Essential` + `Yes`; `Dining Out`, `Entertainment`, `Shopping`, `Other` are always `Non-Essential` + `No`; remaining `6` categories are `Essential` + `No`).
- **Decision:** Extract `EXPENSE_CATEGORY` (`category_id` PK, `category_name` UQ, `need_type`, `is_recurring`).
- **Justification:** Eliminates transitive dependency `record_id → category_name → {need_type, is_recurring}`, enforces consistent category metadata, and uses surrogate `category_id` for compact foreign-key joins and safe category renaming.
- **Assumption (Needs Confirmation):** Assumes `is_recurring` and `need_type` are determined by category. In the existing `sql/schema.sql`, `expenses.is_recurring` was placed on individual expense rows. If a user may mark an ad-hoc category (e.g., `Education` tuition) as recurring, `is_recurring` should be moved/overridden on `EXPENSE`.

### Decision 4: Why `ASSET` and `ASSET_TYPE` are Separate Entities
- **Observation:** Across `1,100` rows, there are `95` distinct `(user_id, reference_asset)` asset instances spanning `6` generic asset names (`Bike`, `Car`, `Laptop`, `Smartphone`, `Home Wi-Fi Router`, `Air Conditioner`). Phase 1 proved two critical facts:
  1. `reference_asset → asset_category` holds (`6` asset names → `4` categories: `Vehicle`, `Electronics`, `Networking`, `Appliance`) with `0` violations.
  2. `reference_asset` alone does **not** determine `asset_purchase_date`, `asset_purchase_price_inr`, `asset_condition`, or warranty dates (`6/6` asset types fail across users).
  3. `(user_id, reference_asset)` happens to be unique in the 95-asset sample only because each synthetic user owns at most one asset of each generic name.
- **Decision:** Separate `ASSET_TYPE` (`asset_type_id` PK, `reference_asset` UQ, `asset_category`) from `ASSET` (`asset_id` surrogate PK, `user_id` FK, `asset_type_id` FK, purchase/condition/service/warranty attributes).
- **Justification:**
  - Separating `ASSET_TYPE` removes the transitive dependency `asset_id → reference_asset → asset_category` and prevents repeating `'Vehicle'` / `'Electronics'` across rows.
  - Using surrogate `asset_id` on `ASSET` (instead of `(user_id, reference_asset)`) reflects real-world business rules where one user may own multiple laptops, smartphones, or bikes.
  - Extracting `ASSET` out of flat transaction rows also prevents the portfolio summation bug (unnormalized CSV sum = `₹548,315,900.00` across `1,100` rows vs. true unique asset portfolio value across `95` assets).

### Decision 5: Why `DOCUMENT` Needs Its Own Surrogate Primary Key (`document_id`)
- **Observation:** The CSV contains `125` distinct `(user_id, document_type)` pairs across `25` users and `7` document types.
- **Decision:** Introduce surrogate Primary Key `document_id` on `DOCUMENT` instead of composite key `(user_id, document_type)`.
- **Justification:** Sample uniqueness (`125/125`) is an artifact of the synthetic generator assigning at most one document per type to each user. In reality, a user can hold multiple documents of the same `document_type` (e.g., two Health Insurance Policies, Vehicle Insurance for two vehicles, or archived + renewed Passports). Surrogate `document_id` guarantees entity integrity without restricting multiplicity.

### Decision 6: Why `EXPENSE` Has a Nullable `asset_id` Foreign Key
- **Observation:** Of the `1,100` expense rows, `322` records across `7` categories (`Fuel`, `Mobile Recharge`, `Internet`, `Maintenance`, `Insurance`, `Electricity`, `Education`) are linked to a user asset (`linked_asset` matches `(user_id, reference_asset)` in all `322` cases), while `778` records (`Groceries`, `Dining Out`, `Rent`, `Shopping`, `Entertainment`, `Transport`, `Healthcare`, `Other`, plus some `Education`/`Electricity`) are unlinked.
- **Decision:** Model `asset_id` on `EXPENSE` as a **nullable Foreign Key** referencing `ASSET(asset_id)` (`0..1` optional participation on `EXPENSE`).
- **Justification:** Allows asset-related expenditures (fuel, repairs, broadband, insurance) to be traced directly to the asset that incurred them while allowing general daily expenses (`778` rows) to exist without forcing an asset association.

### Decision 7: Why `'General'` is Represented as `NULL` Rather Than a Fake `ASSET` Record
- **Observation:** The flat CSV uses the string literal `'General'` in `linked_asset` for `778` unlinked transactions.
- **Decision:** Represent `'General'` as `NULL` in `EXPENSE.asset_id` rather than inserting a dummy `'General'` asset row.
- **Justification:**
  1. A dummy `'General'` row in `ASSET` violates entity semantics (it is not a purchased belonging with a purchase date, price, condition, or warranty).
  2. It pollutes `COUNT(asset_id)` and `ASSET` portfolio queries.
  3. Standard SQL relational modeling represents optional participation ("not applicable") with `NULL`.

### Decision 8: Why `REMINDER` Has a `1:N` Relationship with `EXPENSE` (Not `1:1`)
- **Observation:** In `lifedesk_dataset.csv`, every row (`1,100/1,100`) carries `reminder_priority` (`High`/`Medium`/`Low`) and `reminder_status` (`Completed`/`Open`/`Overdue`), coupled 1:1 with `payment_status` (`Paid↔Completed: 1068`, `Overdue↔Overdue: 24`, `Pending↔Open: 8`).
- **Decision:** Model `EXPENSE` — `REMINDER` as **`1:N`** (`REMINDER` holds `reminder_id` PK and `record_id` FK; `EXPENSE` participation is partial `0..N`, `REMINDER` participation is total `1..1` in the dataset-aligned core model).
- **Justification:**
  - A strict `1:1` relationship would permanently prevent a user from scheduling multiple alerts for one expense/due bill (e.g., 7-day advance notice + due-day reminder + overdue escalation), and `1:1` merges are often unnecessary when reminder workflows evolve independently.
  - A `1:N` relationship **losslessly represents** the CSV's `1` reminder per expense row while remaining extensible for real-world multi-reminder notifications.
  - *Alternative noted:* In the live LifeDesk web app (`public.reminders`), reminders are independent user tasks (`user_id` FK, `title`, `due_date`) not tied to `record_id`. Linking `REMINDER` to `USER` directly (nullable `record_id`) is documented as an application-integration option (**Needs Confirmation**).

### Decision 9: Why `BILL` is Excluded from the Core Dataset ER Model (Optional Application Extension)
- **Observation:** The CSV contains `due_date`, `payment_status`, and `is_recurring` on expense rows (`264` recurring rows have `due_date > expense_date`, including `24` `Overdue` and `8` `Pending`; `836` non-recurring rows have `due_date = expense_date` and `payment_status = 'Paid'`), but **zero** independent bill identifiers (`bill_id`), bill titles (`bill_name`), or unlinked bill records.
- **Decision:** **Exclude `BILL`** from the core dataset ER model; keep `due_date` and `payment_status` on `EXPENSE`, and document `BILL` (`public.bills` in Supabase) as an **Optional Application Extension**.
- **Justification:** Forcing a separate `BILL` entity from the CSV would either duplicate `EXPENSE` 1:1 without new key attributes or require inventing attributes (`bill_name`) absent from the dataset. In future application-driven expansion, `BILL` can manage upcoming unpaid invoices prior to creating a settled `EXPENSE` entry.

### Decision 10: Why `MAINTENANCE` is Excluded from the Core Dataset ER Model (Optional Application Extension)
- **Observation:** The CSV stores a single `last_service_date` and `asset_condition` per `ASSET` (`95` assets) and records `64` maintenance payments inside `EXPENSE` (`category = 'Maintenance'`, linked via `linked_asset`). It lacks `maintenance_id`, service technician/vendor details separate from `EXPENSE.merchant`, or multi-event historical repair logs outside `EXPENSE`.
- **Decision:** **Exclude `MAINTENANCE`** from the core dataset ER model; retain `last_service_date` and `asset_condition` on `ASSET` and maintenance expenditures in `EXPENSE`, while documenting `MAINTENANCE` (`public.maintenance` in Supabase) as an **Optional Application Extension**.
- **Justification:** Creating a separate table with only `last_service_date` (1 row per asset) adds zero normalization benefit and creates redundant 1:1 fragmentation.

### Decision 11: Why Derived Attributes Are Excluded from Stored Core Attributes
- **Observation:** `9` attributes in the CSV are deterministically calculated (`month`, `weekday`, `fiscal_quarter`, `income_spent_pct`, `days_to_due`, `warranty_status`, `days_to_warranty_expiry`, `document_status`, `days_to_document_expiry`), with snapshot countdowns frozen to **`2026-10-20`** and a **`90`-day** `'Expiring Soon'` threshold.
- **Decision:** Exclude all `9` derived attributes from stored ER entity tables; compute them dynamically at query/view/application time.
- **Note on `warranty_end_date`:** Although `warranty_end_date` equals `asset_purchase_date + warranty_period_months` in all `95` CSV assets (`0` violations), it is **retained as a stored attribute** on `ASSET` because real-world extended warranties, prorated plans, or calendar-day policies can deviate from simple month addition (or may be stored as a persisted generated column in Phase 4).
- **Justification:** Storing snapshot countdowns (`days_to_warranty_expiry`, `document_status`) causes immediate staleness after `2026-10-20` and introduces update anomalies if `expense_date`, `amount_inr`, or `monthly_income_inr` changes.

### Decision 12: How the Proposed ER Model Eliminates Redundancy and Anomalies
- **Eliminates Data Duplication:** `25` user profiles are stored `25` times instead of `1,100` times; `95` assets are stored `95` times instead of `1,100` times; `125` documents are stored `125` times instead of `1,100` times; `15` categories and `6` asset types are stored once in lookup entities.
- **Prevents Insertion Anomalies:** A new user can register without recording an expense; a new asset or document can be logged independently of transactions.
- **Prevents Update Anomalies:** Updating a user's `city` or `monthly_income_inr`, or an asset's `asset_condition`, modifies a single row rather than dozens of expense records.
- **Prevents Deletion Anomalies:** Deleting an erroneous expense row does not erase the user's profile, owned asset record, or document expiry record.

---

## 3. Assumptions & Unresolved Questions (Marked: Needs Confirmation)

| ID | Topic | Assumption / Question | Status |
| :--- | :--- | :--- | :--- |
| **Q1** | Standalone vs. Expense-Linked `REMINDER` | Core ER links `REMINDER` to `EXPENSE(record_id)`. Should `REMINDER` also carry a direct `user_id` FK and allow `record_id = NULL` so standalone tasks (like in the Supabase web app) are supported? | **Needs Confirmation** |
| **Q2** | `is_recurring` Granularity | Currently placed on `EXPENSE_CATEGORY` (supported by FD `category_name → is_recurring` in CSV). Should individual `EXPENSE` rows also allow overriding `is_recurring` (matching `sql/schema.sql`)? | **Needs Confirmation** |
| **Q3** | `'Expiring Soon'` Threshold (`30` vs `90` days) | The CSV dataset uses `<= 90` days for `warranty_status` and `document_status` as of `2026-10-20`, whereas `src/js/utils/formatters.js` uses `<= 30` days. Which rule is canonical for dynamic SQL views in Phase 4? | **Needs Confirmation** |
| **Q4** | Pre-Purchase Asset Expenses (`8` CSV rows) | Eight rows (`E0024`, `E0046`, `E0131`, `E0150`, `E0234`, `E0239`, `E0390`, `E0788`) have `expense_date < asset_purchase_date`. Should Phase 4 import preserve these rows without a strict cross-table date trigger? | **Needs Confirmation** |
| **Q5** | Application-Only Fields (`email`, `notes`, `file_path`, `Income` type) | Should Phase 3/4 support only the `40` CSV attributes, or unify with the extra Supabase web app attributes (`profiles.email`, `expenses.type`, `documents.file_path/file_name/file_type`)? | **Needs Confirmation** |
| **Q6** | Student / Team Cover Page Metadata | Cover page includes team names & PRNs found in `index.html` (`Sihab Shaikh - SCFU425037`, `Sagar Chityal - SCFU425049`, `MD Razi Attar - SCFU425051`) with placeholders for Faculty Name / Division / Academic Year. | **Needs Confirmation** |
