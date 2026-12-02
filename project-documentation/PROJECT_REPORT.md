# LifeDesk — Your Personal Management System
## Complete Technical Project Report

---

## 1. Cover Page

| Field | Details |
| :--- | :--- |
| **Project Title** | **LifeDesk — Your Personal Management System** |
| **Project Type** | Integrated Semester Project: Full Stack Development (FSD-1), Database Management Systems (DBMS), and Exploratory Data Analysis & Data Visualization (EDADV) |
| **Architecture** | Client-Side Single-Page Application (Vite + ES Modules) + Supabase Cloud (PostgreSQL BaaS) + Python/Jupyter EDA |
| **Repository** | `LifeDesk_P_Fresh` |
| **Version** | `1.0.0` (from `package.json`) |
| **Documentation Date** | December 2026 |

---

## 2. Project Title

**LifeDesk — Your Personal Management System**

---

## 3. Abstract

**LifeDesk** is an integrated personal management web application designed to consolidate everyday personal records—income and expenses, personal assets and warranties, critical documents with expiry tracking, recurring bills, maintenance service logs, and task reminders—into a single, unified dashboard. Built with **Vite**, **Vanilla JavaScript (ES Modules)**, **HTML5**, **CSS3**, and **Chart.js**, the application communicates with **Supabase Cloud** (`@supabase/supabase-js`) for JWT-based authentication, **PostgreSQL** persistence normalized to **Third Normal Form (3NF)** with **Row Level Security (RLS)**, and file attachment storage. Additionally, LifeDesk includes an **in-memory Demo Mode** for frictionless exploration and a dual **Exploratory Data Analysis (EDA)** suite—featuring both an interactive in-browser **EDA Lab** and an offline **Python/Jupyter** analytics pipeline—operating on a 1,100-row, 40-column synthetic personal management dataset.

---

## 4. Introduction

Managing personal finances, physical assets, legal/identity documents, recurring utility bills, and maintenance schedules typically requires juggling multiple disconnected apps, spreadsheets, and paper folders. LifeDesk unifies these workflows into a responsive Single-Page Application (SPA) tailored for Indian users (formatting currency in INR `₹` via `Intl.NumberFormat('en-IN')` and supporting local payment channels such as UPI, Net Banking, Credit/Debit Cards, and Cash).

---

## 5. Problem Statement

Individuals frequently face:
1. **Fragmented Records:** Expenses, bills, asset warranties, and document expiry dates are stored in separate places, making holistic tracking difficult.
2. **Missed Deadlines:** Late bill payments, expired vehicle PUC/insurance certificates, and lapsed warranties lead to financial penalties and compliance risks.
3. **Lack of Asset-to-Maintenance Traceability:** Repair costs are rarely linked back to the specific assets that incurred them.
4. **Limited Analytical Visibility:** Raw transaction lists do not automatically reveal spending categories, cashflow trends, or necessity vs. discretionary ratios.

---

## 6. Objectives

1. **Centralized CRUD Management:** Provide complete Create, Read, Update, and Delete (CRUD) operations across Expenses/Income, Assets, Documents, Bills, Reminders, and Maintenance Logs.
2. **Relational Database Integrity (DBMS):** Design a 3NF-normalized PostgreSQL schema with primary/foreign keys, `CHECK` constraints, indexes, triggers, and strict per-user Row Level Security (RLS).
3. **Proactive Dashboard & Alerts (FSD-1):** Surface real-time KPIs, urgent due-bill alerts, expiring document warnings (within 30 days or expired), and pending tasks on a single dashboard.
4. **Interactive & Offline Data Analytics (EDADV):** Deliver live Chart.js visualizations in the web app alongside an in-browser EDA Lab and a Python/Jupyter Notebook for statistical auditing and visualization.
5. **Safe Exploration:** Offer an isolated, in-memory Demo Mode so evaluators and new users can test all workflows without configuring a database or risking personal records.

---

## 7. Project Scope

### In Scope
- Email/password authentication (Sign Up, Sign In, Sign Out, session restoration) via Supabase Auth.
- Full CRUD for 6 core modules (`expenses`, `assets`, `documents`, `bills`, `reminders`, `maintenance`).
- Document attachment upload (JPG, PNG, WebP, PDF up to 5 MB) with thumbnail previews and a lightbox viewer.
- Interactive Dashboard, Analytics & Reports view, and in-browser EDA Lab.
- Offline Python anonymization script (`eda/export_data.py`) and Jupyter Notebook (`eda/lifedesk_eda.ipynb`).

### Out of Scope / Not Implemented
- Custom Node.js/Express backend server (handled via Supabase BaaS).
- Profile editing or account deletion in the UI (`view-profile` is read-only).
- Automated unit, integration, or E2E test suites.
- Automated email/SMS/push notifications (alerts are visual in-app badges and dashboard cards).

---

## 8. Technology Stack

### 8.1 Frontend (Implemented)
| Technology | Version / Details | Where Used | Role in Architecture |
| :--- | :--- | :--- | :--- |
| **HTML5** | Semantic SPA shell | `index.html` | Defines auth screen, sidebar, topbar, 10 `.view-section` views, and 7 `.modal` dialogs. |
| **CSS3** | Custom Properties, Grid, Flexbox | `src/css/main.css`, `layout.css`, `components.css`, `modules.css` | Provides theming, responsive sidebar drawer (`@media (max-width: 900px)`), cards, tables, modals, and toasts. |
| **JavaScript (ES Modules)** | Vanilla ES6+ (`"type": "module"`) | `src/js/**/*.js` | Powers routing, state caching, form validation, DOM rendering, and Supabase integration without a UI framework. |
| **Vite** | `^6.2.0` (`devDependency`) | `vite.config.js`, `package.json` | Dev server on port `5173`, ES module bundling (`vite build`), and `.env.local` `VITE_*` injection. |
| **Chart.js** | `^4.4.8` (`dependency`) | `src/js/charts/dashboardCharts.js`, `src/js/modules/edaLab.js` | Renders HTML5 Canvas charts (Doughnut, Bar, Line, Pie) dynamically. |

### 8.2 Backend & Database (Implemented via Supabase BaaS)
| Technology | Version / Details | Where Used | Role in Architecture |
| :--- | :--- | :--- | :--- |
| **@supabase/supabase-js** | `^2.49.1` (`dependency`) | `src/js/config/supabase.js`, `authService.js`, `src/js/modules/*.js` | Client SDK for Supabase Auth, PostgREST database queries, and Storage uploads. |
| **PostgreSQL** | Hosted on Supabase Cloud | `sql/*.sql` | 7 normalized 3NF tables, `CHECK` constraints, indexes, PL/pgSQL trigger, and RLS policies. |
| **Supabase Auth & Storage** | GoTrue + Object Storage | `authService.js`, `documents.js` | JWT authentication (`auth.users`) and file storage (`documents` bucket). |

### 8.3 Data Analysis & Visualization (Implemented in `eda/`)
| Technology | Version Constraint (`eda/requirements.txt`) | Where Used | Role in Architecture |
| :--- | :--- | :--- | :--- |
| **Python 3** | Standard library (`os`, `csv`, `hashlib`) | `eda/export_data.py` | Anonymizes PII (`user_name` → `USER_<6HEX>`) before analysis. |
| **Pandas** | `>=2.0.0` | `eda/lifedesk_eda.ipynb` | CSV ingestion, duplicate/null auditing, datetime parsing, groupby aggregations. |
| **NumPy** | `>=1.24.0` | `eda/lifedesk_eda.ipynb` | Imported for numerical array/statistical support. |
| **Matplotlib** | `>=3.7.0` | `eda/lifedesk_eda.ipynb` | Base plotting engine, figure sizing, pie chart, bar labels, and titles. |
| **Seaborn** | `>=0.12.0` | `eda/lifedesk_eda.ipynb` | Histplot with KDE, category/asset/warranty/document barplots. |
| **Jupyter** | `>=1.0.0` | `eda/lifedesk_eda.ipynb` | Interactive notebook environment. |
| **python-dotenv** | `>=1.0.0` | Listed in `eda/requirements.txt` | Installed dependency for env loading; **not imported** in `export_data.py` or `lifedesk_eda.ipynb`. |

---

## 9. System Requirements

- **Client Browser:** Modern evergreen browser supporting ES Modules, HTML5 Canvas, `FileReader`, and CSS Grid/Flexbox (Chrome, Edge, Firefox, Safari).
- **Development Environment:** Node.js v18+, npm, Git.
- **Database Environment:** Supabase project (PostgreSQL 15+ on Supabase Cloud).
- **EDA Environment (Optional):** Python 3.10+, pip, Jupyter Notebook.

---

## 10. System Architecture

*(See [PROJECT_ARCHITECTURE.md](file:///d:/FSD%20-%20EDADV%20-%20DBMS%20Combined%20Project/LifeDesk_P_Fresh/project-documentation/PROJECT_ARCHITECTURE.md) for all 4 detailed diagrams.)*

```mermaid
flowchart TD
    User["User Browser"] --> SPA["Vite SPA (index.html + ES Modules)"]
    SPA -->|"Demo Mode"| Demo["In-Memory Store (demoData.js)"]
    SPA -->|"Authenticated"| SDK["@supabase/supabase-js"]
    SPA -->|"EDA Lab"| CSV["/public/data/lifedesk_dataset.csv"]
    SDK --> Auth["Supabase Auth (JWT)"]
    SDK --> DB["PostgreSQL (7 3NF Tables + RLS)"]
    SDK --> Storage["Supabase Storage ('documents' bucket)"]
```

---

## 11. Frontend Implementation

### 11.1 Architecture & Routing
- **Entry Point:** `src/js/app.js` calls `bootstrap()` on `DOMContentLoaded`. It initializes auth UI, router, all 6 CRUD modules, dashboard, demo mode UI, and global modal close handlers.
- **Client-Side Router:** `src/js/router.js` toggles `.active` on `<section id="view-<name>" class="view-section">` and `.nav-link` items without page reloads, updates `#current-page-title`, closes the mobile drawer, and fires `onViewChange` callbacks.

### 11.2 Pages / Views (10 Views in `index.html`)
1. **Dashboard (`view-dashboard`):** 5 clickable KPI cards (`stat-monthly-expense`, `stat-total-assets`, `stat-pending-bills`, `stat-pending-reminders`, `stat-expiring-docs`), 5 Quick Action buttons, 2 Chart.js charts, and 3 urgent alert lists (`dashboard-due-bills`, `dashboard-expiring-docs`, `dashboard-pending-reminders`).
2. **Expenses & Income (`view-expenses`):** Table with date, type badge, category, note, payment mode, signed INR amount, search/category filter, and Add/Edit/Delete actions.
3. **Assets (`view-assets`):** Table with asset name, category badge, purchase date, price, dynamic warranty expiry badge (`getExpiryBadge()`), notes, search/category filter.
4. **Documents (`view-documents`):** Table with thumbnail/PDF badge, name, category, issue/expiry dates, expiry countdown badge, notes, Lightbox viewer (`modal-lightbox`), and file upload (Supabase Storage + Base64 fallback).
5. **Bills (`view-bills`):** Table with bill name, category, amount, due date (with overdue/due-soon highlights), status badge, one-click `Mark Paid` / `Mark Unpaid` toggle, search/status filter.
6. **Reminders (`view-reminders`):** Table with completion checkbox, strikethrough title when completed, due date, priority badge (`Low`/`Medium`/`High`), status badge, search/status filter.
7. **Maintenance (`view-maintenance`):** Table with service date, linked asset badge (resolved via Supabase join or `getCachedAssets()`), description, service cost, total cost summary, and description search.
8. **Analytics & Reports (`view-reports`):** 3 KPIs (`reports-total-spent`, `reports-total-income`, `reports-net-balance`) and 3 Chart.js charts (`chart-reports-expense-cat`, `chart-reports-monthly-trend`, `chart-reports-asset-cat`).
9. **EDA Lab (`view-eda`):** Loads `/data/lifedesk_dataset.csv` (1,100 rows), renders overview cards, cleaning audit badges, descriptive statistics table, 4 Chart.js charts, feature engineering cards, dynamic insights, paginated table (12 rows/page), custom CSV upload, and CSV download.
10. **Profile (`view-profile`):** Displays read-only user details (Full Name, Email, Supabase UID, Account Created) and database security summary.

### 11.3 Validation, Security & UX Utilities
- **HTML Escaping:** `escapeHtml()` in `src/js/utils/formatters.js` sanitizes user-entered strings before injecting into `innerHTML` in tables and dashboard lists.
- **Notifications & Loading States:** `src/js/utils/dom.js` provides `showToast()`, `openModal()`, `closeModal()`, `setButtonLoading()`, `showFormError()`, and `clearFormError()`.

---

## 12. Backend Implementation

LifeDesk has **no custom backend server** (no Node.js/Express/Python API server). All backend operations are executed directly from the browser using `@supabase/supabase-js`:
- **Authentication:** `supabase.auth.signUp`, `signInWithPassword`, `signOut`, `getSession`, `onAuthStateChange`.
- **Database CRUD:** `supabase.from('<table>').select/insert/update/delete` over PostgREST HTTPS.
- **File Storage:** `supabase.storage.from('documents').upload` and `getPublicUrl`.
- **Authorization:** Enforced server-side by PostgreSQL RLS policies (`auth.uid() = user_id`), supplemented by `.eq('user_id', user.id)` filters in client queries.

*(See [API_DOCUMENTATION.md](file:///d:/FSD%20-%20EDADV%20-%20DBMS%20Combined%20Project/LifeDesk_P_Fresh/project-documentation/API_DOCUMENTATION.md) for the complete endpoint table.)*

---

## 13. Database Design

The database uses **PostgreSQL** on Supabase with **7 tables** normalized to **3NF**:
1. `public.profiles` (`id` PK/FK → `auth.users.id`)
2. `public.assets` (`asset_id` PK, `user_id` FK)
3. `public.documents` (`document_id` PK, `user_id` FK)
4. `public.expenses` (`expense_id` PK, `user_id` FK)
5. `public.bills` (`bill_id` PK, `user_id` FK)
6. `public.reminders` (`reminder_id` PK, `user_id` FK)
7. `public.maintenance` (`maintenance_id` PK, `user_id` FK, `asset_id` FK → `public.assets.asset_id ON DELETE SET NULL`)

*(See [DATABASE_DOCUMENTATION.md](file:///d:/FSD%20-%20EDADV%20-%20DBMS%20Combined%20Project/LifeDesk_P_Fresh/project-documentation/DATABASE_DOCUMENTATION.md) for full column-by-column tables, constraints, indexes, triggers, RLS policies, schema discrepancies, and the Mermaid ER diagram.)*

---

## 14. CRUD Operations

| Module | Create | Read | Update | Delete | Missing / Notes |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Expenses & Income** (`expenses.js`) | `saveExpense()` (`insert`) | `fetchExpenses()` (`select *` ordered by `expense_date desc`) | `saveExpense()` (`update` by `expense_id`) | `deleteExpense()` (`delete` by `expense_id`) | Complete |
| **Assets** (`assets.js`) | `saveAsset()` (`insert`) | `fetchAssets()` (`select *` ordered by `created_at desc`) | `saveAsset()` (`update` by `asset_id`) | `deleteAsset()` (`delete` by `asset_id`) | Complete |
| **Documents** (`documents.js`) | `saveDocument()` (`insert` + optional file upload) | `fetchDocuments()` (`select *` ordered by `expiry_date asc`) | `saveDocument()` (`update` by `document_id`) | `deleteDocument()` (`delete` by `document_id`) | Complete (requires `file_path`, `file_name`, `file_type` columns in DB) |
| **Bills** (`bills.js`) | `saveBill()` (`insert`) | `fetchBills()` (`select *` ordered by `due_date asc`) | `saveBill()` & `updateBillStatus()` (`Pending` ↔ `Paid`) | `deleteBill()` (`delete` by `bill_id`) | Complete |
| **Reminders** (`reminders.js`) | `saveReminder()` (`insert`) | `fetchReminders()` (`select *` ordered by `due_date asc`) | `saveReminder()` & `updateReminderStatus()` (`Pending` ↔ `Completed`) | `deleteReminder()` (`delete` by `reminder_id`) | Complete |
| **Maintenance** (`maintenance.js`) | `saveMaintenance()` (`insert`) | `fetchMaintenance()` (`select *, assets (asset_id, asset_name)`) | `saveMaintenance()` (`update` by `maintenance_id`) | `deleteMaintenance()` (`delete` by `maintenance_id`) | Complete |
| **Profiles** (`authService.js`) | Auto-created by DB trigger `handle_new_user()` | `fetchProfile()` (`select id, full_name, created_at`) | **Not implemented** in UI/JS | **Not implemented** in UI/JS | Read-only in `view-profile` |

---

## 15. Module-Wise Explanation

1. **Income & Expense Management (`expenses.js`):** Supports both `Expense` and `Income` types, 12 categories, 5 payment modes, live totals (`Spent` vs `Income`), search, and category filter. Feeds Dashboard KPIs, Dashboard charts, and Reports view.
2. **Asset Management (`assets.js`):** Tracks asset name, category, purchase date/price, warranty end date, and notes. Dynamically computes warranty status badges (`Active`, `Expiring in Xd`, `Expired`). Supplies asset options to `maintenance.js`.
3. **Recurring Bills (`bills.js`):** Tracks bill name, amount, due date, category, notes, and `Pending`/`Paid` status. Highlights overdue and due-soon (≤ 3 days) bills. Feeds Dashboard's Pending Bills KPI and Due Bills alert list.
4. **Maintenance Logs (`maintenance.js`):** Logs service date, description, cost, and optional `asset_id` foreign key linking to `assets`. Joins `assets` for display and computes total maintenance spending.
5. **Critical Documents (`documents.js`):** Tracks document name, category, issue date, expiry date, notes, and optional file attachment (JPG/PNG/WebP/PDF ≤ 5 MB). Includes thumbnail gallery and Lightbox viewer. Feeds Dashboard's Expiring Documents KPI and alert list (≤ 30 days).
6. **Tasks & Reminders (`reminders.js`):** Tracks title, due date, priority (`Low`/`Medium`/`High`), status (`Pending`/`Completed`), and notes. Includes inline checkbox toggling. Feeds Dashboard's Pending Reminders KPI and alert list.
7. **Dashboard (`dashboard.js`):** Aggregates all 5 cached modules into 5 KPI cards, 2 charts, 3 urgent lists, and 5 quick-add modal triggers.
8. **Reports & Analytics (`app.js`, `dashboardCharts.js`):** Computes lifetime Total Spent, Total Income, and Net Balance, plus 3 Chart.js charts.
9. **EDA Lab (`edaLab.js`):** Self-contained in-browser analytics module on the 1,100-row dataset (plus custom CSV upload).
10. **Authentication & Demo Mode (`authService.js`, `authUI.js`, `demoData.js`):** Manages Supabase Auth sessions and isolated in-memory demo data.

---

## 16. EDA and Data Analysis

### 16.1 Dataset Structure & Source
- **Files:** `eda/sample_data/lifedesk_dataset.csv`, `eda/sample_data/anonymized_lifedesk_export.csv`, and `public/data/lifedesk_dataset.csv` (all **1,100 rows × 40 columns**).
- **Date Range:** `2025-10-01` to `2026-10-19`.
- **Execution Flow:**
  1. `eda/export_data.py` reads `lifedesk_dataset.csv`, hashes `user_name` using SHA-256 (`USER_<6HEX>`), and writes `anonymized_lifedesk_export.csv`.
  2. `eda/lifedesk_eda.ipynb` loads `anonymized_lifedesk_export.csv` with Pandas, runs duplicate & missing-value audits, parses 6 date columns, computes descriptive statistics, and generates 5 Matplotlib/Seaborn figures.
  3. `src/js/modules/edaLab.js` loads `/data/lifedesk_dataset.csv` in the browser and computes live stats and 4 Chart.js charts.

### 16.2 Verified Dataset Statistics (Calculated Directly from `lifedesk_dataset.csv`)
- **Primary Key Uniqueness:** 1,100 unique `record_id` values (**0 duplicates**).
- **Missing Values:** 76 empty cells total across 3 optional columns: `description` (34), `merchant` (15), `payment_mode` (27). Zero missing values in core numeric/date columns.
- **Descriptive Statistics:**

| Column | Count | Sum | Mean | Median | Min | Max | Std Dev |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `amount_inr` | 1,100 | ₹2,540,288.79 | ₹2,309.35 | ₹1,609.64 | ₹106.41 | ₹21,950.00 | ₹2,387.02 |
| `monthly_income_inr` | 1,100 | ₹87,230,500.00 | ₹79,300.45 | ₹72,000.00 | ₹7,500.00 | ₹220,000.00 | ₹57,975.95 |
| `income_spent_pct` | 1,100 | 8,644.46 | 7.86% | 2.63% | 0.07% | 91.88% | 12.75% |
| `asset_purchase_price_inr` | 1,100 | ₹548,315,900.00 | ₹498,469.00 | ₹192,300.00 | ₹1,700.00 | ₹1,798,400.00 | ₹590,775.05 |

- **Key Analytical Findings:**
  - **Top Spending Categories:** Groceries (₹483,554.50 / 19.0%), Rent (₹375,200.00 / 14.8%), Shopping (₹255,073.57 / 10.0%), Insurance (₹241,792.85), Education (₹230,608.94), Maintenance (₹178,995.66).
  - **Payment Mode Adoption:** UPI leads with 492 transactions (44.7%), followed by Credit Card (164 / 14.9%), Cash (164 / 14.9%), Debit Card (132 / 12.0%), Net Banking (121 / 11.0%), and missing (27 / 2.5%).
  - **Need Classification:** Essential spending accounts for ₹1,967,344.38 (**77.4%**) vs. Non-Essential ₹572,944.41 (**22.6%**).
  - **Warranty & Document Health:** Warranties — Expired (606), Active (445), Expiring Soon (49). Documents — Active (860), Expiring Soon (182), Expired (58).
  - **Correlation Analysis:** Formal Pearson correlation matrices/heatmaps are **not implemented** in either `lifedesk_eda.ipynb` or `edaLab.js`.

---

## 17. Data Visualization

All frontend charts are rendered dynamically on HTML5 `<canvas>` elements using **Chart.js 4.4.8**:

| Chart | Type | Location | Data Source | Purpose |
| :--- | :--- | :--- | :--- | :--- |
| Expense Category Breakdown | Doughnut (`cutout: '65%'`) | Dashboard & Reports | `expenses` cache (filtered `type !== 'Income'`) | Shows spending share by category with INR + % tooltips. |
| Monthly Cashflow | Grouped Bar | Dashboard & Reports | `expenses` cache grouped by `YYYY-MM` | Compares monthly Expenses (red) vs. Income (green). |
| Asset Portfolio by Category | Pie | Reports | `assets` cache | Shows asset value distribution by category. |
| EDA Monthly Spend Trend | Area Line | EDA Lab | `lifedesk_dataset.csv` / custom CSV | Tracks total monthly spend across 2025-10 to 2026-10. |
| EDA Category Expenditure | Horizontal Bar | EDA Lab | `lifedesk_dataset.csv` / custom CSV | Ranks spending categories by total INR. |
| EDA Payment Mode Split | Doughnut | EDA Lab | `lifedesk_dataset.csv` / custom CSV | Shows transaction count distribution by payment channel. |
| EDA Need Type Allocation | Pie | EDA Lab | `lifedesk_dataset.csv` / custom CSV | Compares Essential vs. Non-Essential spending. |

---

## 18. Complete Workflow

1. **Startup:** `app.js` checks `isConfigured` (`supabase.js`). If `.env.local` is missing, `#config-warning-banner` is shown. `initAuth()` checks for an existing Supabase session.
2. **Entry:** Unauthenticated users see `#auth-wrapper` (Sign In, Create Account, or Explore Demo Mode).
3. **Authentication / Demo:** Signing in triggers `onAuthChange`, loads all 6 tables concurrently via `Promise.all()` in `loadAllUserData()`, and navigates to `dashboard`. Clicking Explore Demo loads `demoData.js` into module caches instead.
4. **CRUD Cycle:** User opens a modal, fills fields, and submits → JS validates inputs → calls Supabase PostgREST (or Demo Store) → re-fetches module cache → re-renders table → fires `onDataChangedCallback` → `dashboard.js` and `updateReportsView()` refresh KPIs and charts.
5. **EDA:** Navigating to `eda` triggers `initEdaLab()`, fetching `/data/lifedesk_dataset.csv` and rendering audits, statistics, charts, and paginated rows.

---

## 19. API Documentation

*(See [API_DOCUMENTATION.md](file:///d:/FSD%20-%20EDADV%20-%20DBMS%20Combined%20Project/LifeDesk_P_Fresh/project-documentation/API_DOCUMENTATION.md) for the full table of Supabase Auth, PostgREST, and Storage operations.)*

---

## 20. Installation and Execution

*(See [SETUP_GUIDE.md](file:///d:/FSD%20-%20EDADV%20-%20DBMS%20Combined%20Project/LifeDesk_P_Fresh/project-documentation/SETUP_GUIDE.md) for complete step-by-step instructions, `npm run dev` / `build` / `preview`, `.env.local` setup, Supabase SQL setup, and Python EDA execution.)*

---

## 21. Security Analysis

| Area | Current Implementation | Verified Risk / Observation |
| :--- | :--- | :--- |
| **Authentication** | Managed by Supabase Auth (`signUp`, `signInWithPassword`, JWT auto-refresh). Passwords are never stored in `public` tables. | Password minimum length is 6 characters (enforced in `authUI.js` and HTML `minlength="6"`). |
| **Authorization & DB Access** | PostgreSQL RLS enabled on all 7 tables (`auth.uid() = user_id`), plus `.eq('user_id', user.id)` in JS queries. | Strong server-side isolation when `sql/database_schema.sql` / `database_rls_policies.sql` is applied. |
| **SQL Injection** | Parameterized PostgREST queries via `@supabase/supabase-js` SDK; no raw string-concatenated SQL in frontend. | Low SQLi risk. |
| **XSS Protection** | `escapeHtml()` is used across all table renderers and dashboard alert lists. | **Minor gaps:** `showToast()` in `dom.js` injects `message` directly into `innerHTML` without `escapeHtml()`; `documents.js` injects `item.file_path` into `src`/`href` without URL scheme validation. |
| **Environment Variables** | `.env.example` documents `VITE_SUPABASE_URL` and `VITE_SUPABASE_PUBLISHABLE_KEY`; `.gitignore` excludes `.env*`. | `VITE_*` variables are bundled into client JS by design (safe only for public `anon`/publishable key, never `service_role`). |
| **Client-Side Validation** | HTML5 `required`/`min` attributes + JS checks before submit, backed by PostgreSQL `CHECK` constraints. | Consistent two-layer validation. |
| **Error Handling** | `try/catch` blocks log errors to `console.error` and display `err.message` in toasts/banners. | Raw Supabase error messages are surfaced to the user. |

---

## 22. Testing

- **Automated Tests:** **Not implemented.** `package.json` contains no test runner (no Jest, Vitest, Mocha, Playwright, or Cypress) and there are no `*.test.js` or `*.spec.js` files in the repository.
- **Database Verification:** `sql/database_verification.sql` and `sql/database_audit.sql` provide manual SQL inspection queries for Supabase SQL Editor.
- **In-App Cleaning Simulation:** `edaLab.js` includes a `btn-eda-simulate-clean` button that displays a simulated toast message; it is not an automated test suite.
- **Potential Failure Points:** Schema mismatch if `sql/schema.sql` (`id` PK) is used instead of `sql/database_schema.sql` (`*_id` PKs); missing `file_path`/`file_name`/`file_type` columns on `public.documents` when uploading attachments.

---

## 23. Results and Observations

- All 6 personal management modules, Dashboard, Reports, Demo Mode, and EDA Lab are **fully implemented** in the frontend.
- The 1,100-row synthetic dataset is clean (0 duplicate primary keys, 0 negative amounts, 76 empty cells only in optional text/mode fields).
- Two documentation/schema discrepancies were discovered by reading the actual code:
  1. `sql/schema.sql` vs. `sql/database_schema.sql` primary key naming (`id` vs. `<table>_id`).
  2. `documents.js` attachment columns (`file_path`, `file_name`, `file_type`) and `'documents'` Storage bucket are implemented in JS but absent from `sql/` DDL scripts.

---

## 24. Project Strengths

1. **Zero-Build-Overhead Modularity:** Clean separation of concerns (`config/`, `auth/`, `modules/`, `charts/`, `utils/`) using native ES Modules.
2. **Strong DBMS Design:** 3NF relational schema, `CHECK` constraints, `ON DELETE CASCADE` / `SET NULL` integrity, performance indexes, and RLS.
3. **Demo Mode:** Instant, zero-config exploration with full in-memory CRUD.
4. **Dual EDA Integration:** Both live browser-based EDA Lab (with custom CSV upload) and reproducible Python/Jupyter analysis.

---

## 25. Limitations

1. **No Automated Test Coverage:** Zero unit, integration, or E2E tests.
2. **Read-Only Profile View:** Users cannot edit their `full_name`, change passwords, or delete their account from `view-profile`.
3. **Schema Drift Between SQL Files:** `sql/schema.sql` and `sql/database_schema.sql` differ in primary key names and columns, and `documents` attachment columns are missing from SQL DDL.
4. **Client-Side Filtering & Caching:** All user records are fetched into memory (`*Cache` arrays) on login; pagination is only implemented in `edaLab.js`, not in the 6 CRUD tables.
5. **Base64 Fallback Size:** If Supabase Storage fails, `documents.js` stores Base64 Data URLs directly in `file_path` text, which can bloat database rows.

---

## 26. Future Scope

### High Priority
1. **Unify SQL Schema:** Reconcile `sql/schema.sql` and `sql/database_schema.sql`, and add `file_path`, `file_name`, `file_type` columns + Storage bucket policies to SQL setup scripts.
2. **Automated Testing:** Add **Vitest** for unit testing `formatters.js`, `demoData.js`, and CSV parsing, plus **Playwright** for end-to-end CRUD and Demo Mode flows.
3. **Security Hardening:** Escape toast messages in `dom.js` and validate URL schemes in `documents.js`.

### Medium Priority
4. **Profile Management:** Implement profile editing (`UPDATE public.profiles`) and password reset flows.
5. **Automated Recurring Bills & Reminders:** Add recurring bill auto-generation and email/browser push notifications.
6. **Table Pagination & Export:** Add pagination and CSV/PDF export to Expenses, Assets, Bills, and Maintenance tables.

### Low Priority
7. **Advanced Analytics:** Add correlation heatmaps and predictive monthly spend forecasting in EDA Lab / Jupyter.
8. **PWA / Offline Sync:** Add a Service Worker for offline access and mobile installability.

---

## 27. Conclusion

**LifeDesk — Your Personal Management System** successfully integrates Full Stack Development, Database Management Systems, and Exploratory Data Analysis into a cohesive, practical web application. Its modular ES6 frontend, 3NF PostgreSQL + RLS backend via Supabase, in-memory Demo Mode, and dual Chart.js + Python/Jupyter analytics demonstrate sound software engineering and data management principles while leaving a clear roadmap for testing, schema unification, and feature expansion.

---

## 28. References

- Repository documentation: `README.md`, `sql/DATABASE_SETUP_GUIDE.md`, `.env.example`
- Package dependencies (`package.json`): `@supabase/supabase-js` (`^2.49.1`), `chart.js` (`^4.4.8`), `vite` (`^6.2.0`)
- Python dependencies (`eda/requirements.txt`): `pandas` (`>=2.0.0`), `numpy` (`>=1.24.0`), `matplotlib` (`>=3.7.0`), `seaborn` (`>=0.12.0`), `jupyter` (`>=1.0.0`), `python-dotenv` (`>=1.0.0`)

---

## 29. Complete File Inventory

*(See [FILE_INVENTORY.md](file:///d:/FSD%20-%20EDADV%20-%20DBMS%20Combined%20Project/LifeDesk_P_Fresh/project-documentation/FILE_INVENTORY.md) for the complete file-by-file table covering all 37 source, config, SQL, CSS, JS, and EDA files.)*
