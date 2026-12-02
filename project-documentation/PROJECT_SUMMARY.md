# LifeDesk — Project Summary

**Project Title:** LifeDesk — Your Personal Management System  
**Project Type:** Integrated Semester Project (Full Stack Development, Database Management Systems, and Exploratory Data Analysis & Data Visualization)  
**Repository:** `LifeDesk_P_Fresh`  

---

## 1. Executive Summary

**LifeDesk** is a centralized personal management web application that brings together everyday personal finance, asset tracking, document expiry monitoring, recurring bill management, maintenance logging, task reminders, and exploratory data analytics in a single-page application (SPA).

The system is architected as a **serverless / Backend-as-a-Service (BaaS)** web application:
- The **frontend** is built with **Vite 6.2.0**, **HTML5**, **modular CSS3**, **Vanilla JavaScript (ES Modules)**, and **Chart.js 4.4.8**.
- The **backend and database layer** is powered by **Supabase** (`@supabase/supabase-js` v2.49.1), providing PostgreSQL (3NF-normalized across 7 tables), JWT-based authentication (`auth.users`), Row Level Security (RLS), and object storage (`documents` bucket).
- An **in-browser Demo Mode** (`src/js/modules/demoData.js`) allows anyone to explore all modules with pre-populated realistic data without needing Supabase credentials or affecting personal database records.
- An **EDA & Data Visualization suite** exists in two forms: an interactive in-app **EDA Lab** (`src/js/modules/edaLab.js`) and an offline Python/Jupyter pipeline (`eda/export_data.py`, `eda/lifedesk_eda.ipynb`) analyzing a 1,100-row, 40-column synthetic dataset.

---

## 2. Main Features

| Module / Feature | Implementation Status | Key Capabilities |
| :--- | :--- | :--- |
| **Authentication & Session Management** | Implemented | Email/password Sign Up, Sign In, Sign Out, automatic session restore, and profile sync via `authService.js` and `authUI.js`. |
| **Demo Mode** | Implemented | One-click exploration with in-memory CRUD across all 6 core data modules (`demoData.js`). |
| **Dashboard Overview** | Implemented | 5 live KPI cards, Quick Action buttons, 2 Chart.js charts (Expense Category Doughnut, Monthly Cashflow Bar), and 3 urgent alert lists (Due Bills, Expiring Docs, Pending Reminders). |
| **Expenses & Income** | Implemented | Full CRUD, Expense vs Income type, category & payment mode tagging, INR formatting, search, and category filter (`expenses.js`). |
| **Assets & Personal Belongings** | Implemented | Full CRUD, purchase price & date, warranty expiry countdown badges, search, and category filter (`assets.js`). |
| **Documents & Expiry Tracking** | Implemented | Full CRUD, issue/expiry tracking, image/PDF attachment upload (Supabase Storage + Base64 fallback), thumbnail preview, and lightbox viewer (`documents.js`). *(Note: `file_path`, `file_name`, `file_type` columns are used in JS but not yet in `sql/` scripts.)* |
| **Bills & Payment Tracking** | Implemented | Full CRUD, one-click `Pending` ↔ `Paid` toggle, overdue/due-soon highlighting, search, and status filter (`bills.js`). |
| **Reminders & Tasks** | Implemented | Full CRUD, priority badges (`Low`, `Medium`, `High`), checkbox completion toggle, search, and status filter (`reminders.js`). |
| **Maintenance Records** | Implemented | Full CRUD, foreign-key linking to `assets`, service cost aggregation, and description search (`maintenance.js`). |
| **Analytics & Reports** | Implemented | Summary KPIs (Total Spent, Total Income, Net Balance) and 3 dynamic Chart.js visualizations (`app.js`, `dashboardCharts.js`). |
| **EDA Lab (In-App)** | Implemented | Loads `/data/lifedesk_dataset.csv` (1,100 rows × 40 cols), runs data cleaning audit, descriptive stats, 4 interactive Chart.js charts, paginated table, custom CSV upload, and CSV export (`edaLab.js`). |
| **Python / Jupyter EDA** | Implemented | `eda/export_data.py` (SHA-256 PII anonymization) and `eda/lifedesk_eda.ipynb` (Pandas, NumPy, Matplotlib, Seaborn analysis). |
| **User Profile Management** | Partial (Read-Only) | Displays Full Name, Email, Supabase UID, and Account Created date (`view-profile`). Profile editing/deletion is not implemented in UI. |
| **Automated Test Suite** | Not Implemented | No unit, integration, or E2E test framework is configured; only SQL verification/audit scripts exist. |

---

## 3. Technology Stack at a Glance

- **Frontend:** HTML5, CSS3 (4 modular stylesheets with CSS Custom Properties), Vanilla JavaScript (ES Modules), Vite `^6.2.0`, Chart.js `^4.4.8`
- **Backend / BaaS:** Supabase Auth, Supabase PostgREST API, Supabase Storage (`@supabase/supabase-js` `^2.49.1`) — *No custom Node.js/Express server*
- **Database:** PostgreSQL (hosted on Supabase Cloud), 7 tables in 3NF, Row Level Security (RLS), PL/pgSQL trigger (`handle_new_user`)
- **EDA & Data Science:** Python 3, Pandas (`>=2.0.0`), NumPy (`>=1.24.0`), Matplotlib (`>=3.7.0`), Seaborn (`>=0.12.0`), Jupyter (`>=1.0.0`)

---

## 4. Architecture Overview

```
Browser (Vite SPA: index.html + ES Modules + Chart.js)
   │
   ├──► Demo Mode (In-Memory Store: demoData.js)
   │
   ├──► Static Dataset (/public/data/lifedesk_dataset.csv → edaLab.js)
   │
   └──► Supabase Cloud (@supabase/supabase-js)
           ├── Supabase Auth (JWT + auth.users)
           ├── PostgREST API → PostgreSQL (7 tables + RLS + triggers)
           └── Supabase Storage ('documents' bucket)

Offline Analytics Pipeline:
   eda/sample_data/lifedesk_dataset.csv
      ──► eda/export_data.py ──► anonymized_lifedesk_export.csv
      ──► eda/lifedesk_eda.ipynb (Pandas, Matplotlib, Seaborn)
```

---

## 5. Project Status & Key Observations

- **Strengths:** Clean modular ES6 architecture, complete CRUD across 6 core personal management modules, strong PostgreSQL 3NF schema with RLS isolation, zero-friction Demo Mode, and dual EDA implementation (in-browser + Jupyter).
- **Key Discrepancies / Gaps to Note:**
  1. **SQL Schema Consistency:** `sql/schema.sql` uses `id` as primary keys, whereas `sql/database_schema.sql` and the frontend JS modules use table-specific primary keys (`asset_id`, `expense_id`, `document_id`, `bill_id`, `reminder_id`, `maintenance_id`).
  2. **Document Attachment Columns:** `documents.js` writes `file_path`, `file_name`, and `file_type` to `public.documents` and uploads to a `'documents'` Storage bucket, which are not defined in the `sql/` schema files.
  3. **Testing:** No automated tests exist in the repository.
