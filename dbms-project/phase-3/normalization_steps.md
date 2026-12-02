# Phase 3 — Step-by-Step Normalization Record (UNF → BCNF)

**Course:** Database Management Systems (`SC2110`)  
**Project:** LifeDesk – Your Personal Management System  
**Phase:** Phase 3 — Database Normalization  
**Source Foundation:** `lifedesk_dataset.csv` (`1,100` rows, `40` columns), Phase 1 Reports, Phase 2 ER Model (`7` Core Entities)

---

## Step 0: Unnormalized Form (UNF) — Original Flat Relation

### Original Relation
`LIFEDESK_FLAT` (`40` columns, `1,100` rows, Candidate Key: `record_id`):

```text
LIFEDESK_FLAT(
  record_id [PK],
  user_id, user_name, age_group, city, occupation, monthly_income_inr,
  expense_date, month, category, description, merchant, amount_inr, payment_mode,
  is_recurring, need_type, linked_asset, payment_status, due_date,
  reminder_priority, reminder_status, weekday, fiscal_quarter,
  income_spent_pct, days_to_due,
  reference_asset, asset_category, asset_purchase_date, asset_purchase_price_inr,
  asset_condition, last_service_date, warranty_period_months, warranty_end_date,
  warranty_status, days_to_warranty_expiry,
  document_type, document_issue_date, document_expiry_date,
  document_status, days_to_document_expiry
)
```

### Observed Problems in UNF
- **Severe Multi-Entity Repetition:** `25` users repeat across `1,100` rows (`1,075` redundant copies); `95` user assets repeat `1,005` extra times; `125` user documents repeat `975` extra times; `15` categories and `6` asset types repeat continuously.
- **9 Derived Snapshot Columns Stored Statically:** `month`, `weekday`, `fiscal_quarter`, `income_spent_pct`, `days_to_due`, `warranty_status`, `days_to_warranty_expiry`, `document_status`, `days_to_document_expiry` (frozen to `2026-10-20`).
- **Insertion / Update / Deletion Anomalies:** Cannot add a new user/asset/document without a dummy expense; changing `U001`'s `city` or `monthly_income_inr` requires editing `57` rows; deleting all expenses for `U002` erases `U002`'s profile, assets, and documents.

---

## Step 1: First Normal Form (1NF)

### 1NF Conditions Checked
1. **Atomic values:** Verified across all `1,100 × 40 = 44,000` cells—zero multi-valued lists, comma-separated arrays, or nested sub-relations exist.
2. **No repeating column groups:** No `expense_1/expense_2` or `asset_1/asset_2` columns.
3. **Unique row identifier:** `record_id` (`E0001`..`E1100`) is 100% unique (`1,100/1,100`) and non-null.

### 1NF Action & Validated Relation
`LIFEDESK_FLAT` **already satisfies 1NF**. At this stage, we also apply the Phase 2 derived-attribute policy by separating the `9` snapshot/calculated columns from stored base attributes (computed dynamically via views/expressions) and confirming nullable attributes (`description`, `merchant`, `payment_mode`):

```text
LIFEDESK_1NF(
  record_id [PK],
  user_id, user_name, age_group, city, occupation, monthly_income_inr,
  expense_date, category, description [NULL], merchant [NULL], amount_inr,
  payment_mode [NULL], is_recurring, need_type, linked_asset, payment_status, due_date,
  reminder_priority, reminder_status,
  reference_asset, asset_category, asset_purchase_date, asset_purchase_price_inr,
  asset_condition, last_service_date, warranty_period_months, warranty_end_date,
  document_type, document_issue_date, document_expiry_date
)
```
*(Excluded Derived Attributes: `month`, `weekday`, `fiscal_quarter`, `income_spent_pct`, `days_to_due`, `warranty_status`, `days_to_warranty_expiry`, `document_status`, `days_to_document_expiry`.)*

---

## Step 2: Second Normal Form (2NF)

### 2NF Condition
- Must satisfy 1NF, and **no non-prime attribute may be partially dependent on any proper subset of a candidate key**.

### Rigorous 2NF Evaluation
1. **Single-Attribute Key Analysis on `LIFEDESK_1NF`:**
   - The sole candidate key of `LIFEDESK_1NF` is `{record_id}` (a single attribute).
   - A single-attribute candidate key has **no non-empty proper subsets**, so mathematically **no partial dependency can exist** on `{record_id}`!
   - Thus, `LIFEDESK_1NF` **already satisfies 2NF** (`LIFEDESK_2NF = LIFEDESK_1NF`). The multi-entity dependencies (`user_id → user_*`, `category → need_type, is_recurring`, etc.) are **transitive dependencies** (`record_id → determinant → non-key attributes`), which are formally eliminated in **3NF**.
2. **Note on Sample Composite Keys (Why Surrogate Keys Prevent 2NF Violations):**
   - If an asset sub-relation were keyed by the sample composite key `(user_id, reference_asset)`, then `reference_asset → asset_category` would be a **partial dependency** (2NF violation). Using the Phase 2 surrogate key `asset_id` makes `asset_id → reference_asset → asset_category` a transitive dependency resolved cleanly in 3NF via `ASSET_TYPE`.

### Resulting 2NF Relation
```text
LIFEDESK_2NF = LIFEDESK_1NF (keyed by single-attribute PK: record_id)
```

---

## Step 3: Third Normal Form (3NF)

### 3NF Condition
- Must satisfy 2NF, and **no non-prime attribute is transitively dependent on any candidate key** (for every non-trivial FD $X \rightarrow A$, $X$ is a superkey OR $A$ is a prime attribute).

### 3NF Decompositions Performed

#### Decomposition 3.1 — Extract `USER` (Eliminates `record_id → user_id → {user_name, age_group, city, occupation, monthly_income_inr}`)
- **Original:** `LIFEDESK_2NF`
- **Transitive Dependency:** `record_id → user_id` and `user_id → {user_name, age_group, city, occupation, monthly_income_inr}` (FD2, `0` violations across `25` users).
- **Resulting Relations:**
  - `USER(user_id [PK], user_name, age_group, city, occupation, monthly_income_inr)`
  - Remaining transaction relation retains `user_id [FK → USER.user_id]`.
- **Effect:** Eliminates `1,075` duplicate user profile copies.

#### Decomposition 3.2 — Extract `EXPENSE_CATEGORY` (Eliminates `record_id → category_name → {need_type, is_recurring}`)
- **Original:** Transaction relation with `category`, `need_type`, `is_recurring`
- **Transitive Dependency:** `record_id → category` and `category → {need_type, is_recurring}` (FD3, `0` violations across `15` categories).
- **Resulting Relations (with Phase 2 surrogate `category_id`):**
  - `EXPENSE_CATEGORY(category_id [PK], category_name [UQ], need_type, is_recurring)`
  - `EXPENSE` retains `category_id [FK → EXPENSE_CATEGORY.category_id]`.
- **Effect:** Eliminates repeated `need_type`/`is_recurring` metadata across `1,100` rows.

#### Decomposition 3.3 — Extract `ASSET` and `ASSET_TYPE` (Eliminates `record_id → asset_id → ...` and `asset_id → reference_asset → asset_category`)
- **Original:** Transaction relation carrying `linked_asset`, `reference_asset`, `asset_category`, `asset_purchase_date`, `asset_purchase_price_inr`, `asset_condition`, `last_service_date`, `warranty_period_months`, `warranty_end_date`
- **Transitive Dependencies:**
  1. `record_id → asset_id → {user_id, reference_asset, asset_category, asset_purchase_date, ...}` (extracts `95` owned assets out of `1,100` transaction rows; `linked_asset = 'General'` maps to `EXPENSE.asset_id = NULL`).
  2. Inside `ASSET`: `asset_id → reference_asset → asset_category` (FD4, `6` asset types → `4` categories, `0` violations).
- **Resulting Relations (with Phase 2 surrogate keys `asset_id` and `asset_type_id`):**
  - `ASSET_TYPE(asset_type_id [PK], reference_asset [UQ], asset_category)`
  - `ASSET(asset_id [PK], user_id [FK], asset_type_id [FK], asset_purchase_date, asset_purchase_price_inr, asset_condition, last_service_date [NULL], warranty_period_months, warranty_end_date)`
  - `EXPENSE` retains nullable `asset_id [FK → ASSET.asset_id, NULL]`.
- **Effect:** Eliminates `1,005` duplicate asset rows and prevents asset portfolio value inflation (`₹548.3M` naive CSV sum vs. true `95`-asset total).

#### Decomposition 3.4 — Extract `DOCUMENT` (Eliminates `record_id → document_id → {user_id, document_type, document_issue_date, document_expiry_date}`)
- **Original:** Transaction relation carrying repeated user document attributes (`125` distinct documents across `1,100` rows)
- **Transitive Dependency:** Document attributes depend on the user's owned document (`document_id`, generalizing `(user_id, document_type)`), not on an unrelated grocery/dining `record_id`.
- **Resulting Relation:**
  - `DOCUMENT(document_id [PK], user_id [FK → USER.user_id], document_type, document_issue_date, document_expiry_date)`
- **Effect:** Eliminates `975` redundant document repetitions and enables tracking multiple documents of the same `document_type` per user.

#### Decomposition 3.5 — Separate `REMINDER` from `EXPENSE` (Eliminates `payment_status ↔ reminder_status` Coupling & Separates Alert Domain)
- **Original:** Transaction relation carrying `payment_status`, `reminder_priority`, `reminder_status`
- **Dependency / Domain Rule:** In the flat CSV, `payment_status ↔ reminder_status` is a 1:1 coupling (`Paid↔Completed`, `Pending↔Open`, `Overdue↔Overdue`), creating transitive coupling `record_id → payment_status → reminder_status` inside `EXPENSE`. Per Phase 2, `REMINDER` is separated with a `1:N` relationship from `EXPENSE` (`record_id` FK) to eliminate this coupling and support multiple reminders per expense.
- **Resulting Relations:**
  - `EXPENSE(record_id [PK], user_id [FK], category_id [FK], asset_id [FK, NULL], expense_date, description [NULL], merchant [NULL], amount_inr, payment_mode [NULL], due_date, payment_status)`
  - `REMINDER(reminder_id [PK], record_id [FK → EXPENSE.record_id], reminder_priority, reminder_status)`

### 3NF Verification
All 7 relations (`USER`, `EXPENSE_CATEGORY`, `EXPENSE`, `ASSET_TYPE`, `ASSET`, `DOCUMENT`, `REMINDER`) satisfy **3NF**.

---

## Step 4: Boyce-Codd Normal Form (BCNF)

### BCNF Condition
For every non-trivial FD $X \rightarrow Y$ in a relation $R$, **$X$ must be a superkey of $R$**.

### Evaluation Across All 7 Relations
| Relation | Candidate Key(s) | Non-Trivial FDs | Every Determinant a Superkey? | BCNF? |
| :--- | :--- | :--- | :--- | :--- |
| `USER` | `{user_id}` | `user_id → {user_name, age_group, city, occupation, monthly_income_inr}` | Yes (`{user_id}`) | **Yes (BCNF)** |
| `EXPENSE_CATEGORY` | `{category_id}`, `{category_name}` | `category_id → {category_name, need_type, is_recurring}`; `category_name → {category_id, need_type, is_recurring}` | Yes (`{category_id}`, `{category_name}`) | **Yes (BCNF)** |
| `EXPENSE` | `{record_id}` | `record_id → {all 10 other attributes}` | Yes (`{record_id}`) | **Yes (BCNF)** |
| `ASSET_TYPE` | `{asset_type_id}`, `{reference_asset}` | `asset_type_id → {reference_asset, asset_category}`; `reference_asset → {asset_type_id, asset_category}` | Yes (`{asset_type_id}`, `{reference_asset}`) | **Yes (BCNF)** |
| `ASSET` | `{asset_id}` | `asset_id → {all 8 other attributes}` *(custom `warranty_end_date` overrides allowed)* | Yes (`{asset_id}`) | **Yes (BCNF)** *(see note on `warranty_end_date`)* |
| `DOCUMENT` | `{document_id}` | `document_id → {user_id, document_type, document_issue_date, document_expiry_date}` | Yes (`{document_id}`) | **Yes (BCNF)** |
| `REMINDER` | `{reminder_id}` | `reminder_id → {record_id, reminder_priority, reminder_status}` | Yes (`{reminder_id}`) | **Yes (BCNF)** |

**Result:** No further decomposition is required—all 7 relations already satisfy **BCNF** without overlapping composite candidate keys or non-superkey determinants.
