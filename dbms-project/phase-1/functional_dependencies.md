   # Phase 1 — Functional Dependency (FD) Discovery & Validation

   **Course:** Database Management Systems (`SC2110`)  
   **Project:** LifeDesk — Your Personal Management System  
   **Phase:** Phase 1 — Dataset Analysis & Database Requirement Identification  
   **Scope Note:** All FDs below are empirically tested against all `1,100` rows of `lifedesk_dataset.csv` using `scripts/analyze_dataset.py`. Decomposition into 1NF/2NF/3NF/BCNF is reserved for Phase 3.

   ---

   ## 1. Empirical Uniqueness vs. Guaranteed Business Constraints

   A critical rule in database design is distinguishing **empirical uniqueness** (an FD that happens to have 0 violations in a finite sample) from a **guaranteed business constraint** (an FD that holds universally by domain semantics):

   - **Example 1 (`user_name → user_id`):** Holds with `0` violations across `25` users in the CSV solely because the 25 synthetic names happen to be distinct. By business rule, two users *can* share the same name—so `user_name → user_id` is **rejected** as a design constraint.
   - **Example 2 (`(user_id, reference_asset) → asset_*`):** Holds with `0` violations across `95` user-asset pairs in the CSV because each synthetic user owns at most one `Bike`, one `Laptop`, etc. By real-world business rule, a user *could* own two laptops or two bikes—meaning `(user_id, reference_asset)` is **sample-verified** but a surrogate `asset_id` is safer for Phase 2/3.
   - **Example 3 (`reference_asset → asset_purchase_date`):** Empirically **falsified** (`6` out of `6` asset types violate it; e.g., `Laptop` has `18` distinct purchase dates and `18` distinct purchase prices across users).

   ---

   ## 2. Comprehensive Functional Dependency Register

   | FD ID | Functional Dependency ($X \rightarrow Y$) | Empirical Test Result (1,100 rows) | Verified / Assumed | FD Classification | Explanation & Business Rule Assessment |
   | :--- | :--- | :--- | :--- | :--- | :--- |
   | **FD1** | `record_id → {all 39 other attributes}` | **0 violations** (`1,100` unique `record_id` values) | **Empirically Verified & Business Rule** | Full, Non-trivial | `record_id` (`E0001`–`E1100`) is the row-level primary key of the flat dataset; every attribute in a row is functionally determined by `record_id`. |
   | **FD2** | `user_id → {user_name, age_group, city, occupation, monthly_income_inr}` | **0 violations** across `25` user groups | **Empirically Verified & Business Rule** | Non-trivial (Partial wrt composite keys; Transitive from `record_id`) | Every user ID (`U001`–`U025`) maps to exactly one profile (`user_name`, `age_group`, `city`, `occupation`, `monthly_income_inr`). Causes update/insertion anomalies when repeated across `1,100` rows. |
   | **FD3** | `user_name → user_id` *(and profile attrs)* | **0 violations** across `25` names | **Empirically Holds Only — Rejected as Business Rule** | Non-trivial (Accidental) | Holds only because all `25` synthetic names are distinct. Not a true domain constraint (homonyms occur in real populations). |
   | **FD4** | `reference_asset → asset_category` | **0 violations** across `6` asset types (`Bike/Car→Vehicle`, `Laptop/Smartphone→Electronics`, `Home Wi-Fi Router→Networking`, `Air Conditioner→Appliance`) | **Empirically Verified & Domain Rule** | Non-trivial (Transitive wrt `(user_id, reference_asset)`) | The generic asset type name determines its high-level category (`6` types → `4` categories). |
   | **FD5** | `reference_asset → {asset_purchase_date, asset_purchase_price_inr, asset_condition, last_service_date, warranty_period_months, warranty_end_date}` | **FALSIFIED (`6 / 6` asset types have multiple values)** | **Disproved** | Not an FD | Counterexample: `Laptop` has `18` purchase dates (`2019-09-05`..`2026-07-31`), `18` prices (`39400`..`145500`), `4` conditions, and `3` warranty periods (`12, 24, 36`). `reference_asset` alone cannot determine asset instance attributes. |
   | **FD6** | `(user_id, reference_asset) → {asset_category, asset_purchase_date, asset_purchase_price_inr, asset_condition, last_service_date, warranty_period_months, warranty_end_date, warranty_status, days_to_warranty_expiry}` | **0 violations** across `95` `(user_id, reference_asset)` pairs | **Empirically Verified (Sample Assumption)** | Full (for `asset_*`), Transitive (for `asset_category`, `warranty_end_date`, `warranty_status`, `days_to_warranty_expiry`) | Holds across all `95` user-asset pairs in the CSV. Assumes each user has at most one asset of a given `reference_asset` name; in production, a surrogate `asset_id` removes that assumption. |
   | **FD7** | `user_id → {document_type, document_issue_date, document_expiry_date, document_status, days_to_document_expiry}` | **FALSIFIED (`25 / 25` users violate)** | **Disproved** | Not an FD | Counterexample: User `U001` owns `5` distinct documents (`Driving Licence`, `Health Insurance Policy`, `PUC Certificate`, `Passport`, `Vehicle Insurance Policy`) with `5` issue/expiry dates. |
   | **FD8** | `(user_id, document_type) → {document_issue_date, document_expiry_date, document_status, days_to_document_expiry}` | **0 violations** across `125` `(user_id, document_type)` pairs | **Empirically Verified (Sample Assumption)** | Full (for dates), Transitive (for `document_status`, `days_to_document_expiry`) | Holds across all `125` user-document pairs in the CSV. Assumes one document per `document_type` per user. |
   | **FD9** | `category → {need_type, is_recurring}` | **0 violations** across `15` categories | **Empirically Verified & Business Rule** | Non-trivial (Transitive from `record_id`) | In the dataset, `Internet`, `Rent`, `Mobile Recharge`, `Insurance`, `Electricity` are always `Essential` & `is_recurring = Yes`; `Dining Out`, `Entertainment`, `Shopping`, `Other` are always `Non-Essential` & `No`; `Education`, `Groceries`, `Maintenance`, `Fuel`, `Healthcare`, `Transport` are always `Essential` & `No`. |
   | **FD10** | `expense_date → {month, weekday, fiscal_quarter}` | **0 violations** across `351` unique dates | **Empirically Verified & Deterministic Calendar Rule** | Non-trivial (Transitive from `record_id`) | `month` (`YYYY-MM`), `weekday` (`Monday..Sunday`), and Indian `fiscal_quarter` (`FY2025-26 Q3`..`FY2026-27 Q3`) are mathematically derived from `expense_date`. |
   | **FD11** | `(amount_inr, monthly_income_inr) → income_spent_pct` | **0 violations** (`max diff = 0.00%` across `1,078` determinant pairs) | **Empirically Verified & Mathematical Formula** | Non-trivial (Derived) | Exact formula: $\text{ROUND}((\text{amount\_inr} / \text{monthly\_income\_inr}) \times 100, 2)$. Since `user_id → monthly_income_inr` and `record_id → (amount_inr, user_id)`, `income_spent_pct` is transitively/mathematically derived. |
   | **FD12** | `(expense_date, due_date) → days_to_due` | **0 violations** across `588` date pairs | **Empirically Verified & Mathematical Formula** | Non-trivial (Derived) | Exact formula: $\text{due\_date} - \text{expense\_date}$ (in days; `0` for all `836` non-recurring rows, `5..20` for all `264` recurring rows). |
   | **FD13** | `(asset_purchase_date, warranty_period_months) → warranty_end_date` | **0 violations** across `95` assets | **Empirically Verified & Business Calculation** | Non-trivial (Derived) | `warranty_end_date` equals exact calendar month addition of `warranty_period_months` to `asset_purchase_date`. |
   | **FD14** | `warranty_end_date → {days_to_warranty_expiry, warranty_status}` *(given fixed snapshot `2026-10-20`)* | **0 violations** relative to `2026-10-20` with `90`-day window | **Empirically Verified (Snapshot-Dependent)** | Derived / Time-Dependent | `days_to_warranty_expiry = warranty_end_date - '2026-10-20'`; `warranty_status`: `< 0` → `Expired`, `0..90` → `Expiring Soon`, `> 90` → `Active`. Becomes stale on any date other than `2026-10-20`. |
   | **FD15** | `document_expiry_date → {days_to_document_expiry, document_status}` *(given fixed snapshot `2026-10-20`)* | **0 violations** relative to `2026-10-20` with `90`-day window | **Empirically Verified (Snapshot-Dependent)** | Derived / Time-Dependent | `days_to_document_expiry = document_expiry_date - '2026-10-20'`; `document_status`: `< 0` → `Expired`, `0..90` → `Expiring Soon`, `> 90` → `Active`. Becomes stale over time. |
   | **FD16** | `payment_status ↔ reminder_status` *(bijection)* | **0 violations** (`Paid↔Completed: 1,068`, `Overdue↔Overdue: 24`, `Pending↔Open: 8`) | **Empirically Verified (Dataset Coupling)** | Non-trivial (1:1 Equivalence) | Both attributes encode the exact same settlement state in different terminology. |
   | **FD17** | `(due_date, payment_status) / snapshot_date` rule | **Consistent** (`Overdue` due `< 2026-10-20`; `Pending` due `> 2026-10-20`; `Paid` `<= 2026-10-20`) | **Empirically Observed (Business Rule)** | Conditional Rule | Unpaid items (`payment_status != 'Paid'`) with `due_date < 2026-10-20` are `Overdue`, while those `> 2026-10-20` are `Pending`. |
   | **FD18** | `(user_id, linked_asset) → reference_asset` *(when `linked_asset != 'General'`)* | **0 violations** (`322 / 322` non-General rows match `linked_asset == reference_asset`) | **Empirically Verified** | Conditional / Subset FD | Every non-`'General'` `linked_asset` matches the user's `reference_asset` in that row (`322` rows). |

   ---

   ## 3. Classification of Functional Dependencies (For Phase 3 Readiness)

   1. **Trivial Functional Dependencies:** Any FD $X \rightarrow Y$ where $Y \subseteq X$ (e.g., `{record_id, user_id} → user_id`, `{user_id, reference_asset} → user_id`). These always hold mathematically.
   2. **Non-Trivial Functional Dependencies:** $X \rightarrow Y$ where $Y \not\subseteq X$ (e.g., **FD1, FD2, FD4, FD6, FD8, FD9–FD18**).
   3. **Full Functional Dependencies:** $X \rightarrow Y$ where $Y$ depends on the *entire* minimal key $X$ and no proper subset of $X$ (e.g., `record_id → amount_inr`; `(user_id, reference_asset) → asset_purchase_date`; `(user_id, document_type) → document_issue_date`).
   4. **Partial Dependencies (Potential 2NF Violations if Composite Key Used):** If a table were keyed by `(record_id, ...)`—none here since `record_id` is single-column—or if an unnormalized relation had composite key `(user_id, reference_asset, record_id)`, then `user_id → user_name` and `(user_id, reference_asset) → asset_purchase_date` would be partial dependencies.
   5. **Transitive Dependencies (3NF Violations in the Flat CSV):** In the flat CSV keyed by `record_id`:
      - `record_id → user_id → {user_name, age_group, city, occupation, monthly_income_inr}` (**FD2**)
      - `record_id → category → {need_type, is_recurring}` (**FD9**)
      - `record_id → expense_date → {month, weekday, fiscal_quarter}` (**FD10**)
      - `record_id → (user_id, reference_asset) → asset_category` (**FD6** → **FD4**)
      - `record_id → (user_id, document_type) → {document_issue_date, document_expiry_date}` (**FD8**)
      - `record_id → payment_status → reminder_status` (**FD16**)
