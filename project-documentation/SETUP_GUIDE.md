# LifeDesk — Installation & Setup Guide

This beginner-friendly guide explains how to install, configure, and run **LifeDesk — Your Personal Management System** locally on your machine.

---

## 1. Prerequisites & Required Software

Before starting, ensure the following tools are installed:

1. **Node.js (v18 or higher recommended)** and **npm**
   - Verify installation:
     ```bash
     node -v
     npm -v
     ```
2. **Git** (for cloning the repository)
   - Verify installation:
     ```bash
     git --version
     ```
3. **A Supabase Account & Project** (free tier works)
   - Required only if you want persistent cloud database storage and user authentication.
   - *Note:* You can still run the app and explore all features using **Demo Mode** without a Supabase project.
4. **Python (v3.10 or higher recommended)** *(Optional — required only for running the offline EDA Python script and Jupyter Notebook)*
   - Verify installation:
     ```bash
     py --version
     # or: python --version
     ```

---

## 2. Repository Setup & Dependency Installation

### Step 1: Clone the Repository (if not already on your machine)
```bash
git clone <your-repository-url>
cd LifeDesk_P_Fresh
```
*(If you already have the folder locally, simply open a terminal in `LifeDesk_P_Fresh`.)*

### Step 2: Install Node.js Dependencies
```bash
npm install
```
**What this does:** Reads `package.json` and `package-lock.json` and installs:
- `@supabase/supabase-js` (`^2.49.1`) — Official Supabase JavaScript client.
- `chart.js` (`^4.4.8`) — HTML5 Canvas charting library.
- `vite` (`^6.2.0`) — Development server and production bundler.

---

## 3. Environment Variable Configuration

LifeDesk uses Vite environment variables (prefixed with `VITE_`) to connect to Supabase safely from the browser.

### Step 1: Create `.env.local`
Copy `.env.example` to `.env.local`:

**On Windows (PowerShell):**
```powershell
Copy-Item .env.example .env.local
```
**On macOS / Linux / Git Bash:**
```bash
cp .env.example .env.local
```

### Step 2: Populate Your Supabase Keys
Open `.env.local` and replace the placeholder values with your project's credentials from **Supabase Dashboard → Project Settings → API**:

```env
VITE_SUPABASE_URL=https://your-actual-project-id.supabase.co
VITE_SUPABASE_PUBLISHABLE_KEY=your-actual-supabase-anon-publishable-key
```

> **Security Warning:**
> - **NEVER** put your Supabase `service_role` secret key in `.env.local` or any frontend file.
> - **NEVER** commit `.env.local` to Git (`.gitignore` already excludes `.env`, `.env.local`, and `.env.*.local`).
> - If `.env.local` is missing or contains placeholder text, `src/js/config/supabase.js` sets `isConfigured = false` and displays a yellow warning banner at the top of the page.

---

## 4. Database Setup (Supabase PostgreSQL)

### Option A: Brand-New Supabase Project
1. Log in to [Supabase Dashboard](https://supabase.com/dashboard) and open your project.
2. In the left sidebar, click **SQL Editor** (`>_`) → **+ New Query**.
3. Open `sql/database_schema.sql` *(recommended, as its primary keys `asset_id`, `expense_id`, `document_id`, `bill_id`, `reminder_id`, `maintenance_id` match the frontend JavaScript modules)*.
4. Copy the entire contents of `sql/database_schema.sql`, paste into the SQL Editor, and click **Run**.

### Option B: Updating an Existing Supabase Database
If your Supabase project already has the 7 tables:
1. Run `sql/database_migration_existing.sql` in the SQL Editor (uses `ADD COLUMN IF NOT EXISTS`, grants permissions to `authenticated`, enables RLS, creates policies, indexes, and the `handle_new_user` trigger).
2. Run `sql/database_verification.sql` to verify all columns, RLS policies, and role grants are active.

### Optional: Document Attachment Support (Storage + Columns)
`src/js/modules/documents.js` supports uploading document images/PDFs to a Supabase Storage bucket named `documents` and saving `file_path`, `file_name`, `file_type` on `public.documents`. To enable cloud file storage (instead of the Base64 fallback):
1. In Supabase Dashboard → **Storage**, create a bucket named `documents`.
2. Add the attachment columns to `public.documents` if not present:
   ```sql
   ALTER TABLE public.documents
     ADD COLUMN IF NOT EXISTS file_path TEXT,
     ADD COLUMN IF NOT EXISTS file_name TEXT,
     ADD COLUMN IF NOT EXISTS file_type TEXT;
   ```

---

## 5. Running the Web Application

### Development Server
```bash
npm run dev
```
- **What it does:** Starts Vite on `http://localhost:5173` (configured in `vite.config.js` with `open: true`).
- You can now **Sign Up** for an account, **Sign In**, or click **🌟 Explore Demo Mode** to test the app immediately.

### Production Build & Preview
```bash
npm run build
npm run preview
```
- `npm run build` bundles the application into the `dist/` directory.
- `npm run preview` serves the production `dist/` bundle locally for final verification.

---

## 6. EDA Environment Setup & Execution (Optional)

To run the Python anonymization script and Jupyter Notebook in `eda/`:

### Step 1: Install Python Packages
```bash
py -m pip install -r eda/requirements.txt
```
*(Installs `pandas>=2.0.0`, `numpy>=1.24.0`, `matplotlib>=3.7.0`, `seaborn>=0.12.0`, `jupyter>=1.0.0`, `python-dotenv>=1.0.0`.)*

### Step 2: Run the Data Anonymizer Script
```bash
py eda/export_data.py
```
- **What it does:** Reads `eda/sample_data/lifedesk_dataset.csv`, hashes `user_name` using SHA-256 (`USER_<6-HEX>`), and writes `eda/sample_data/anonymized_lifedesk_export.csv`.

### Step 3: Launch the Jupyter Notebook
```bash
jupyter notebook eda/lifedesk_eda.ipynb
```
- Ensure your Jupyter working directory is `eda/` so that `os.path.join('sample_data', 'anonymized_lifedesk_export.csv')` resolves correctly.

---

## 7. Troubleshooting

| Issue | Cause | Solution |
| :--- | :--- | :--- |
| **Yellow "Supabase Configuration Missing" banner** | `.env.local` is missing or still has placeholder values (`your-project-id`). | Create `.env.local` from `.env.example` with real `VITE_SUPABASE_URL` and `VITE_SUPABASE_PUBLISHABLE_KEY`, then restart `npm run dev`. |
| **PostgreSQL Error `42501: permission denied`** | `authenticated` role lacks table grants or RLS policies are missing. | Run `sql/database_migration_existing.sql` or `sql/database_rls_policies.sql` in Supabase SQL Editor. |
| **Column/PK mismatch errors on Update/Delete** | Database was initialized with `sql/schema.sql` (which uses `id`) instead of `sql/database_schema.sql` (which uses `expense_id`, `asset_id`, etc.). | Align the database primary key names with `sql/database_schema.sql`. |
| **EDA Lab fails to load CSV** | Missing `public/data/lifedesk_dataset.csv` or running HTML directly via `file://`. | Always serve the app via `npm run dev` or `npm run preview`, never by double-clicking `index.html`. |
| **Document file upload falls back to Base64** | Supabase Storage bucket `documents` does not exist or lacks storage policies. | Create the `documents` bucket in Supabase Storage and configure authenticated upload/read policies. |
