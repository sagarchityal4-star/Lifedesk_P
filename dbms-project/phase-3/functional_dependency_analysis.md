# Phase 3 — Functional Dependency, Determinant & Candidate Key Analysis

**Course:** Database Management Systems (`SC2110`)  
**Project:** LifeDesk – Your Personal Management System  
**Phase:** Phase 3 — Database Normalization

---

## 1. Functional Dependencies Tested Against Dataset & Finalized Model

| FD ID | Relation / Context | Functional Dependency ($X \rightarrow Y$) | Empirical Check (`1,100` rows) | Status & Business Validity |
| :--- | :--- | :--- | :--- | :--- |
| **FD1** | `LIFEDESK_1NF` / `EXPENSE` | `record_id → {user_id, category_id, asset_id, expense_date, description, merchant, amount_inr, payment_mode, due_date, payment_status}` | `0` violations (`1,100` unique IDs) | **Verified & Business Rule** |
| **FD2** | `USER` | `user_id → {user_name, age_group, city, occupation, monthly_income_inr}` | `0` violations (`25` users) | **Verified & Business Rule** |
| **FD3** | `EXPENSE_CATEGORY` | `category_name → {category_id, need_type, is_recurring}` and `category_id → {category_name, need_type, is_recurring}` | `0` violations (`15` categories) | **Verified (Category-Level Rule; per-expense override marked Needs Confirmation)** |
| **FD4** | `ASSET_TYPE` | `reference_asset → {asset_type_id, asset_category}` and `asset_type_id → {reference_asset, asset_category}` | `0` violations (`6` types → `4` categories) | **Verified & Domain Rule** |
| **FD5** | `ASSET` | `asset_id → {user_id, asset_type_id, asset_purchase_date, asset_purchase_price_inr, asset_condition, last_service_date, warranty_period_months, warranty_end_date}` | Generalizes `95` `(user_id, reference_asset)` pairs (`0` violations) | **Verified (Surrogate PK)** |
| **FD6** | `DOCUMENT` | `document_id → {user_id, document_type, document_issue_date, document_expiry_date}` | Generalizes `125` `(user_id, document_type)` pairs (`0` violations) | **Verified (Surrogate PK)** |
| **FD7** | `REMINDER` | `reminder_id → {record_id, reminder_priority, reminder_status}` | Generalizes `1,100` reminder rows (`0` violations) | **Verified (Surrogate PK)** |
| **FD8** | Derived (Excluded) | `expense_date → {month, weekday, fiscal_quarter}` | `0` violations (`351` dates) | **Verified Deterministic Calendar FD** |
| **FD9** | Derived (Excluded) | `(amount_inr, monthly_income_inr) → income_spent_pct` | `0` violations (max diff `0.00%`) | **Verified Formula FD** |
| **FD10** | Derived (Excluded) | `(expense_date, due_date) → days_to_due` | `0` violations (`588` date pairs) | **Verified Formula FD** |
| **FD11** | `ASSET` (Formula Note) | `(asset_purchase_date, warranty_period_months) → warranty_end_date` | `0` violations (`95` assets) | **Empirically Verified in CSV; retained as stored on `ASSET` to allow custom/extended warranty end dates (Needs Confirmation)** |
| **FD12** | Dataset Coupling | `payment_status ↔ reminder_status` | `0` violations (`Paid↔Completed: 1,068`, `Overdue↔Overdue: 24`, `Pending↔Open: 8`) | **Sample Coupling — Eliminated from `EXPENSE` by separating `REMINDER`** |
| **FD-X1** | `USER` *(Rejected)* | `user_name → user_id` | `0` violations across `25` synthetic names | **REJECTED — Accidental sample uniqueness; homonyms exist in reality** |
| **FD-X2** | `ASSET` *(Falsified)* | `reference_asset → asset_purchase_date, price, condition, ...` | **Falsified (`6/6` asset types fail)** | **Disproved** |
| **FD-X3** | `DOCUMENT` *(Falsified)* | `user_id → document_type, issue_date, expiry_date` | **Falsified (`25/25` users fail)** | **Disproved** |

---

## 2. Candidate Keys, Determinants & BCNF Verification Table

| Relation | Candidate Key(s) | Prime Attributes | Non-Prime Attributes | Determinants of Non-Trivial FDs | All Determinants Superkeys? | Highest Normal Form |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **`USER`** | `{user_id}` | `user_id` | `user_name`, `age_group`, `city`, `occupation`, `monthly_income_inr` | `{user_id}` | Yes | **BCNF** |
| **`EXPENSE_CATEGORY`** | `{category_id}`, `{category_name}` | `category_id`, `category_name` | `need_type`, `is_recurring` | `{category_id}`, `{category_name}` | Yes | **BCNF** |
| **`EXPENSE`** | `{record_id}` | `record_id` | `user_id`, `category_id`, `asset_id`, `expense_date`, `description`, `merchant`, `amount_inr`, `payment_mode`, `due_date`, `payment_status` | `{record_id}` | Yes | **BCNF** |
| **`ASSET_TYPE`** | `{asset_type_id}`, `{reference_asset}` | `asset_type_id`, `reference_asset` | `asset_category` | `{asset_type_id}`, `{reference_asset}` | Yes | **BCNF** |
| **`ASSET`** | `{asset_id}` | `asset_id` | `user_id`, `asset_type_id`, `asset_purchase_date`, `asset_purchase_price_inr`, `asset_condition`, `last_service_date`, `warranty_period_months`, `warranty_end_date` | `{asset_id}` *(assuming overrideable `warranty_end_date`)* | Yes | **BCNF** |
| **`DOCUMENT`** | `{document_id}` | `document_id` | `user_id`, `document_type`, `document_issue_date`, `document_expiry_date` | `{document_id}` | Yes | **BCNF** |
| **`REMINDER`** | `{reminder_id}` | `reminder_id` | `record_id`, `reminder_priority`, `reminder_status` | `{reminder_id}` | Yes | **BCNF** |

---

## 3. Edge Case Note on `warranty_end_date` (`FD11`)
- In the `95` synthetic CSV assets, `warranty_end_date = DATE_ADD(asset_purchase_date, warranty_period_months)` holds with `0` exceptions.
- **If** the team/professor requires a strict formula rule with zero custom overrides, then `(asset_purchase_date, warranty_period_months) → warranty_end_date` would be a **non-superkey determinant** violating 3NF/BCNF, and `warranty_end_date` should be treated as a **derived attribute** (excluded from base `ASSET` or defined as a generated column).
- **Under Phase 2's design decision**, `warranty_end_date` is kept as an independent stored attribute so users can record prorated/extended warranties (`warranty_end_date` cannot always be inferred from months alone), keeping `ASSET` cleanly in **BCNF** (**Needs Confirmation**).
