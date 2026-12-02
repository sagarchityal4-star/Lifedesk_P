# LifeDesk — Complete Project & Backend Technical Report

> **Single Consolidated Reference Document**  
> **Project:** LifeDesk — Your Personal Management System (`lifedesk` v1.0.0)  
> **Scope:** Integrated Engineering Semester Project — Full Stack Development (FSD-1), Database Management Systems (DBMS), and Exploratory Data Analysis & Data Visualization (EDADV)  
> **Primary Focus:** Backend Architecture, PostgreSQL 3NF Schema, Supabase BaaS / Custom Backend API Contract, RLS Security, Storage, and Discrepancies/Gaps

---

## Table of Contents

1. [Executive Summary & Team Credits](#1-executive-summary--team-credits)
2. [Technology Stack & Configuration](#2-technology-stack--configuration)
3. [Complete Project Directory & File Inventory](#3-complete-project-directory--file-inventory)
4. [Backend Architecture & Data Flow (Deep Dive)](#4-backend-architecture--data-flow-deep-dive)
   - [4.1 Current BaaS Architecture vs. Custom Backend Options](#41-current-baas-architecture-vs-custom-backend-options)
   - [4.2 Supabase Client Initialization & Environment Config](#42-supabase-client-initialization--environment-config)
   - [4.3 Authentication, JWT Sessions & User Profile Trigger](#43-authentication-jwt-sessions--user-profile-trigger)
   - [4.4 PostgreSQL Database Design (3NF Schema & ER Diagram)](#44-postgresql-database-design-3nf-schema--er-diagram)
   - [4.5 Table-by-Table Backend Schema Specification](#45-table-by-table-backend-schema-specification)
   - [4.6 Indexes, Referential Integrity & 3NF Proof](#46-indexes-referential-integrity--3nf-proof)
   - [4.7 Row Level Security (RLS) & Role Grants](#47-row-level-security-rls--role-grants)
   - [4.8 Complete Backend API Contract (All Frontend-to-Backend Calls)](#48-complete-backend-api-contract-all-frontend-to-backend-calls)
   - [4.9 File Upload & Object Storage Architecture](#49-file-upload--object-storage-architecture)
   - [4.10 SQL Scripts Inventory & Schema Reconciliation](#410-sql-scripts-inventory--schema-reconciliation)
   - [4.11 Backend Gaps, Bugs & Actionable Fixes](#411-backend-gaps-bugs--actionable-fixes)
   - [4.12 Blueprint for Building/Extending a Custom Backend Server](#412-blueprint-for-buildingextending-a-custom-backend-server)
5. [Frontend Architecture, Modules & UI Views](#5-frontend-architecture-modules--ui-views)
   - [5.1 SPA Shell, Entry Point & Client-Side Router](#51-spa-shell-entry-point--client-side-router)
   - [5.2 All 11 Views & 7 Modals](#52-all-11-views--7-modals)
   - [5.3 Module-by-Module Frontend Logic](#53-module-by-module-frontend-logic)
   - [5.4 Demo Mode (In-Memory Store)](#54-demo-mode-in-memory-store)
   - [5.5 Utilities, Styling & Observed Frontend Bugs](#55-utilities-styling--observed-frontend-bugs)
6. [Data Visualization & Exploratory Data Analysis (EDADV)](#6-data-visualization--exploratory-data-analysis-edadv)
   - [6.1 Dashboard & Reports Chart.js Visualizations](#61-dashboard--reports-chartjs-visualizations)
   - [6.2 In-App EDA Lab (`src/js/modules/edaLab.js`)](#62-in-app-eda-lab-srcjsmodulesedalabjs)
   - [6.3 Offline Python & Jupyter Pipeline (`eda/`)](#63-offline-python--jupyter-pipeline-eda)
   - [6.4 Synthetic Dataset Schema (1,100 Rows × 40 Columns)](#64-synthetic-dataset-schema-1100-rows--40-columns)
7. [Security, Testing, Setup & Deployment](#7-security-testing-setup--deployment)

---

## 1. Executive Summary & Team Credits

**LifeDesk** is a personal management Single-Page Application (SPA) that unifies everyday financial tracking, physical asset & warranty management, document expiry monitoring (with image/PDF attachments), recurring bills, asset-linked maintenance logs, task reminders, and exploratory data analytics.

### Key Characteristics
- **No Custom Application Server (Currently):** The live codebase uses a **Backend-as-a-Service (BaaS)** model via **Supabase** (`@supabase/supabase-js` `^2.49.1`). The browser communicates directly with Supabase Auth (GoTrue), PostgREST (PostgreSQL REST API), and Supabase Storage over HTTPS with JWT bearer tokens.
- **Database Rigor (DBMS):** PostgreSQL schema normalized to **Third Normal Form (3NF)** across **7 `public` tables** linked to `auth.users`, protected by **Row Level Security (RLS)** (`auth.uid() = user_id`), `CHECK` constraints, `FOREIGN KEY` cascading/nullifying rules, 11 indexes, and a `PL/pgSQL` signup trigger (`handle_new_user`).
- **Frontend (FSD-1):** Built with **Vite `^6.2.0`**, **HTML5**, **4 modular CSS3 files**, **Vanilla JavaScript (ES Modules)**, and **Chart.js `^4.4.8`**—with zero UI framework dependencies. Includes an isolated in-memory **Demo Mode** (`src/js/modules/demoData.js`).
- **Analytics (EDADV):** Dual analytics suite comprising an interactive in-browser **EDA Lab** (`src/js/modules/edaLab.js`) and an offline **Python/Jupyter** pipeline (`eda/export_data.py`, `eda/lifedesk_eda.ipynb`) analyzing a **1,100-row, 40-column** synthetic dataset (`lifedesk_dataset.csv`).

### Project Team (from `index.html` & `README.md`)
| Member | PRN / Roll No. | Role | Contributions |
| :--- | :--- | :--- | :--- |
| **Sihab Shaikh** | `SCFU425037` | Frontend & EDADV | Core application modules, responsive views, EDA Lab, and Chart.js visual insights |
| **Sagar Chityal** | `SCFU425049` | Frontend Contribution | Auth/Landing split-screen UI, Bento-grid Dashboard Overview, Profile & Team pages, EDA Lab UI polish, and `vercel.json` setup |
| **MD Razi Attar** | `SCFU425051` | Backend, DBMS & Frontend | PostgreSQL/Supabase 3NF database schema, RLS policies, backend data flow, and supporting frontend integration |

---

## 2. Technology Stack & Configuration

| Layer | Technology / Package | Version / Source | Configuration File |
| :--- | :--- | :--- | :--- |
| **Build Tool & Dev Server** | `vite` | `^6.2.0` (`devDependency`) | `package.json`, `vite.config.js` (port `5173`, `open: true`) |
| **Frontend Runtime** | HTML5, CSS3, Vanilla JS (ES Modules) | `"type": "module"` | `index.html`, `src/css/*.css`, `src/js/**/*.js` |
| **Charting** | `chart.js` | `^4.4.8` (`dependency`) | `src/js/charts/dashboardCharts.js`, `src/js/modules/edaLab.js` |
| **Backend SDK** | `@supabase/supabase-js` | `^2.49.1` (`dependency`) | `src/js/config/supabase.js` |
| **Database & Auth** | PostgreSQL + Supabase Auth + PostgREST + Storage | Supabase Cloud | `sql/*.sql`, `.env.example` |
| **Hosting** | Vercel | `vercel.json` | Framework `vite`, SPA rewrite `/(.*)` -> `app` service |
| **Offline EDA** | `pandas`, `numpy`, `matplotlib`, `seaborn`, `jupyter`, `python-dotenv` | `eda/requirements.txt` | `eda/export_data.py`, `eda/lifedesk_eda.ipynb` |

### NPM Scripts (`package.json`)
- `npm run dev` → `vite` (starts local dev server on `http://localhost:5173`)
- `npm run build` → `vite build` (outputs production bundle to `dist/`)
- `npm run preview` → `vite preview` (serves built `dist/` locally)

### Environment Variables (`.env.example`)
```env
VITE_SUPABASE_URL=https://your-project-id.supabase.co
VITE_SUPABASE_PUBLISHABLE_KEY=your-supabase-publishable-anon-key-here
```
- Loaded via Vite's `import.meta.env`.
- `.gitignore` excludes `.env`, `.env.local`, `.env.*.local`, `node_modules/`, `dist/`, `dist-ssr/`, Python `__pycache__/`, `venv/`, `.venv/`.

---

## 3. Complete Project Directory & File Inventory

Every tracked/active source file in `d:\FSD - EDADV - DBMS Combined Project\Lifedesk_P`:

| Path | Category | Purpose & Key Contents |
| :--- | :--- | :--- |
| `package.json` | Config | Manifest (`lifedesk` v1.0.0), dependencies (`@supabase/supabase-js`, `chart.js`, `vite`) |
| `package-lock.json` | Config | Locked npm dependency tree |
| `vite.config.js` | Config | Dev server port `5173`, auto-open browser |
| `vercel.json` | Config | Vercel deployment config (`services.app`, `framework: "vite"`, catch-all rewrite) |
| `.env.example` | Config | Template for `VITE_SUPABASE_URL` & `VITE_SUPABASE_PUBLISHABLE_KEY` |
| `.gitignore` | Config | Excludes secrets, build artifacts, `node_modules`, Python/IDE temp files |
| `README.md` | Docs | Root project overview, architecture, team, and Vercel deployment steps |
| `index.html` | Frontend Shell | 1,744-line SPA shell containing banners, split-screen Auth, Sidebar, Topbar, **11 views**, and **7 modals** |
| `public/data/lifedesk_dataset.csv` | Dataset | 1,101 lines (1 header + 1,100 rows) × 40 columns served statically at `/data/lifedesk_dataset.csv` |
| `src/css/main.css` | Styles | CSS variables (palette, shadows, radii, `--sidebar-width: 260px`, `--topbar-height: 64px`), reset, utilities |
| `src/css/layout.css` | Styles | Fixed sidebar, sticky topbar, `.content-area`, `.view-section` transitions, Demo banner, mobile `@media (max-width: 900px)` |
| `src/css/components.css` | Styles | Buttons, `.stat-card`, forms, `.data-table`, `.badge`, `.modal`, `.toast`, spinners, `.file-preview-card`, lightbox |
| `src/css/modules.css` | Styles | Auth split-screen showcase, Bento Dashboard, Profile hub, Team cards, EDA Lab grids & health bars |
| `src/js/app.js` | Frontend Core | `bootstrap()`, module wiring, auth listener, `loadAllUserData()`, Demo Mode toggles, Reports & Profile views |
| `src/js/router.js` | Frontend Core | `navigateTo()`, `onViewChange()`, `setupRouter()`, page title mapping, mobile drawer toggle |
| `src/js/config/supabase.js` | Backend Client | Initializes `supabase` client from `import.meta.env`, exports `isConfigured` boolean |
| `src/js/auth/authService.js` | Backend Auth | `initAuth()`, `signUp()`, `signIn()`, `signOut()`, `fetchProfile()`, `onAuthChange()`, `getCurrentUser/Profile()` |
| `src/js/auth/authUI.js` | Auth UI | Login/Register tabs, password eye toggles, client validation, error mapping, `.btn-logout` |
| `src/js/utils/dom.js` | Utilities | `showToast()`, `openModal()`, `closeModal()`, `setButtonLoading()`, `showFormError()`, `clearFormError()` |
| `src/js/utils/formatters.js` | Utilities | `formatCurrency()` (INR `₹`), `formatDate()`, `daysFromToday()`, `getExpiryBadge()`, `getStatusBadge()`, `getPriorityBadge()`, `escapeHtml()` |
| `src/js/charts/dashboardCharts.js` | Visualization | Chart.js `renderExpenseCategoryChart` (with `donutCenterTextPlugin`), `renderMonthlyTrendChart`, `renderAssetCategoryChart` |
| `src/js/modules/dashboard.js` | Module | `updateDashboard()`, `setupDashboardUI()`, computes 5 KPIs, top command pills, 3 alert lists, 2 charts |
| `src/js/modules/expenses.js` | CRUD Module | `fetchExpenses()`, `saveExpense()`, `deleteExpense()`, search & category filter |
| `src/js/modules/assets.js` | CRUD Module | `fetchAssets()`, `saveAsset()`, `deleteAsset()`, warranty countdowns, search & category filter |
| `src/js/modules/documents.js` | CRUD + Storage | `fetchDocuments()`, `saveDocument()`, `deleteDocument()`, Supabase Storage upload + Base64 fallback, Lightbox |
| `src/js/modules/bills.js` | CRUD Module | `fetchBills()`, `saveBill()`, `updateBillStatus()`, `deleteBill()`, due/overdue highlights, search & status filter |
| `src/js/modules/reminders.js` | CRUD Module | `fetchReminders()`, `saveReminder()`, `updateReminderStatus()`, `deleteReminder()`, checkbox toggle, search & status filter |
| `src/js/modules/maintenance.js` | CRUD Module | `fetchMaintenance()`, `saveMaintenance()`, `deleteMaintenance()`, relational join with `assets`, asset selector |
| `src/js/modules/demoData.js` | Demo Store | Initial realistic datasets + in-memory CRUD helpers for Demo Mode |
| `src/js/modules/edaLab.js` | Analytics | 868-line in-browser EDA Lab: CSV parser, cleaning audit, descriptive stats, 4 Chart.js charts, pagination, CSV upload/export |
| `sql/database_schema.sql` | SQL DDL | **Primary frontend-aligned schema**: 7 tables (`*_id` PKs), 11 indexes, grants, RLS policies, `handle_new_user()` trigger |
| `sql/schema.sql` | SQL DDL | **Alternate schema**: 7 tables (`id` PKs, `profiles.email`, `expenses.is_recurring`, `'Overdue'` bill status), RLS, trigger |
| `sql/database_migration_existing.sql` | SQL Migration | Non-destructive `ALTER TABLE ... ADD COLUMN IF NOT EXISTS`, grants, RLS policies, indexes, trigger |
| `sql/database_rls_policies.sql` | SQL Security | Standalone schema/table `GRANT`s and 7 RLS policies |
| `sql/database_audit.sql` | SQL Audit | 11 read-only queries inspecting tables, columns, PKs, FKs, CHECKs, indexes, RLS, grants, triggers, counts |
| `sql/database_verification.sql` | SQL Check | 4 post-migration queries verifying required columns, RLS enabled, 7 policies, and `authenticated` privileges |
| `sql/DATABASE_SETUP_GUIDE.md` | Docs | Supabase SQL Editor setup instructions (references project ref `tnulltecmwvslxqnzxxg`) |
| `eda/requirements.txt` | Python Deps | `pandas>=2.0.0`, `numpy>=1.24.0`, `matplotlib>=3.7.0`, `seaborn>=0.12.0`, `jupyter>=1.0.0`, `python-dotenv>=1.0.0` |
| `eda/export_data.py` | Python Script | SHA-256 hashes `user_name` → `USER_<6HEX>` from `lifedesk_dataset.csv` to `anonymized_lifedesk_export.csv` |
| `eda/lifedesk_eda.ipynb` | Notebook | 8-section Jupyter notebook analyzing `anonymized_lifedesk_export.csv` |
| `eda/sample_data/lifedesk_dataset.csv` | Dataset | Raw synthetic CSV (1,100 rows × 40 columns) |
| `eda/sample_data/anonymized_lifedesk_export.csv` | Dataset | Anonymized CSV generated by `export_data.py` (1,100 rows × 40 columns) |
| `project-documentation/*.md` | Docs | `API_DOCUMENTATION.md`, `DATABASE_DOCUMENTATION.md`, `FILE_INVENTORY.md`, `PROJECT_ARCHITECTURE.md`, `PROJECT_REPORT.md`, `PROJECT_SUMMARY.md`, `SETUP_GUIDE.md` |

---

## 4. Backend Architecture & Data Flow (Deep Dive)

This section documents **everything backend-related**: how the current Supabase BaaS backend works, the exact database schema and SQL policies, every query/mutation the frontend executes, hidden gaps between JS and SQL, and what is required if you are building or refactoring a custom backend server.

### 4.1 Current BaaS Architecture vs. Custom Backend Options

Currently, LifeDesk has **zero server-side application code** (no Node.js/Express, no Fastify/NestJS, no Python FastAPI/Django, no Supabase Edge Functions). All backend concerns are split across:
1. **Supabase Auth (GoTrue):** User registration, login, logout, password hashing, JWT access/refresh tokens (`auth.users` table).
2. **Supabase PostgREST:** Auto-generated RESTful API (`/rest/v1/<table>`) directly over PostgreSQL `public` tables.
3. **PostgreSQL Engine:** Enforces data types, `NOT NULL`, `CHECK` constraints, `FOREIGN KEY` constraints, `PL/pgSQL` triggers (`handle_new_user`), and **Row Level Security (RLS)** per authenticated `auth.uid()`.
4. **Supabase Storage:** Object storage (`/storage/v1/object/documents/...`) for document image/PDF attachments.
5. **Browser Application Layer (`src/js/`):** Performs client-side input validation, builds queries via `@supabase/supabase-js`, caches full user datasets in module-level arrays, and computes all dashboard/report aggregations in memory.

```mermaid
flowchart TD
    Browser["Browser SPA (src/js/)"]
    Browser -->|"Demo Mode = true"| Demo["In-Memory Store (demoData.js)"]
    Browser -->|"Auth Calls"| GoTrue["Supabase Auth (GoTrue /auth/v1/*)"]
    Browser -->|"CRUD Queries + JWT"| PostgREST["Supabase PostgREST (/rest/v1/*)"]
    Browser -->|"File Upload + JWT"| Storage["Supabase Storage (/storage/v1/object/documents/*)"]

    GoTrue -->|"Reads/Writes"| AuthUsers["auth.users (Internal Auth Schema)"]
    AuthUsers -->|"AFTER INSERT Trigger: on_auth_user_created"| TriggerFn["public.handle_new_user() SECURITY DEFINER"]
    TriggerFn -->|"Inserts Profile"| PG["PostgreSQL public Schema (7 Tables + RLS)"]
    PostgREST -->|"Evaluates auth.uid() via JWT"| PG
```

---

### 4.2 Supabase Client Initialization & Environment Config

Implemented in `src/js/config/supabase.js`:
```js
const supabaseUrl = import.meta.env.VITE_SUPABASE_URL;
const supabaseAnonKey = import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY;

export const isConfigured = Boolean(
  supabaseUrl &&
  supabaseAnonKey &&
  !supabaseUrl.includes('your-project-id') &&
  !supabaseAnonKey.includes('your-supabase-publishable')
);
```
Client options passed to `createClient(supabaseUrl, supabaseAnonKey, options)`:
- `auth.persistSession: true` — stores session JWT/refresh token in browser `localStorage`.
- `auth.autoRefreshToken: true` — automatically refreshes expiring JWTs in the background.
- `auth.detectSessionInUrl: true` — parses OAuth/magic-link/confirmation tokens from URL hash/query on redirect.
- If `isConfigured === false`, `supabase` is `null`, and `app.js` un-hides `#config-warning-banner` while still allowing **Demo Mode** and **EDA Lab** to function.

---

### 4.3 Authentication, JWT Sessions & User Profile Trigger

Implemented across `src/js/auth/authService.js`, `src/js/auth/authUI.js`, and `sql/database_schema.sql`:

#### Auth Lifecycle Flow
1. **Startup (`initAuth()`):**
   - Calls `supabase.auth.getSession()`. If a session exists, sets `currentUser = session.user`, calls `fetchProfile(currentUser)`, and notifies listeners (`onAuthChange`).
   - Registers `supabase.auth.onAuthStateChange(async (event, session) => ...)` to keep `currentUser` and `currentProfile` synchronized across sign-in, token refresh, and sign-out.
2. **Registration (`signUp(fullName, email, password)`):**
   - Frontend validation in `authUI.js`: non-empty `fullName`, `email.includes('@')`, `password.length >= 6`, `password === confirmPassword`.
   - Calls:
     ```js
     supabase.auth.signUp({
       email,
       password,
       options: { data: { full_name: fullName } }
     })
     ```
   - **Database Trigger Side Effect:** Inserting into `auth.users` fires `on_auth_user_created` (`AFTER INSERT ON auth.users FOR EACH ROW`), which invokes `public.handle_new_user()` (`SECURITY DEFINER`):
     ```sql
     INSERT INTO public.profiles (id, full_name)
     VALUES (
       NEW.id,
       COALESCE(NEW.raw_user_meta_data->>'full_name', split_part(NEW.email, '@', 1))
     )
     ON CONFLICT (id) DO NOTHING;
     ```
   - **Important Backend Edge Case in `authService.js` (Lines 137–141):**
     When Supabase Email Confirmation is **enabled**, `signUp()` returns `data.user` non-null and `data.session === null`. `authUI.js` handles `if (data.session)` vs showing `"Please check your email to confirm registration"` and switching to the Login tab, **however**, `authService.js` unconditionally sets `currentUser = data.user` and fires `notifyAuthListeners(currentUser, currentProfile)` when `data?.user` is truthy—causing `app.js` (`if (user)`) to immediately enter `#app-shell` before email verification, where PostgREST queries will fail RLS until a valid session JWT exists. **Fix recommendation:** Only notify auth listeners in `signUp()` when `data?.session` is present.
3. **Sign In (`signIn(email, password)`):**
   - Calls `supabase.auth.signInWithPassword({ email, password })`.
   - Maps Supabase errors `'Invalid login credentials'` and `'Email not confirmed'` to friendly inline form messages in `authUI.js`.
4. **Profile Fetching (`fetchProfile(user)`):**
   - Queries `supabase.from('profiles').select('id, full_name, created_at').eq('id', user.id).maybeSingle()`.
   - Gracefully falls back to `user.user_metadata?.full_name || user.email.split('@')[0]` if the `profiles` row is missing or errors.
5. **Sign Out (`signOut()`):**
   - Calls `supabase.auth.signOut()`, clears `currentUser` and `currentProfile`, and notifies listeners (returning UI to `#auth-wrapper` unless Demo Mode is active).

---

### 4.4 PostgreSQL Database Design (3NF Schema & ER Diagram)

The active production schema (`sql/database_schema.sql`) defines **7 tables** in the `public` schema linked to Supabase's `auth.users` table:

```mermaid
erDiagram
    AUTH_USERS ||--|| PROFILES : "1:1 (id -> id, CASCADE)"
    AUTH_USERS ||--o{ ASSETS : "1:N (user_id, CASCADE)"
    AUTH_USERS ||--o{ DOCUMENTS : "1:N (user_id, CASCADE)"
    AUTH_USERS ||--o{ EXPENSES : "1:N (user_id, CASCADE)"
    AUTH_USERS ||--o{ BILLS : "1:N (user_id, CASCADE)"
    AUTH_USERS ||--o{ REMINDERS : "1:N (user_id, CASCADE)"
    AUTH_USERS ||--o{ MAINTENANCE : "1:N (user_id, CASCADE)"
    ASSETS ||--o{ MAINTENANCE : "1:N (asset_id, SET NULL)"

    AUTH_USERS {
        uuid id PK
        text email
        jsonb raw_user_meta_data
    }

    PROFILES {
        uuid id PK,FK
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
        text file_path "USED BY JS - MISSING IN SQL"
        text file_name "USED BY JS - MISSING IN SQL"
        text file_type "USED BY JS - MISSING IN SQL"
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

### 4.5 Table-by-Table Backend Schema Specification

*(Based on `sql/database_schema.sql`, which matches the frontend JS modules, plus undocumented columns used by `documents.js` noted explicitly.)*

#### 1. `public.profiles`
| Column | Type | Constraints & Defaults | Notes |
| :--- | :--- | :--- | :--- |
| `id` | `UUID` | `PRIMARY KEY`, `REFERENCES auth.users(id) ON DELETE CASCADE` | 1:1 with Auth user |
| `full_name` | `TEXT` | Nullable | Populated by `handle_new_user()` trigger |
| `created_at` | `TIMESTAMPTZ` | `DEFAULT NOW()` | Creation timestamp |
| `updated_at` | `TIMESTAMPTZ` | `DEFAULT NOW()` | Note: no `ON UPDATE` trigger defined yet |

#### 2. `public.assets`
| Column | Type | Constraints & Defaults | Frontend Allowed / Expected Values |
| :--- | :--- | :--- | :--- |
| `asset_id` | `UUID` | `PRIMARY KEY`, `DEFAULT gen_random_uuid()` | JS reads `item.asset_id \|\| item.id` |
| `user_id` | `UUID` | `NOT NULL`, `REFERENCES auth.users(id) ON DELETE CASCADE` | Owner UID |
| `asset_name` | `TEXT` | `NOT NULL` | Required string |
| `category` | `TEXT` | `NOT NULL` | `Electronics`, `Vehicle`, `Home Appliance`, `Networking`, `Furniture`, `Other` |
| `purchase_date` | `DATE` | Nullable | `YYYY-MM-DD` or `null` |
| `purchase_price` | `NUMERIC(12, 2)` | `DEFAULT 0.00`, `CHECK (purchase_price >= 0)` | Non-negative INR |
| `warranty_end_date` | `DATE` | Nullable | `YYYY-MM-DD` or `null` |
| `notes` | `TEXT` | Nullable | Serial/model/store notes |
| `created_at` | `TIMESTAMPTZ` | `DEFAULT NOW()` | Used for default descending sort |

#### 3. `public.documents`
| Column | Type | Constraints & Defaults | Frontend Allowed / Expected Values |
| :--- | :--- | :--- | :--- |
| `document_id` | `UUID` | `PRIMARY KEY`, `DEFAULT gen_random_uuid()` | JS reads `item.document_id \|\| item.id` |
| `user_id` | `UUID` | `NOT NULL`, `REFERENCES auth.users(id) ON DELETE CASCADE` | Owner UID |
| `document_name` | `TEXT` | `NOT NULL` | Required string |
| `category` | `TEXT` | `NOT NULL` | `Identity`, `Travel`, `Vehicle`, `Insurance`, `Academic`, `Other` |
| `issue_date` | `DATE` | Nullable | `YYYY-MM-DD` or `null` |
| `expiry_date` | `DATE` | Nullable | `YYYY-MM-DD` or `null` (sorted ascending) |
| `notes` | `TEXT` | Nullable | Reference/policy ID |
| `file_path` | `TEXT` *(Missing in SQL!)* | Nullable | **Used by `documents.js`**: Public Storage URL or Base64 Data URL |
| `file_name` | `TEXT` *(Missing in SQL!)* | Nullable | **Used by `documents.js`**: Original filename |
| `file_type` | `TEXT` *(Missing in SQL!)* | Nullable | **Used by `documents.js`**: MIME type (`image/jpeg`, `image/png`, `image/webp`, `application/pdf`) |
| `created_at` | `TIMESTAMPTZ` | `DEFAULT NOW()` | Timestamp |

#### 4. `public.expenses`
| Column | Type | Constraints & Defaults | Frontend Allowed / Expected Values |
| :--- | :--- | :--- | :--- |
| `expense_id` | `UUID` | `PRIMARY KEY`, `DEFAULT gen_random_uuid()` | JS reads `item.expense_id \|\| item.id` |
| `user_id` | `UUID` | `NOT NULL`, `REFERENCES auth.users(id) ON DELETE CASCADE` | Owner UID |
| `amount` | `NUMERIC(12, 2)` | `NOT NULL`, `CHECK (amount > 0)` | Strictly `> 0` |
| `type` | `TEXT` | `DEFAULT 'Expense'`, `CHECK (type IN ('Expense', 'Income'))` | `'Expense'` or `'Income'` |
| `category` | `TEXT` | `NOT NULL` | `Groceries`, `Dining Out`, `Fuel`, `Rent`, `Internet`, `Mobile Recharge`, `Maintenance`, `Entertainment`, `Education`, `Shopping`, `Salary`, `Other` |
| `expense_date` | `DATE` | `NOT NULL`, `DEFAULT CURRENT_DATE` | `YYYY-MM-DD` (sorted descending) |
| `payment_mode` | `TEXT` | `DEFAULT 'UPI'` | `UPI`, `Credit Card`, `Debit Card`, `Net Banking`, `Cash` |
| `note` | `TEXT` | Nullable | Note: singular `note` (other tables use `notes`) |
| `created_at` | `TIMESTAMPTZ` | `DEFAULT NOW()` | Timestamp |

#### 5. `public.bills`
| Column | Type | Constraints & Defaults | Frontend Allowed / Expected Values |
| :--- | :--- | :--- | :--- |
| `bill_id` | `UUID` | `PRIMARY KEY`, `DEFAULT gen_random_uuid()` | JS reads `item.bill_id \|\| item.id` |
| `user_id` | `UUID` | `NOT NULL`, `REFERENCES auth.users(id) ON DELETE CASCADE` | Owner UID |
| `bill_name` | `TEXT` | `NOT NULL` | Required string |
| `amount` | `NUMERIC(12, 2)` | `NOT NULL`, `CHECK (amount > 0)` | Strictly `> 0` |
| `due_date` | `DATE` | `NOT NULL` | `YYYY-MM-DD` (sorted ascending) |
| `status` | `TEXT` | `DEFAULT 'Pending'`, `CHECK (status IN ('Pending', 'Paid'))` | `'Pending'` or `'Paid'` (`schema.sql` also had `'Overdue'`) |
| `category` | `TEXT` | `DEFAULT 'Utilities'` | `Utilities`, `Rent`, `Internet`, `Mobile`, `Subscription`, `EMI`, `Other` |
| `notes` | `TEXT` | Nullable | Consumer #, billing period |
| `created_at` | `TIMESTAMPTZ` | `DEFAULT NOW()` | Timestamp |

#### 6. `public.reminders`
| Column | Type | Constraints & Defaults | Frontend Allowed / Expected Values |
| :--- | :--- | :--- | :--- |
| `reminder_id` | `UUID` | `PRIMARY KEY`, `DEFAULT gen_random_uuid()` | JS reads `item.reminder_id \|\| item.id` |
| `user_id` | `UUID` | `NOT NULL`, `REFERENCES auth.users(id) ON DELETE CASCADE` | Owner UID |
| `title` | `TEXT` | `NOT NULL` | Required string |
| `due_date` | `DATE` | `NOT NULL` | `YYYY-MM-DD` (sorted ascending) |
| `priority` | `TEXT` | `DEFAULT 'Medium'`, `CHECK (priority IN ('Low', 'Medium', 'High'))` | `'Low'`, `'Medium'`, `'High'` |
| `status` | `TEXT` | `DEFAULT 'Pending'`, `CHECK (status IN ('Pending', 'Completed'))` | `'Pending'`, `'Completed'` |
| `notes` | `TEXT` | Nullable | Optional details |
| `created_at` | `TIMESTAMPTZ` | `DEFAULT NOW()` | Timestamp |

#### 7. `public.maintenance`
| Column | Type | Constraints & Defaults | Frontend Allowed / Expected Values |
| :--- | :--- | :--- | :--- |
| `maintenance_id` | `UUID` | `PRIMARY KEY`, `DEFAULT gen_random_uuid()` | JS reads `item.maintenance_id \|\| item.id` |
| `user_id` | `UUID` | `NOT NULL`, `REFERENCES auth.users(id) ON DELETE CASCADE` | Owner UID |
| `asset_id` | `UUID` | Nullable, `REFERENCES public.assets(asset_id) ON DELETE SET NULL` | Optional FK to `assets` |
| `service_date` | `DATE` | `NOT NULL`, `DEFAULT CURRENT_DATE` | `YYYY-MM-DD` (sorted descending) |
| `description` | `TEXT` | `NOT NULL` | Service work performed |
| `cost` | `NUMERIC(12, 2)` | `DEFAULT 0.00`, `CHECK (cost >= 0)` | Non-negative INR |
| `created_at` | `TIMESTAMPTZ` | `DEFAULT NOW()` | Timestamp |

---

### 4.6 Indexes, Referential Integrity & 3NF Proof

#### Defined Performance Indexes (`sql/database_schema.sql` & `sql/database_migration_existing.sql`)
1. `idx_assets_user_id` ON `public.assets(user_id)`
2. `idx_documents_user_id` ON `public.documents(user_id)`
3. `idx_documents_expiry` ON `public.documents(expiry_date)`
4. `idx_expenses_user_id` ON `public.expenses(user_id)`
5. `idx_expenses_date` ON `public.expenses(expense_date)`
6. `idx_bills_user_id` ON `public.bills(user_id)`
7. `idx_bills_due_date` ON `public.bills(due_date)`
8. `idx_reminders_user_id` ON `public.reminders(user_id)`
9. `idx_reminders_due_date` ON `public.reminders(due_date)`
10. `idx_maintenance_user_id` ON `public.maintenance(user_id)`
11. `idx_maintenance_asset_id` ON `public.maintenance(asset_id)`

*(Optimization note for backend builders: composite indexes like `(user_id, expense_date DESC)`, `(user_id, due_date ASC)`, and `(user_id, expiry_date ASC)` would outperform single-column indexes as row counts grow per user.)*

#### 3NF Normalization Proof
- **1NF:** All attributes are atomic; every table has a single `UUID` primary key; no repeating groups or multi-valued columns.
- **2NF:** Every table uses a single-column primary key (`id` or `<table>_id`), eliminating any possibility of partial functional dependencies.
- **3NF:** No non-key attribute determines another non-key attribute (no transitive dependencies). For example, `maintenance` stores only `asset_id` and joins `assets(asset_id, asset_name)` at query time rather than duplicating `asset_name` or `asset_category`. Deleting an asset sets `maintenance.asset_id` to `NULL` (`ON DELETE SET NULL`), preserving financial maintenance cost history.

---

### 4.7 Row Level Security (RLS) & Role Grants

Implemented in `sql/database_schema.sql`, `sql/database_rls_policies.sql`, and `sql/database_migration_existing.sql`:

1. **PostgreSQL Grants** (explicitly prevents `42501: permission denied` errors):
   ```sql
   GRANT USAGE ON SCHEMA public TO anon, authenticated;
   GRANT ALL ON TABLE public.profiles, public.assets, public.documents,
     public.expenses, public.bills, public.reminders, public.maintenance TO authenticated;
   ```
   *(Note: `anon` has schema usage only and zero table grants.)*
2. **RLS Activation:** `ALTER TABLE public.<table_name> ENABLE ROW LEVEL SECURITY;` on all 7 tables.
3. **Policies (`FOR ALL TO authenticated`):**
   - `profiles`: `USING (auth.uid() = id) WITH CHECK (auth.uid() = id)`
   - `assets`, `documents`, `expenses`, `bills`, `reminders`, `maintenance`: `USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id)`

---

### 4.8 Complete Backend API Contract (All Frontend-to-Backend Calls)

Every backend call currently executed by `src/js/auth/authService.js` and `src/js/modules/*.js`:

#### Auth Operations (`src/js/auth/authService.js`)
| Operation | SDK Method | HTTP Endpoint (Supabase) | Payload / Params |
| :--- | :--- | :--- | :--- |
| Restore Session | `supabase.auth.getSession()` | Local + `POST /auth/v1/token?grant_type=refresh_token` | Refresh token |
| Auth Listener | `supabase.auth.onAuthStateChange(cb)` | Client event stream | `(event, session)` |
| Register | `supabase.auth.signUp({ email, password, options })` | `POST /auth/v1/signup` | `{ email, password, data: { full_name } }` |
| Login | `supabase.auth.signInWithPassword({ email, password })` | `POST /auth/v1/token?grant_type=password` | `{ email, password }` |
| Logout | `supabase.auth.signOut()` | `POST /auth/v1/logout` | Bearer JWT |

#### Database Operations (PostgREST `/rest/v1/*`)
All requests include `Authorization: Bearer <jwt>` and filter `.eq('user_id', user.id)` (or `.eq('id', user.id)` for `profiles`):

| Module & File | Op | Query / Mutation Details | Ordering / Join |
| :--- | :--- | :--- | :--- |
| **Profiles** (`authService.js`) | `GET` | `.from('profiles').select('id, full_name, created_at').eq('id', user.id).maybeSingle()` | Single row or `null` |
| **Expenses** (`expenses.js`) | `GET` | `.from('expenses').select('*').eq('user_id', user.id)` | `.order('expense_date', { ascending: false })` |
| **Expenses** (`expenses.js`) | `POST` | `.from('expenses').insert([{ user_id, amount, type, category, expense_date, payment_mode, note }])` | — |
| **Expenses** (`expenses.js`) | `PATCH` | `.from('expenses').update(payload).eq('expense_id', id).eq('user_id', user.id)` | — |
| **Expenses** (`expenses.js`) | `DELETE` | `.from('expenses').delete().eq('expense_id', id).eq('user_id', user.id)` | — |
| **Assets** (`assets.js`) | `GET` | `.from('assets').select('*').eq('user_id', user.id)` | `.order('created_at', { ascending: false })` |
| **Assets** (`assets.js`) | `POST` | `.from('assets').insert([{ user_id, asset_name, category, purchase_date, purchase_price, warranty_end_date, notes }])` | — |
| **Assets** (`assets.js`) | `PATCH` | `.from('assets').update(payload).eq('asset_id', id).eq('user_id', user.id)` | — |
| **Assets** (`assets.js`) | `DELETE` | `.from('assets').delete().eq('asset_id', id).eq('user_id', user.id)` | — |
| **Documents** (`documents.js`) | `GET` | `.from('documents').select('*').eq('user_id', user.id)` | `.order('expiry_date', { ascending: true, nullsFirst: false })` |
| **Documents** (`documents.js`) | `POST` | `.from('documents').insert([{ user_id, document_name, category, issue_date, expiry_date, notes, file_path?, file_name?, file_type? }])` | — |
| **Documents** (`documents.js`) | `PATCH` | `.from('documents').update(payload).eq('document_id', id).eq('user_id', user.id)` | — |
| **Documents** (`documents.js`) | `DELETE` | `.from('documents').delete().eq('document_id', id).eq('user_id', user.id)` | — |
| **Bills** (`bills.js`) | `GET` | `.from('bills').select('*').eq('user_id', user.id)` | `.order('due_date', { ascending: true })` |
| **Bills** (`bills.js`) | `POST` | `.from('bills').insert([{ user_id, bill_name, amount, due_date, status, category, notes }])` | — |
| **Bills** (`bills.js`) | `PATCH` | `.from('bills').update(payload_or_status).eq('bill_id', id).eq('user_id', user.id)` | Also supports `{ status }` toggle |
| **Bills** (`bills.js`) | `DELETE` | `.from('bills').delete().eq('bill_id', id).eq('user_id', user.id)` | — |
| **Reminders** (`reminders.js`) | `GET` | `.from('reminders').select('*').eq('user_id', user.id)` | `.order('due_date', { ascending: true })` |
| **Reminders** (`reminders.js`) | `POST` | `.from('reminders').insert([{ user_id, title, due_date, priority, status, notes }])` | — |
| **Reminders** (`reminders.js`) | `PATCH` | `.from('reminders').update(payload_or_status).eq('reminder_id', id).eq('user_id', user.id)` | Also supports `{ status }` checkbox toggle |
| **Reminders** (`reminders.js`) | `DELETE` | `.from('reminders').delete().eq('reminder_id', id).eq('user_id', user.id)` | — |
| **Maintenance** (`maintenance.js`) | `GET` | `.from('maintenance').select('*, assets (asset_id, asset_name)').eq('user_id', user.id)` | `.order('service_date', { ascending: false })`, **FK join on `assets`** |
| **Maintenance** (`maintenance.js`) | `POST` | `.from('maintenance').insert([{ user_id, asset_id, service_date, description, cost }])` | `asset_id` is UUID or `null` |
| **Maintenance** (`maintenance.js`) | `PATCH` | `.from('maintenance').update(payload).eq('maintenance_id', id).eq('user_id', user.id)` | — |
| **Maintenance** (`maintenance.js`) | `DELETE` | `.from('maintenance').delete().eq('maintenance_id', id).eq('user_id', user.id)` | — |

---

### 4.9 File Upload & Object Storage Architecture

Implemented in `src/js/modules/documents.js` (`uploadFileToStorage` & `setupDocumentsUI`):
- **Constraints:** Max file size `5 MB` (`5 * 1024 * 1024` bytes); allowed MIME types: `image/jpeg`, `image/png`, `image/webp`, `application/pdf`.
- **Target Bucket:** `documents` (`supabase.storage.from('documents')`).
- **Object Key Pattern:** `${user.id}/${Date.now()}_${sanitizedName}` (where non-`[a-zA-Z0-9._-]` characters are replaced with `_`).
- **Upload Options:** `{ cacheControl: '3600', upsert: true }`.
- **URL Retrieval:** Calls `supabase.storage.from('documents').getPublicUrl(filePath)` and stores `file_path`, `file_name`, and `file_type` on the `public.documents` row.
- **Automatic Fallback:** If Storage upload fails (e.g., bucket missing or Storage RLS policy absent), `uploadFileToStorage` silently falls back to `fileToDataUrl(file)` (`FileReader.readAsDataURL`), saving the Base64 Data URL directly into `file_path`.

---

### 4.10 SQL Scripts Inventory & Schema Reconciliation

There are **6 `.sql` files** in `sql/`. Understanding how they differ is critical for backend work:

| SQL File | Primary Key Naming | Extra / Missing Columns vs. Frontend | Use Case |
| :--- | :--- | :--- | :--- |
| `sql/database_schema.sql` | `asset_id`, `document_id`, `expense_id`, `bill_id`, `reminder_id`, `maintenance_id` | Matches JS modules **except** missing `documents.file_path/file_name/file_type` | **Primary schema** for fresh setup |
| `sql/schema.sql` | Generic `id` on all 6 domain tables | Adds `profiles.email`, `expenses.is_recurring`, `bills.status IN ('Pending','Paid','Overdue')`; **breaks** JS `.eq('expense_id', id)` and `maintenance` join `assets(asset_id, asset_name)` | Legacy/alternate draft — **do not run as-is** with current frontend |
| `sql/database_migration_existing.sql` | Assumes `*_id` PKs exist | Adds `notes`, `type`, `payment_mode`, `category`, `updated_at`; grants; RLS; indexes; `handle_new_user`; also missing `documents.file_*` | Non-destructive migration for existing DB |
| `sql/database_rls_policies.sql` | Assumes `*_id` PKs exist | Grants + enables RLS + 7 policies | Standalone RLS setup |
| `sql/database_verification.sql` | Checks `*_id` PKs | Verifies columns (excludes `file_*`), RLS enabled, 7 policies, `authenticated` grants | Post-migration verification |
| `sql/database_audit.sql` | Read-only metadata inspection | Queries `information_schema` & `pg_catalog` + row counts for all 7 tables | Diagnostics |

---

### 4.11 Backend Gaps, Bugs & Actionable Fixes

If you are building/hardening the backend right now, these are the exact gaps verified in the codebase:

1. **Missing `documents` Attachment Columns in SQL DDL:**
   - `documents.js` writes `file_path`, `file_name`, and `file_type` to `public.documents`. Neither `sql/database_schema.sql` nor `sql/database_migration_existing.sql` defines them, so inserts/updates with attachments fail on a fresh schema unless altered:
     ```sql
     ALTER TABLE public.documents
       ADD COLUMN IF NOT EXISTS file_path TEXT,
       ADD COLUMN IF NOT EXISTS file_name TEXT,
       ADD COLUMN IF NOT EXISTS file_type TEXT;
     ```
2. **Missing Supabase Storage Bucket & Storage RLS Policies in `sql/`:**
   - No SQL script creates the `documents` bucket or policies on `storage.objects`.
   - Because `documents.js` uses `getPublicUrl()` (not `createSignedUrl()`), either:
     - Make the `documents` bucket public (weak privacy for sensitive IDs/passports!) with authenticated upload/delete RLS restricted to `storage.foldername(name)[1] = auth.uid()::text`, **OR**
     - **Recommended for security:** Make `documents` bucket **private**, store the raw `filePath` (e.g. `${user.id}/...`) in `documents.file_path`, and generate short-lived signed URLs (`createSignedUrl(filePath, 3600)`) on fetch/view (or serve via a backend download endpoint).
3. **Orphaned Storage Objects on Delete & Update:**
   - `deleteDocument(id)` in `documents.js` deletes the row from `public.documents` without deleting the object in `supabase.storage.from('documents').remove([path])`. Overwriting a file on edit also leaves the old timestamped object orphaned.
4. **Base64 Fallback Database Bloat:**
   - Storing a 5 MB file as a Base64 Data URL in `public.documents.file_path` produces a ~6.7 MB `TEXT` field in PostgreSQL, degrading `SELECT *` performance in `fetchDocuments()`.
5. **No Server-Side Pagination, Filtering, or Aggregations:**
   - `app.js` calls `loadAllUserData()` on login, fetching **every row** of all 6 tables (`select('*')`). All dashboard KPIs (`dashboard.js`), chart aggregations (`dashboardCharts.js`), and table searches/filters are computed client-side. A production backend should expose paginated queries and/or PostgreSQL RPCs/views (e.g., monthly summary totals, upcoming dues within $N$ days).
6. **Read-Only `profiles` & Missing Account Lifecycle Endpoints:**
   - `profiles` only has `fetchProfile()`. There is no `UPDATE` endpoint/UI for `full_name`, no password reset (`resetPasswordForEmail` / `updateUser`), and no account deletion flow (which requires server-side `service_role` admin privileges in Supabase `auth.admin.deleteUser()`, since client anon keys cannot delete `auth.users`).
7. **Missing `updated_at` Trigger on `profiles` (and Domain Tables):**
   - `profiles.updated_at` defaults to `NOW()` on creation, and there is no `BEFORE UPDATE` trigger to auto-refresh `updated_at`.
8. **Sign-Up Notification Bug with Email Confirmation:**
   - `authService.js` notifies `authListeners` even when `data.session` is `null` (email confirmation pending).
9. **Missing `sql/schema.sql` Features Not Wired in Frontend:**
   - `profiles.email`, `expenses.is_recurring`, and `'Overdue'` bill status exist in `sql/schema.sql` (and in `lifedesk_dataset.csv`), yet are not used in the frontend JS or `sql/database_schema.sql`. Deciding whether to implement recurring expenses and server-computed overdue statuses is an immediate backend design decision.

---

### 4.12 Blueprint for Building/Extending a Custom Backend Server

If you are building a **custom backend** (e.g., **Node.js + Express / Fastify / NestJS** or **Python + FastAPI**) instead of—or alongside—direct browser-to-Supabase PostgREST calls, here is the exact contract your backend must satisfy to remain 100% compatible with the existing frontend and PostgreSQL database:

#### A. Authentication & Middleware
- **JWT Verification:** Validate `Authorization: Bearer <token>` on every `/api/*` route (either verify Supabase JWT using `SUPABASE_JWT_SECRET` / JWKS, or issue your own access + refresh JWTs).
- **Extract `user_id` strictly from verified JWT** (`req.user.id`), **never** trust a `user_id` sent in the request body for authorization.
- **Required Auth Endpoints:**
  - `POST /api/auth/register` (`full_name`, `email`, `password`) → creates user + `profiles` row, returns session/token or confirmation status.
  - `POST /api/auth/login` (`email`, `password`) → returns JWT + user + profile.
  - `POST /api/auth/logout` → invalidates refresh token/session.
  - `GET /api/auth/me` / `GET /api/profile` & `PATCH /api/profile` → read/update `full_name`.

#### B. REST API Endpoints Matching Frontend Modules
| Resource | Endpoints | Validation & Business Rules |
| :--- | :--- | :--- |
| **Expenses** | `GET /api/expenses` (support `?category=&type=&search=&from=&to=&page=&limit=`)<br>`POST /api/expenses`<br>`PATCH /api/expenses/:expense_id`<br>`DELETE /api/expenses/:expense_id` | `amount > 0`; `type IN ('Expense', 'Income')`; `category` required; `expense_date` valid ISO date; scope all queries `WHERE user_id = req.user.id` |
| **Assets** | `GET /api/assets`<br>`POST /api/assets`<br>`PATCH /api/assets/:asset_id`<br>`DELETE /api/assets/:asset_id` | `asset_name`, `category` required; `purchase_price >= 0`; return `asset_id` |
| **Maintenance** | `GET /api/maintenance` (JOIN `assets` to return `assets: { asset_id, asset_name }`)<br>`POST /api/maintenance`<br>`PATCH /api/maintenance/:maintenance_id`<br>`DELETE /api/maintenance/:maintenance_id` | `description`, `service_date` required; `cost >= 0`; if `asset_id` provided, verify `asset_id` belongs to `req.user.id`! |
| **Documents** | `GET /api/documents`<br>`POST /api/documents` (`multipart/form-data` or JSON + presigned URL)<br>`PATCH /api/documents/:document_id`<br>`DELETE /api/documents/:document_id` (also delete stored file!)<br>`GET /api/documents/:document_id/file` (authorized download/signed URL) | `document_name`, `category` required; validate file MIME (`jpeg`, `png`, `webp`, `pdf`) & size `<= 5MB` server-side using magic bytes, not just client MIME |
| **Bills** | `GET /api/bills`<br>`POST /api/bills`<br>`PATCH /api/bills/:bill_id`<br>`PATCH /api/bills/:bill_id/status`<br>`DELETE /api/bills/:bill_id` | `bill_name`, `due_date` required; `amount > 0`; `status IN ('Pending', 'Paid')` |
| **Reminders** | `GET /api/reminders`<br>`POST /api/reminders`<br>`PATCH /api/reminders/:reminder_id`<br>`PATCH /api/reminders/:reminder_id/status`<br>`DELETE /api/reminders/:reminder_id` | `title`, `due_date` required; `priority IN ('Low', 'Medium', 'High')`; `status IN ('Pending', 'Completed')` |
| **Dashboard / Reports Summary** | `GET /api/dashboard/summary` | Server-side SQL aggregation for monthly spending, total income, total asset value, pending bills, overdue counts, expiring docs (`<= 30 days`), pending reminders |

#### C. Crucial Backend Security Best Practices
- **Ownership Check on Foreign Keys:** Before inserting/updating `maintenance.asset_id`, verify `SELECT 1 FROM assets WHERE asset_id = $1 AND user_id = $2` so a user cannot link another user's asset UUID.
- **CORS & Rate Limiting:** Restrict CORS to frontend origin (`http://localhost:5173` and Vercel domain), add rate limiting on `/auth/*` and file uploads, and never expose `SUPABASE_SERVICE_ROLE_KEY` to Vite (`VITE_*`).
- **Parameterized Queries:** Always use `$1, $2` bound parameters (pg / Prisma / Drizzle / SQLAlchemy) to guarantee SQL injection immunity.

---

## 5. Frontend Architecture, Modules & UI Views

### 5.1 SPA Shell, Entry Point & Client-Side Router

- **Entry (`src/js/app.js`):**
  - On `DOMContentLoaded`, `bootstrap()` initializes: `setupAuthUI()`, `setupRouter()`, `setupDashboardUI()`, `setupExpensesUI()`, `setupAssetsUI()`, `setupDocumentsUI()`, `setupBillsUI()`, `setupRemindersUI()`, `setupMaintenanceUI()`, `setupDemoModeUI()`, and `setupGlobalModals()`.
  - Hooks `setOn*Changed(refreshAllDashboard)` across all 6 CRUD modules so any add/edit/delete automatically recalculates Dashboard KPIs/charts and Reports view.
  - Hooks `onViewChange(viewName)` to update `dashboard`, `reports`, `eda` (`initEdaLab()`), or `profile` (`updateProfileView()`).
  - Hooks `onAuthChange((user, profile) => ...)` to toggle `#auth-wrapper` vs `#app-shell`, populate sidebar user metadata, exit Demo Mode on real login, call `loadAllUserData()` (`Promise.all` across all 6 `fetch*()` functions), and navigate to `'dashboard'`.
- **Router (`src/js/router.js`):**
  - Manages `activeView`, toggles `.active` on `.view-section` and `.nav-link[data-view]`, updates `#current-page-title` across 11 views, closes the mobile sidebar drawer, and executes registered `viewListeners`.

### 5.2 All 11 Views & 7 Modals

#### Views in `index.html`
1. `view-dashboard`: Command bar (Net Cashflow, Upcoming Dues, Urgent/Overdue pills), Quick Actions bar, 5 KPI cards, 2 Chart.js charts, and 3 operational attention lists (Due Bills, Expiring Documents, Pending Reminders).
2. `view-expenses`: Search + Category filter (12 categories), Spent/Income summary badge, table, empty state.
3. `view-assets`: Search + Category filter (6 categories), Total Asset Value badge, table with warranty countdown badges, empty state.
4. `view-documents`: Search + Category filter (6 categories), document count badge, table with thumbnail/PDF preview & expiry badges, Lightbox trigger, empty state.
5. `view-bills`: Search + Status filter (`all`, `Pending`, `Paid`), Pending Bills total badge, table with one-click `Mark Paid` / `Mark Unpaid` toggle and overdue highlights, empty state.
6. `view-reminders`: Search + Status filter (`all`, `Pending`, `Completed`), pending count badge, table with inline completion checkboxes, priority badges, strikethrough completed titles, empty state.
7. `view-maintenance`: Search by description, Total Maintenance Spent badge, table resolving linked `asset_name` via Supabase join or `getCachedAssets()`, empty state.
8. `view-reports`: 3 lifetime KPI cards (Total Expenses, Total Income, Net Balance) + 3 Chart.js charts (Expense Category Doughnut, Monthly Cashflow Bar, Asset Portfolio Pie).
9. `view-eda`: Full interactive EDA Lab (gradient hero, toolbar, 4 KPI cards, cleaning audit scorecard, 7-column descriptive stats table, 4 Chart.js charts + 50/30/20 health panel, feature engineering & insights cards, paginated 12-row table).
10. `view-profile`: Two-column Bento hub with identity card, read-only user metadata, one-click Copy Auth UID (`#btn-copy-uid`), and Database & Security specification tiles.
11. `view-team`: Team & Contributions cards for Sihab Shaikh, Sagar Chityal, and MD Razi Attar.

#### Modals in `index.html`
1. `#modal-expense` (`#expense-form`)
2. `#modal-asset` (`#asset-form`)
3. `#modal-document` (`#document-form` with `#document-file` input & `#doc-file-preview-zone`)
4. `#modal-bill` (`#bill-form`)
5. `#modal-reminder` (`#reminder-form`)
6. `#modal-maintenance` (`#maintenance-form` with dynamic `#maintenance-asset-id` select)
7. `#modal-lightbox` (image/PDF/file viewer with `#lightbox-download-btn`)

### 5.3 Module-by-Module Frontend Logic

- **`dashboard.js`:** Aggregates `getCached*()` arrays:
  - Current month (`YYYY-MM`) vs. lifetime expense/income totals, daily average (`monthExpense / dayOfMonth`), expense-to-income progress bar width.
  - Asset total value and top asset percentage share.
  - Pending bills count, amount, and overdue count (`daysFromToday(b.due_date) < 0`).
  - Pending reminders count and High priority count.
  - Expiring documents where `daysFromToday(d.expiry_date) <= 30` (both expired `< 0` and expiring soon `0..30`).
- **CRUD Modules (`expenses.js`, `assets.js`, `documents.js`, `bills.js`, `reminders.js`, `maintenance.js`):**
  - Each module maintains an in-memory `*Cache` array and `onDataChangedCallback`.
  - Every `fetch*`, `save*`, `delete*` branches cleanly on `isDemoMode()` before calling Supabase.
  - Every row renderer uses `item.<table>_id || item.id` for resilience and escapes user strings with `escapeHtml()`.

### 5.4 Demo Mode (`src/js/modules/demoData.js`)

- Activated via `#btn-explore-demo` (Auth screen) or `#btn-toggle-demo-topbar` (Topbar).
- Seeds deep-cloned initial datasets: 7 expenses/income, 4 assets, 4 documents, 4 bills, 4 reminders, 2 maintenance records.
- Provides full in-memory `addDemo*`, `updateDemo*`, `deleteDemo*` mutations so users can test every workflow without Supabase credentials. Automatically disables when signing into a real account.

### 5.5 Utilities, Styling & Observed Frontend Bugs

- **`src/js/utils/formatters.js`:** `formatCurrency()` (`en-IN`, `INR`), `formatDate()` (`en-IN` short month), `daysFromToday()`, `getExpiryBadge()` (Expired / Due Today / Expiring in $\le 30$d / Active), `getStatusBadge()`, `getPriorityBadge()`, `escapeHtml()`.
- **`src/js/utils/dom.js`:** Toast notifications (`showToast`), modal management (`openModal`/`closeModal`), button loading spinners (`setButtonLoading`), inline form errors (`showFormError`/`clearFormError`).
- **Minor Frontend Bugs Observed During Code Inspection:**
  1. **Empty-State Inline `onclick` Handlers (`index.html` lines 587, 637, 688, 734, 780, 819):** Buttons inside empty states call `onclick="openExpenseModal()"`, `openAssetModal()`, etc., which are ES module exports—not globals on `window`—so clicking them raises a `ReferenceError` unless attached via JS listeners or exposed globally.
  2. **Lightbox Title ID Mismatch (`documents.js` vs `index.html`):** `documents.js` line 229 queries `document.getElementById('lightbox-title')`, whereas `index.html` line 1728 defines `id="lightbox-modal-title"`.
  3. **Demo Mode `saveDocument` (`documents.js` lines 341–345):** Passes `formData` (key `id`) instead of `document_id` and omits `selectedFileToUpload` in Demo Mode, so editing/attaching files in Demo Mode does not update the file preview or match `x.document_id`.
  4. **`showToast` HTML Injection (`dom.js` line 27):** Inserts `message` directly into `innerHTML` without `escapeHtml()`—if a database error or filename contains HTML characters, it isn't escaped.

---

## 6. Data Visualization & Exploratory Data Analysis (EDADV)

### 6.1 Dashboard & Reports Chart.js Visualizations (`src/js/charts/dashboardCharts.js`)

- **`renderExpenseCategoryChart(canvasId, expenses)`:** Doughnut chart (`cutout: '68%'`) filtering `type !== 'Income'`, sorted descending by category total, with custom `donutCenterTextPlugin` displaying compact INR total (`₹50k`, `₹1.2L`) and category count inside the donut hole.
- **`renderMonthlyTrendChart(canvasId, expenses)`:** Grouped Bar chart comparing monthly `Income` (`#10b981`) vs `Expenses` (`#f43f5e`) grouped by `YYYY-MM`, with compact INR Y-axis formatting and `Net Savings` computed dynamically in tooltips (`afterBody`).
- **`renderAssetCategoryChart(canvasId, assets)`:** Pie chart on Reports view summing `purchase_price` by `category`.
- All charts destroy prior instances before re-rendering and toggle an `.chart-empty-placeholder` div when datasets are empty.

### 6.2 In-App EDA Lab (`src/js/modules/edaLab.js`)

Loads `/data/lifedesk_dataset.csv` (or any user-uploaded `.csv` via file picker / drag-and-drop, in-browser only):
1. **CSV Parser (`parseCSV`, `parseCSVLine`):** Handles quoted fields and casts 8 numeric columns (`amount_inr`, `monthly_income_inr`, `income_spent_pct`, `days_to_due`, `asset_purchase_price_inr`, `warranty_period_months`, `days_to_warranty_expiry`, `days_to_document_expiry`).
2. **Overview KPIs:** Total Analyzed Records, Feature Columns, Sample Total Spend, Dataset Time Horizon (`min..max` of `expense_date`).
3. **Data Cleaning & Integrity Audit:** Computes total missing cells & completeness %, duplicate `record_id` keys, IQR upper-fence outliers ($Q_3 + 1.5 \times (Q_3 - Q_1)$) on `amount_inr`, and non-positive amount violations. Includes a non-destructive `Run Cleaning Audit` simulation button.
4. **Parametric Descriptive Statistics Table:** Calculates Count ($N$), Mean ($\mu$), Median ($Q_2$), Population Std Dev ($\sigma$), Min, and Max for `amount_inr`, `monthly_income_inr`, `asset_purchase_price_inr`, and `income_spent_pct`.
5. **4 Interactive Chart.js Plots + 50/30/20 Health Panel:**
   - *Monthly Expenditure Trend* (gradient-filled line chart)
   - *Spending by Category Distribution* (doughnut, top 7 + Other)
   - *Payment Mode Share* (horizontal bar chart)
   - *Need Classification* (Essential vs. Non-Essential doughnut + 50/30/20 budget health bars)
6. **Feature Engineering & Academic Insights Panels:** Documents derived attributes (`month`, `weekday`, `income_spent_pct`, `days_to_due`, `warranty_status`) and computes live dominant category, payment channel, necessity ratio, and average transaction insights.
7. **Dataset Browser & Export:** Search (description, category, merchant, payment_mode), category dropdown, 12-row pagination, and CSV download (`lifedesk_synthetic_1100_dataset.csv`).

### 6.3 Offline Python & Jupyter Pipeline (`eda/`)

1. **`eda/export_data.py`:** Reads `eda/sample_data/lifedesk_dataset.csv`, masks `user_name` with SHA-256 (`USER_<first 6 uppercase hex chars>`), and writes `eda/sample_data/anonymized_lifedesk_export.csv`. *(Note: reads local CSV directly; does not currently pull live rows from Supabase/PostgreSQL.)*
2. **`eda/lifedesk_eda.ipynb`:** 8-section notebook using `pandas`, `numpy`, `matplotlib`, and `seaborn`:
   - Section 1: Ingestion of `anonymized_lifedesk_export.csv`
   - Section 2: Duplicate `record_id` check, missing value audit, `pd.to_datetime` conversion across 6 date columns, `.describe()`
   - Section 3: Univariate spending distribution (`sns.histplot` + KDE + median line)
   - Section 4: Spending by category (`groupby` sum/count/mean + horizontal `sns.barplot`)
   - Section 5: Payment mode distribution (`plt.pie`)
   - Section 6: Asset portfolio value by category + warranty status breakdown
   - Section 7: Document expiration health check (`document_status` barplot)
   - Section 8: Integrated project conclusions

### 6.4 Synthetic Dataset Schema (1,100 Rows × 40 Columns)

Verified directly on `public/data/lifedesk_dataset.csv` and `eda/sample_data/anonymized_lifedesk_export.csv` (both 1,101 lines = header + 1,100 rows, 40 columns):

- **Identity & Demographics (6):** `record_id`, `user_id`, `user_name`, `age_group`, `city`, `occupation`
- **Transaction & Finance (9):** `expense_date`, `month`, `category`, `description`, `merchant`, `amount_inr`, `payment_mode`, `is_recurring`, `need_type`
- **Bills & Reminders (5):** `linked_asset`, `payment_status`, `due_date`, `reminder_priority`, `reminder_status`
- **Derived Temporal & Ratios (5):** `weekday`, `fiscal_quarter`, `monthly_income_inr`, `income_spent_pct`, `days_to_due`
- **Assets & Warranties (10):** `reference_asset`, `asset_category`, `asset_purchase_date`, `asset_purchase_price_inr`, `asset_condition`, `last_service_date`, `warranty_period_months`, `warranty_end_date`, `warranty_status`, `days_to_warranty_expiry`
- **Documents (5):** `document_type`, `document_issue_date`, `document_expiry_date`, `document_status`, `days_to_document_expiry`

---

## 7. Security, Testing, Setup & Deployment

### Security Posture Summary
- **Implemented:** Supabase JWT authentication, PostgreSQL RLS on all 7 tables (`auth.uid() = user_id`), explicit role grants to `authenticated` only, parameterized PostgREST queries, `.gitignore` protection for `.env*`, and `escapeHtml()` across data tables and dashboard lists.
- **Needs Attention:** Storage bucket RLS & private signed URLs for `documents`, server-side ownership validation if moving to a custom API, `showToast` HTML escaping, `file_path` URL scheme validation, and ensuring `SUPABASE_SERVICE_ROLE_KEY` is strictly server-side only.

### Testing Status
- **Automated Tests:** **None currently implemented** (`package.json` has no test runner or test scripts).
- **Manual Database Verification:** `sql/database_verification.sql` and `sql/database_audit.sql` exist for running checks in the Supabase SQL Editor.

### Quick Setup & Execution Commands
```powershell
# 1. Install frontend dependencies
npm install

# 2. Configure Supabase environment (fill in real project URL and anon/publishable key)
Copy-Item .env.example .env.local

# 3. Apply SQL in Supabase SQL Editor:
#    - Fresh project: sql/database_schema.sql (+ ALTER TABLE documents for file_path, file_name, file_type)
#    - Existing project: sql/database_migration_existing.sql, then verify with sql/database_verification.sql

# 4. Run frontend dev server (http://localhost:5173)
npm run dev

# 5. Production build & preview
npm run build
npm run preview

# 6. Optional Offline Python EDA
py -m pip install -r eda/requirements.txt
py eda/export_data.py
jupyter notebook eda/lifedesk_eda.ipynb
```
