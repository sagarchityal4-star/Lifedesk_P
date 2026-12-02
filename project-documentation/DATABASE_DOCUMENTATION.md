# LifeDesk — Database Documentation

## 1. Database Architecture & Management System

- **DBMS:** PostgreSQL (hosted on **Supabase Cloud**)
- **Normalization Level:** **Third Normal Form (3NF)** — Every non-key attribute depends solely on the primary key of its table (`the key, the whole key, and nothing but the key`), eliminating insertion, update, and deletion anomalies.
- **Security Model:** **Row Level Security (RLS)** enabled on all 7 `public` tables, restricting `SELECT`, `INSERT`, `UPDATE`, and `DELETE` to rows matching `auth.uid()`.
- **Primary Key Strategy:** `UUID` (`gen_random_uuid()`), except `public.profiles.id` which directly references `auth.users(id)`.

> [!IMPORTANT]
> **Schema File Discrepancy Notice (Verified in Repository):**
> The repository contains two full schema definitions:
> 1. `sql/database_schema.sql` (and `sql/database_verification.sql` / `sql/database_migration_existing.sql`): Uses table-specific primary keys (`asset_id`, `document_id`, `expense_id`, `bill_id`, `reminder_id`, `maintenance_id`), omits `profiles.email` and `expenses.is_recurring`, and sets `bills.status CHECK (status IN ('Pending', 'Paid'))`. **This matches all frontend JS modules (`src/js/modules/*.js`).**
> 2. `sql/schema.sql`: Uses generic `id` primary keys across all tables, includes `profiles.email` and `expenses.is_recurring`, and sets `bills.status CHECK (status IN ('Pending', 'Paid', 'Overdue'))`.
>
> Additionally, `src/js/modules/documents.js` writes `file_path`, `file_name`, and `file_type` to `public.documents`, which are not yet declared in any `.sql` file in `sql/`.

---

## 2. Entity-Relationship (ER) Diagram

```mermaid
erDiagram
    AUTH_USERS ||--|| PROFILES : "1:1 (id -> id)"
    AUTH_USERS ||--o{ ASSETS : "1:N (user_id)"
    AUTH_USERS ||--o{ DOCUMENTS : "1:N (user_id)"
    AUTH_USERS ||--o{ EXPENSES : "1:N (user_id)"
    AUTH_USERS ||--o{ BILLS : "1:N (user_id)"
    AUTH_USERS ||--o{ REMINDERS : "1:N (user_id)"
    AUTH_USERS ||--o{ MAINTENANCE : "1:N (user_id)"
    ASSETS ||--o{ MAINTENANCE : "1:N (asset_id, ON DELETE SET NULL)"

    AUTH_USERS {
        uuid id PK
        string email
        jsonb raw_user_meta_data
    }

    PROFILES {
        uuid id PK, FK
        text full_name
        timestamptz created_at
        timestamptz updated_at
    }

    ASSETS {
        uuid asset_id PK
        uuid user_id FK
        text asset_name
        text category
        date purchase_date
        numeric purchase_price
        date warranty_end_date
        text notes
        timestamptz created_at
    }

    DOCUMENTS {
        uuid document_id PK
        uuid user_id FK
        text document_name
        text category
        date issue_date
        date expiry_date
        text notes
        timestamptz created_at
    }

    EXPENSES {
        uuid expense_id PK
        uuid user_id FK
        numeric amount
        text type
        text category
        date expense_date
        text payment_mode
        text note
        timestamptz created_at
    }

    BILLS {
        uuid bill_id PK
        uuid user_id FK
        text bill_name
        numeric amount
        date due_date
        text status
        text category
        text notes
        timestamptz created_at
    }

    REMINDERS {
        uuid reminder_id PK
        uuid user_id FK
        text title
        date due_date
        text priority
        text status
        text notes
        timestamptz created_at
    }

    MAINTENANCE {
        uuid maintenance_id PK
        uuid user_id FK
        uuid asset_id FK
        date service_date
        text description
        numeric cost
        timestamptz created_at
    }
```

---

## 3. Complete Table Documentation (Based on `sql/database_schema.sql`)

### 3.1 `public.profiles`
Stores user profile metadata synchronized automatically from `auth.users` via the `handle_new_user()` trigger.

| Column | Data Type | Constraint | Description |
| :--- | :--- | :--- | :--- |
| `id` | `UUID` | `PRIMARY KEY`, `REFERENCES auth.users(id) ON DELETE CASCADE` | Matches Supabase Auth user UID |
| `full_name` | `TEXT` | Nullable | User's display name (populated from `raw_user_meta_data` or email prefix) |
| `created_at` | `TIMESTAMPTZ` | `DEFAULT NOW()` | Profile creation timestamp |
| `updated_at` | `TIMESTAMPTZ` | `DEFAULT NOW()` | Last update timestamp |

*(Note: `sql/schema.sql` also defines `email TEXT`.)*

---

### 3.2 `public.assets`
Catalogs personal belongings (electronics, vehicles, appliances, furniture) and warranty tracking.

| Column | Data Type | Constraint | Description |
| :--- | :--- | :--- | :--- |
| `asset_id` | `UUID` | `PRIMARY KEY`, `DEFAULT gen_random_uuid()` | Unique asset identifier (`id` in `sql/schema.sql`) |
| `user_id` | `UUID` | `NOT NULL`, `REFERENCES auth.users(id) ON DELETE CASCADE` | Owning user UID |
| `asset_name` | `TEXT` | `NOT NULL` | Name/model of the asset |
| `category` | `TEXT` | `NOT NULL` | Category (`Electronics`, `Vehicle`, `Home Appliance`, `Networking`, `Furniture`, `Other`) |
| `purchase_date` | `DATE` | Nullable | Date of purchase |
| `purchase_price` | `NUMERIC(12, 2)` | `DEFAULT 0.00`, `CHECK (purchase_price >= 0)` | Purchase cost in INR |
| `warranty_end_date` | `DATE` | Nullable | Warranty expiration date |
| `notes` | `TEXT` | Nullable | Serial numbers, condition, or store notes |
| `created_at` | `TIMESTAMPTZ` | `DEFAULT NOW()` | Record creation timestamp |

---

### 3.3 `public.documents`
Tracks personal/official documents and their issue/expiration dates.

| Column | Data Type | Constraint | Description |
| :--- | :--- | :--- | :--- |
| `document_id` | `UUID` | `PRIMARY KEY`, `DEFAULT gen_random_uuid()` | Unique document identifier (`id` in `sql/schema.sql`) |
| `user_id` | `UUID` | `NOT NULL`, `REFERENCES auth.users(id) ON DELETE CASCADE` | Owning user UID |
| `document_name` | `TEXT` | `NOT NULL` | Document title (e.g., Passport, Driving Licence) |
| `category` | `TEXT` | `NOT NULL` | Category (`Identity`, `Travel`, `Vehicle`, `Insurance`, `Academic`, `Other`) |
| `issue_date` | `DATE` | Nullable | Date issued |
| `expiry_date` | `DATE` | Nullable | Expiration date for countdown alerts |
| `notes` | `TEXT` | Nullable | Reference/policy numbers or notes |
| `created_at` | `TIMESTAMPTZ` | `DEFAULT NOW()` | Record creation timestamp |

*(Note: `src/js/modules/documents.js` also reads/writes `file_path`, `file_name`, `file_type` for attachments; these columns are not yet in `sql/database_schema.sql`.)*

---

### 3.4 `public.expenses`
Tracks both financial expenditures and income entries.

| Column | Data Type | Constraint | Description |
| :--- | :--- | :--- | :--- |
| `expense_id` | `UUID` | `PRIMARY KEY`, `DEFAULT gen_random_uuid()` | Unique transaction identifier (`id` in `sql/schema.sql`) |
| `user_id` | `UUID` | `NOT NULL`, `REFERENCES auth.users(id) ON DELETE CASCADE` | Owning user UID |
| `amount` | `NUMERIC(12, 2)` | `NOT NULL`, `CHECK (amount > 0)` | Transaction amount in INR (strictly positive) |
| `type` | `TEXT` | `DEFAULT 'Expense'`, `CHECK (type IN ('Expense', 'Income'))` | Transaction direction |
| `category` | `TEXT` | `NOT NULL` | Category (`Groceries`, `Rent`, `Salary`, etc.) |
| `expense_date` | `DATE` | `NOT NULL`, `DEFAULT CURRENT_DATE` | Transaction date |
| `payment_mode` | `TEXT` | `DEFAULT 'UPI'` | Payment channel (`UPI`, `Credit Card`, `Debit Card`, `Net Banking`, `Cash`) |
| `note` | `TEXT` | Nullable | Short description |
| `created_at` | `TIMESTAMPTZ` | `DEFAULT NOW()` | Record creation timestamp |

*(Note: `sql/schema.sql` also defines `is_recurring BOOLEAN DEFAULT false`.)*

---

### 3.5 `public.bills`
Manages recurring bills and payment status tracking.

| Column | Data Type | Constraint | Description |
| :--- | :--- | :--- | :--- |
| `bill_id` | `UUID` | `PRIMARY KEY`, `DEFAULT gen_random_uuid()` | Unique bill identifier (`id` in `sql/schema.sql`) |
| `user_id` | `UUID` | `NOT NULL`, `REFERENCES auth.users(id) ON DELETE CASCADE` | Owning user UID |
| `bill_name` | `TEXT` | `NOT NULL` | Bill title (e.g., Electricity Bill, JioFiber) |
| `amount` | `NUMERIC(12, 2)` | `NOT NULL`, `CHECK (amount > 0)` | Bill amount in INR |
| `due_date` | `DATE` | `NOT NULL` | Payment due date |
| `status` | `TEXT` | `DEFAULT 'Pending'`, `CHECK (status IN ('Pending', 'Paid'))` | Settlement status (`'Overdue'` also allowed in `sql/schema.sql`) |
| `category` | `TEXT` | `DEFAULT 'Utilities'` | Bill category (`Utilities`, `Rent`, `Internet`, `Mobile`, `Subscription`, `EMI`, `Other`) |
| `notes` | `TEXT` | Nullable | Consumer number or billing period |
| `created_at` | `TIMESTAMPTZ` | `DEFAULT NOW()` | Record creation timestamp |

---

### 3.6 `public.reminders`
Stores personal tasks and deadline reminders with priority levels.

| Column | Data Type | Constraint | Description |
| :--- | :--- | :--- | :--- |
| `reminder_id` | `UUID` | `PRIMARY KEY`, `DEFAULT gen_random_uuid()` | Unique reminder identifier (`id` in `sql/schema.sql`) |
| `user_id` | `UUID` | `NOT NULL`, `REFERENCES auth.users(id) ON DELETE CASCADE` | Owning user UID |
| `title` | `TEXT` | `NOT NULL` | Task/reminder title |
| `due_date` | `DATE` | `NOT NULL` | Target completion date |
| `priority` | `TEXT` | `DEFAULT 'Medium'`, `CHECK (priority IN ('Low', 'Medium', 'High'))` | Priority tier |
| `status` | `TEXT` | `DEFAULT 'Pending'`, `CHECK (status IN ('Pending', 'Completed'))` | Completion status |
| `notes` | `TEXT` | Nullable | Additional details |
| `created_at` | `TIMESTAMPTZ` | `DEFAULT NOW()` | Record creation timestamp |

---

### 3.7 `public.maintenance`
Logs service and repair history, optionally linked to an asset in `public.assets`.

| Column | Data Type | Constraint | Description |
| :--- | :--- | :--- | :--- |
| `maintenance_id` | `UUID` | `PRIMARY KEY`, `DEFAULT gen_random_uuid()` | Unique maintenance log identifier (`id` in `sql/schema.sql`) |
| `user_id` | `UUID` | `NOT NULL`, `REFERENCES auth.users(id) ON DELETE CASCADE` | Owning user UID |
| `asset_id` | `UUID` | Nullable, `REFERENCES public.assets(asset_id) ON DELETE SET NULL` | Linked asset (becomes `NULL` if asset is deleted) |
| `service_date` | `DATE` | `NOT NULL`, `DEFAULT CURRENT_DATE` | Date of service/repair |
| `description` | `TEXT` | `NOT NULL` | Work performed |
| `cost` | `NUMERIC(12, 2)` | `DEFAULT 0.00`, `CHECK (cost >= 0)` | Service cost in INR |
| `created_at` | `TIMESTAMPTZ` | `DEFAULT NOW()` | Record creation timestamp |

---

## 4. Relationships, Referential Integrity & Normalization

- **One-to-One (1:1):** `auth.users (id)` ↔ `public.profiles (id)` (`ON DELETE CASCADE`).
- **One-to-Many (1:N):**
  - `auth.users (id)` → `assets`, `documents`, `expenses`, `bills`, `reminders`, `maintenance` (`ON DELETE CASCADE`).
  - `public.assets (asset_id)` → `public.maintenance (asset_id)` (`ON DELETE SET NULL` so historical maintenance cost logs are preserved even if an asset is removed).
- **Many-to-Many (M:N):** None implemented in the schema.
- **3NF Verification:**
  - **1NF:** All columns hold atomic values; each row has a UUID primary key.
  - **2NF:** No partial dependencies exist because every table uses a single-column UUID primary key.
  - **3NF:** No transitive dependencies exist; `maintenance` stores only `asset_id` (not `asset_name` or `asset_category`), joining `assets` at query time via PostgREST (`select('*, assets (asset_id, asset_name)')`).

---

## 5. Indexes, Triggers & Security Policies

### 5.1 Performance Indexes (`sql/database_schema.sql`)
- `idx_assets_user_id` on `assets(user_id)`
- `idx_documents_user_id` on `documents(user_id)` and `idx_documents_expiry` on `documents(expiry_date)`
- `idx_expenses_user_id` on `expenses(user_id)` and `idx_expenses_date` on `expenses(expense_date)`
- `idx_bills_user_id` on `bills(user_id)` and `idx_bills_due_date` on `bills(due_date)`
- `idx_reminders_user_id` on `reminders(user_id)` and `idx_reminders_due_date` on `reminders(due_date)`
- `idx_maintenance_user_id` on `maintenance(user_id)` and `idx_maintenance_asset_id` on `maintenance(asset_id)`

### 5.2 Automated Trigger (`handle_new_user`)
- Trigger `on_auth_user_created` fires `AFTER INSERT ON auth.users` (`FOR EACH ROW`).
- Executes `public.handle_new_user()` (`SECURITY DEFINER`) to insert `(NEW.id, COALESCE(NEW.raw_user_meta_data->>'full_name', split_part(NEW.email, '@', 1)))` into `public.profiles` with `ON CONFLICT (id) DO NOTHING`.

### 5.3 Row Level Security (RLS) & Grants
- `GRANT USAGE ON SCHEMA public TO anon, authenticated;`
- `GRANT ALL ON TABLE public.<table_name> TO authenticated;` on all 7 tables.
- All 7 tables have `ENABLE ROW LEVEL SECURITY`.
- Each table has a `FOR ALL TO authenticated` policy enforcing `USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id)` (or `auth.uid() = id` for `profiles`).
