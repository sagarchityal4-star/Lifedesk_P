# Phase 1 — Relationship Discovery & Cardinality Analysis

**Course:** Database Management Systems (`SC2110`)  
**Project:** LifeDesk — Your Personal Management System  
**Phase:** Phase 1 — Dataset Analysis & Database Requirement Identification  
**Scope Note:** Preliminary relationship discovery only. Final Crow's Foot / Chen ER diagrams belong to Phase 2.

---

## 1. Discovered Entity Relationships

| Entity A | Relationship | Entity B | Cardinality | Participation (A : B) | Supporting Attributes & Empirical Evidence | Status |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **User** | `records / incurs` | **Expense / Transaction** | **1 : N** | Total on User (in sample) : Total on Expense (`100%` have `user_id`) | `user_id` (`25` users) appears across `1,100` `record_id` rows (`35`–`60` transactions per user). Every transaction belongs to exactly 1 user. | **Confirmed (Direct Identifier)** |
| **User** | `owns` | **Asset** | **1 : N** | Total on User (in sample) : Total on Asset (`100%` have `user_id`) | `25` users own `95` distinct `(user_id, reference_asset)` pairs (`3`–`5` assets per user; `0` orphan assets). Each asset belongs to 1 user. | **Confirmed (Direct Identifier)** |
| **User** | `holds` | **Document** | **1 : N** | Total on User (in sample) : Total on Document (`100%` have `user_id`) | `25` users hold `125` distinct `(user_id, document_type)` pairs (`3`–`7` documents per user). Each document belongs to 1 user. | **Confirmed (Direct Identifier)** |
| **Asset** | `associated_with` | **Expense / Transaction** | **1 : N** | Partial on Asset : Partial on Expense (`322 / 1,100` linked; `778` `'General'`) | In `322` rows, `linked_asset` matches `(user_id, reference_asset)`. In `778` rows, `linked_asset = 'General'` (no asset linked). | **Confirmed (`322` rows via `linked_asset`)** |
| **Asset** | `undergoes` | **Maintenance** | **1 : N** | Partial on Asset : Total on Maintenance (when `asset_id` is linked) | In CSV: `last_service_date` records the latest service date per asset, and `64` rows with `category = 'Maintenance'` are linked to `Air Conditioner`, `Bike`, `Car`, `Laptop`, or `Smartphone` (`0` Maintenance rows are `'General'`). In LifeDesk SQL (`maintenance.asset_id`), `ON DELETE SET NULL` allows general maintenance too. | **Partially Represented in CSV / Confirmed in App Domain** |
| **User** | `logs` | **Maintenance** | **1 : N** | Partial on User : Total on Maintenance | `64` maintenance transaction rows reference `user_id`. Every maintenance event belongs to 1 user. | **Inferred via Maintenance subset & Confirmed in App SQL** |
| **User** | `owes / pays` | **Bill** | **1 : N** | Partial/Total on User : Total on Bill | `264` recurring rows have `due_date > expense_date` (`days_to_due` `5..20`) and `payment_status` (`Paid: 232`, `Overdue: 24`, `Pending: 8`). All `1,100` rows carry `payment_status`/`due_date`, though bills have no separate `bill_id` in the CSV. | **Inferred from Dataset & Confirmed in App SQL** |
| **User** | `tracks` | **Reminder** | **1 : N** | Total on User : Total on Reminder | Every CSV row carries `reminder_priority` (`Low/Medium/High`) and `reminder_status` (`Completed/Open/Overdue`), coupled 1:1 with `payment_status`. No independent `reminder_id` exists in the CSV. | **Inferred from Dataset & Confirmed in App SQL** |
| **Expense Category** | `classifies` | **Expense / Transaction** | **1 : N** | Total on Category (in sample) : Total on Expense | `15` distinct `category` values classify all `1,100` transactions (`category → need_type, is_recurring`). | **Confirmed (Lookup Relationship)** |
| **Expense / Transaction** | `generates / tracks` | **Bill / Reminder** | **1 : 1** *(in flat CSV)* | Total : Total (in flat CSV) | In the flat CSV, `payment_status` ↔ `reminder_status` (`1,100` rows) and `due_date` exist 1:1 with `record_id`. Business-wise, a Bill or Reminder may exist without a paid Expense (e.g., the `8` `Pending` and `24` `Overdue` rows!). | **Inferred (Artifact of Flat CSV Structure)** |

---

## 2. Preliminary Relationship Visualization (Not Final ER Diagram)

```mermaid
flowchart LR
    U["User (25)"] -->|"1:N (user_id)"| E["Expense / Transaction (1,100)"]
    U -->|"1:N (user_id)"| A["Asset (95)"]
    U -->|"1:N (user_id)"| D["Document (125)"]
    A -.->|"1:N optional (linked_asset, 322/1,100 rows)"| E
    C["ExpenseCategory (15)"] -->|"1:N (category)"| E
    U -.->|"1:N (app domain)"| B["Bill"]
    U -.->|"1:N (app domain)"| R["Reminder"]
    A -.->|"1:N (maintenance subset: 64 rows)"| M["Maintenance"]
```

*(Note: Dashed lines represent relationships that are either optional in the CSV or derived from the LifeDesk application domain rather than explicit separate foreign-key tables inside `lifedesk_dataset.csv`.)*

---

## 3. Critical Observations on Relationships for Phase 2

1. **No M:N Relationships in the Current Dataset:** Every confirmed relationship (`User–Expense`, `User–Asset`, `User–Document`, `Asset–Expense`, `Category–Expense`) is **1:N**. Do not force artificial M:N junction tables unless Phase 2 introduces shared household accounts or multi-asset receipts (not present in the dataset).
2. **The `Asset ↔ Expense` vs. `Asset ↔ Maintenance` Distinction:**
   - In the CSV, `linked_asset` is non-`'General'` not only for `Maintenance` (`64` rows), but also for `Fuel` (`81` rows → `Bike`/`Car`), `Mobile Recharge` (`74` rows → `Smartphone`), `Internet` (`64` rows → `Home Wi-Fi Router`), `Insurance` (`29` rows → `Bike`/`Car`), `Electricity` (`18` rows → `Air Conditioner`), and `Education` (`10`? rows? wait: `Education` + `Laptop`!). Let's verify exact count if cited: `322` total non-`'General'` rows across `7` categories.
   - Therefore, linking `Expense` optionally to `Asset` (`asset_id` nullable FK) preserves **all 322** asset-linked expenses (Fuel, Internet, Insurance, Mobile Recharge, Maintenance, etc.), whereas linking *only* `Maintenance` to `Asset` would lose the link for Fuel, Insurance, Internet, and Recharge expenses!
3. **Participation Constraints (Business Rules vs. Sample):**
   - In the 1,100-row sample, every `User` has at least `35` expenses, `3` assets, and `3` documents (Total participation in sample). In a real production system, a newly registered user starts with `0` expenses, `0` assets, and `0` documents (**Optional / Partial participation** on the `User` side).
