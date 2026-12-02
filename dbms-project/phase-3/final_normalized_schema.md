# Phase 3 — Final Normalized Relational Schema

**Course:** Database Management Systems (`SC2110`)  
**Project:** LifeDesk – Your Personal Management System  
**Phase:** Phase 3 — Database Normalization  
**Scope Note:** Pure relational schema notation (no SQL `CREATE TABLE` or `INSERT` statements).

---

## 1. Final Normalized Relations (7 Relations — All in 3NF & BCNF)

### 1.1 `USER`
```text
USER(
  user_id [PK],
  user_name,
  age_group,
  city,
  occupation,
  monthly_income_inr
)
```
- **Primary Key (PK):** `user_id`
- **Candidate Key(s):** `{user_id}` *(Note: `user_name` excluded as real-world CK)*
- **Foreign Key(s):** None
- **Unique Attributes:** `user_id`
- **Functional Dependencies:** `user_id → {user_name, age_group, city, occupation, monthly_income_inr}`
- **Final Normal Form:** **BCNF**

---

### 1.2 `EXPENSE_CATEGORY`
```text
EXPENSE_CATEGORY(
  category_id [PK],
  category_name [UK],
  need_type,
  is_recurring
)
```
- **Primary Key (PK):** `category_id`
- **Candidate Key(s):** `{category_id}`, `{category_name}`
- **Alternate Key / Unique Key (UK):** `category_name`
- **Foreign Key(s):** None
- **Functional Dependencies:** `category_id → {category_name, need_type, is_recurring}`; `category_name → {category_id, need_type, is_recurring}`
- **Final Normal Form:** **BCNF**

---

### 1.3 `EXPENSE`
```text
EXPENSE(
  record_id [PK],
  user_id [FK -> USER.user_id],
  category_id [FK -> EXPENSE_CATEGORY.category_id],
  asset_id [FK -> ASSET.asset_id, NULLABLE],
  expense_date,
  description [NULLABLE],
  merchant [NULLABLE],
  amount_inr,
  payment_mode [NULLABLE],
  due_date,
  payment_status
)
```
- **Primary Key (PK):** `record_id`
- **Candidate Key(s):** `{record_id}`
- **Foreign Key(s):**
  - `user_id` → `USER(user_id)` (Mandatory / Not Null)
  - `category_id` → `EXPENSE_CATEGORY(category_id)` (Mandatory / Not Null)
  - `asset_id` → `ASSET(asset_id)` (Optional / **Nullable**; `'General'` in CSV maps to `NULL`)
- **Unique Attributes:** `record_id`
- **Functional Dependencies:** `record_id → {user_id, category_id, asset_id, expense_date, description, merchant, amount_inr, payment_mode, due_date, payment_status}`
- **Final Normal Form:** **BCNF**

---

### 1.4 `ASSET_TYPE`
```text
ASSET_TYPE(
  asset_type_id [PK],
  reference_asset [UK],
  asset_category
)
```
- **Primary Key (PK):** `asset_type_id`
- **Candidate Key(s):** `{asset_type_id}`, `{reference_asset}`
- **Alternate Key / Unique Key (UK):** `reference_asset`
- **Foreign Key(s):** None
- **Functional Dependencies:** `asset_type_id → {reference_asset, asset_category}`; `reference_asset → {asset_type_id, asset_category}`
- **Final Normal Form:** **BCNF**

---

### 1.5 `ASSET`
```text
ASSET(
  asset_id [PK],
  user_id [FK -> USER.user_id],
  asset_type_id [FK -> ASSET_TYPE.asset_type_id],
  asset_purchase_date,
  asset_purchase_price_inr,
  asset_condition,
  last_service_date [NULLABLE],
  warranty_period_months,
  warranty_end_date
)
```
- **Primary Key (PK):** `asset_id`
- **Candidate Key(s):** `{asset_id}`
- **Foreign Key(s):**
  - `user_id` → `USER(user_id)` (Mandatory / Not Null)
  - `asset_type_id` → `ASSET_TYPE(asset_type_id)` (Mandatory / Not Null)
- **Unique Attributes:** `asset_id`
- **Functional Dependencies:** `asset_id → {user_id, asset_type_id, asset_purchase_date, asset_purchase_price_inr, asset_condition, last_service_date, warranty_period_months, warranty_end_date}` *(see `warranty_end_date` override assumption)*
- **Final Normal Form:** **BCNF**

---

### 1.6 `DOCUMENT`
```text
DOCUMENT(
  document_id [PK],
  user_id [FK -> USER.user_id],
  document_type,
  document_issue_date,
  document_expiry_date
)
```
- **Primary Key (PK):** `document_id`
- **Candidate Key(s):** `{document_id}`
- **Foreign Key(s):** `user_id` → `USER(user_id)` (Mandatory / Not Null)
- **Unique Attributes:** `document_id`
- **Functional Dependencies:** `document_id → {user_id, document_type, document_issue_date, document_expiry_date}`
- **Final Normal Form:** **BCNF**

---

### 1.7 `REMINDER`
```text
REMINDER(
  reminder_id [PK],
  record_id [FK -> EXPENSE.record_id],
  reminder_priority,
  reminder_status
)
```
- **Primary Key (PK):** `reminder_id`
- **Candidate Key(s):** `{reminder_id}`
- **Foreign Key(s):** `record_id` → `EXPENSE(record_id)` (Mandatory / Not Null)
- **Unique Attributes:** `reminder_id`
- **Functional Dependencies:** `reminder_id → {record_id, reminder_priority, reminder_status}`
- **Final Normal Form:** **BCNF**

---

## 2. Phase 2 to Phase 3 Design Reconciliation

**Consistency Check Result:** **100% Aligned — Zero Contradictions.**
- All `7` finalized Phase 2 entities (`USER`, `EXPENSE_CATEGORY`, `EXPENSE`, `ASSET_TYPE`, `ASSET`, `DOCUMENT`, `REMINDER`) and all `42` stored attributes match `Phase_2_Deliverables/LifeDesk_ER_Diagram.png` and `Phase_2_Deliverables/Phase_2_Entity_Attributes.xlsx` identically.
- All `9` derived/snapshot attributes (`month`, `weekday`, `fiscal_quarter`, `income_spent_pct`, `days_to_due`, `warranty_status`, `days_to_warranty_expiry`, `document_status`, `days_to_document_expiry`) remain excluded from base tables.
- Optional extensions (`BILL`, `MAINTENANCE`) remain excluded from the core dataset schema.
- **One Subtle Reconciliation Note (Needs Confirmation):** `warranty_end_date` is kept in `ASSET` per Phase 2; if strict formula derivation (`asset_purchase_date + warranty_period_months`) is preferred over manual warranty overrides, it can be converted to a derived/generated column in Phase 4 without altering the rest of the schema.
