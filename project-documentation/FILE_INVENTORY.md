# LifeDesk — Complete File Inventory

This inventory documents every configuration, documentation, SQL, CSS, JavaScript, and EDA file present in `LifeDesk_P_Fresh`.

| File Path | File Type | Purpose | Main Functionality | Dependencies | Connected Modules |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `package.json` | JSON Config | Project manifest | Defines `dev`, `build`, `preview` scripts; lists `@supabase/supabase-js`, `chart.js`, `vite` | npm | All `src/` modules |
| `package-lock.json` | JSON Lockfile | Dependency lock | Locks exact versions of npm packages | npm | `package.json` |
| `vite.config.js` | JS Config | Vite bundler config | Configures dev server on port `5173` with `open: true` | `vite` | `index.html`, `src/` |
| `.env.example` | Env Template | Environment template | Documents `VITE_SUPABASE_URL` and `VITE_SUPABASE_PUBLISHABLE_KEY` | None | `src/js/config/supabase.js` |
| `.gitignore` | Git Config | Ignore rules | Excludes `.env*`, `node_modules/`, `dist/`, Python caches, IDE files | Git | Repository root |
| `README.md` | Markdown | Project README | High-level overview, setup instructions, and academic viva cheat sheet | None | Repository root |
| `index.html` | HTML5 | SPA shell | Contains Auth UI, Demo/Config banners, Sidebar, Topbar, 10 `.view-section` views, and 7 `.modal` dialogs | CSS files, `src/js/app.js` | All JS & CSS files |
| `public/data/lifedesk_dataset.csv` | CSV Dataset | Web EDA dataset | 1,100-row, 40-column synthetic dataset served statically at `/data/lifedesk_dataset.csv` | None | `src/js/modules/edaLab.js` |
| `src/css/main.css` | CSS3 | Base styles | CSS custom properties (colors, shadows, radii, layout dims), box-sizing reset, utility classes | Google Fonts (`Inter`) | `index.html` |
| `src/css/layout.css` | CSS3 | Layout styles | Fixed sidebar, sticky topbar, `.content-area`, `.view-section` transitions, Demo banner, `@media (max-width: 900px)` | `main.css` | `index.html`, `router.js` |
| `src/css/components.css` | CSS3 | UI components | Buttons, stat cards, forms, data tables, badges, modals, toast notifications, spinners, file preview/lightbox | `main.css` | `index.html`, `dom.js` |
| `src/css/modules.css` | CSS3 | Module styles | Search/filter bars, `.charts-grid`, Auth hero card, `.due-item` lists, document thumbnails, EDA Lab grids | `main.css` | `index.html`, `edaLab.js` |
| `src/js/app.js` | ES Module | App entry & orchestrator | `bootstrap()`, binds modules, connects `onViewChange` & `onAuthChange`, manages Demo Mode & Reports/Profile views | All auth, router, module, chart, util files | `index.html` |
| `src/js/router.js` | ES Module | Client-side router | `navigateTo()`, `onViewChange()`, `setupRouter()`, updates page titles and mobile sidebar drawer | DOM | `app.js`, `dashboard.js` |
| `src/js/config/supabase.js` | ES Module | Supabase client | Reads `VITE_SUPABASE_*` env vars, sets `isConfigured`, exports `supabase` client | `@supabase/supabase-js` | `authService.js`, CRUD modules |
| `src/js/auth/authService.js` | ES Module | Auth service | `initAuth()`, `signUp()`, `signIn()`, `signOut()`, `fetchProfile()`, `onAuthChange()` | `supabase.js` | `authUI.js`, `app.js`, CRUD modules |
| `src/js/auth/authUI.js` | ES Module | Auth UI controller | Tab switching (`Sign In` / `Create Account`), login/register validation & submit handlers, `.btn-logout` | `authService.js`, `dom.js` | `app.js`, `index.html` |
| `src/js/utils/dom.js` | ES Module | DOM & UI helpers | `showToast()`, `openModal()`, `closeModal()`, `setButtonLoading()`, `showFormError()`, `clearFormError()` | DOM | `authUI.js`, all CRUD modules |
| `src/js/utils/formatters.js` | ES Module | Data formatters | `formatCurrency()` (INR), `formatDate()`, `daysFromToday()`, `getExpiryBadge()`, `getStatusBadge()`, `getPriorityBadge()`, `escapeHtml()` | `Intl.NumberFormat` | `dashboard.js`, `dashboardCharts.js`, all CRUD modules |
| `src/js/charts/dashboardCharts.js` | ES Module | Chart.js wrappers | `renderExpenseCategoryChart()` (doughnut), `renderMonthlyTrendChart()` (bar), `renderAssetCategoryChart()` (pie) | `chart.js`, `formatters.js` | `dashboard.js`, `app.js` |
| `src/js/modules/dashboard.js` | ES Module | Dashboard module | Computes 5 KPIs, renders urgent alert lists (bills, docs, reminders), wires quick-action buttons | `expenses`, `assets`, `documents`, `bills`, `reminders`, `dashboardCharts`, `router` | `app.js` |
| `src/js/modules/expenses.js` | ES Module | Expenses & Income CRUD | `fetchExpenses()`, `saveExpense()`, `deleteExpense()`, table rendering, search & category filter | `supabase.js`, `authService.js`, `demoData.js`, `dom.js`, `formatters.js` | `app.js`, `dashboard.js` |
| `src/js/modules/assets.js` | ES Module | Assets CRUD | `fetchAssets()`, `saveAsset()`, `deleteAsset()`, warranty badges, search & category filter | `supabase.js`, `authService.js`, `demoData.js`, `dom.js`, `formatters.js` | `app.js`, `dashboard.js`, `maintenance.js` |
| `src/js/modules/documents.js` | ES Module | Documents CRUD & files | `fetchDocuments()`, `saveDocument()`, `deleteDocument()`, Supabase Storage upload + Base64 fallback, lightbox preview | `supabase.js`, `authService.js`, `demoData.js`, `dom.js`, `formatters.js` | `app.js`, `dashboard.js` |
| `src/js/modules/bills.js` | ES Module | Bills CRUD | `fetchBills()`, `saveBill()`, `updateBillStatus()`, `deleteBill()`, overdue highlights, search & status filter | `supabase.js`, `authService.js`, `demoData.js`, `dom.js`, `formatters.js` | `app.js`, `dashboard.js` |
| `src/js/modules/reminders.js` | ES Module | Reminders CRUD | `fetchReminders()`, `saveReminder()`, `updateReminderStatus()`, `deleteReminder()`, checkbox toggle, filter | `supabase.js`, `authService.js`, `demoData.js`, `dom.js`, `formatters.js` | `app.js`, `dashboard.js` |
| `src/js/modules/maintenance.js` | ES Module | Maintenance CRUD | `fetchMaintenance()`, `saveMaintenance()`, `deleteMaintenance()`, joins `assets`, asset dropdown selector | `supabase.js`, `authService.js`, `assets.js`, `demoData.js`, `dom.js`, `formatters.js` | `app.js` |
| `src/js/modules/demoData.js` | ES Module | In-memory demo store | Holds initial realistic datasets & in-memory add/update/delete functions for Demo Mode | None | `app.js`, all 6 CRUD modules |
| `src/js/modules/edaLab.js` | ES Module | In-app EDA Lab | Fetches CSV, parses rows, runs cleaning audit, descriptive stats, 4 Chart.js charts, pagination, custom CSV upload/export | `chart.js`, `formatters.js`, `dom.js` | `app.js`, `public/data/lifedesk_dataset.csv` |
| `sql/database_schema.sql` | SQL DDL | Fresh DB schema | Creates 7 3NF tables (`*_id` PKs), 11 indexes, grants, RLS policies, `handle_new_user()` trigger | PostgreSQL / Supabase | Supabase DB, frontend modules |
| `sql/schema.sql` | SQL DDL | Alternate DB schema | Creates 7 3NF tables (`id` PKs, `profiles.email`, `expenses.is_recurring`), RLS policies, `handle_new_user()` trigger | PostgreSQL / Supabase | Alternative schema reference |
| `sql/database_migration_existing.sql` | SQL Migration | Non-destructive migration | Adds missing columns (`IF NOT EXISTS`), grants permissions, enables RLS, creates policies, indexes, trigger | PostgreSQL / Supabase | `sql/DATABASE_SETUP_GUIDE.md` |
| `sql/database_rls_policies.sql` | SQL Security | Standalone RLS script | Grants `authenticated` table privileges and creates all 7 RLS policies | PostgreSQL / Supabase | `sql/DATABASE_SETUP_GUIDE.md` |
| `sql/database_audit.sql` | SQL Query | Read-only DB audit | Inspects tables, columns, PKs, FKs, check constraints, indexes, RLS status/policies, grants, triggers, row counts | PostgreSQL / Supabase | `sql/DATABASE_SETUP_GUIDE.md` |
| `sql/database_verification.sql` | SQL Query | Post-migration check | Verifies expected columns, RLS enabled, 7 policies, and `authenticated` grants | PostgreSQL / Supabase | `sql/DATABASE_SETUP_GUIDE.md` |
| `sql/DATABASE_SETUP_GUIDE.md` | Markdown | DB setup guide | Step-by-step instructions for running SQL migration & verification scripts in Supabase | None | `sql/*.sql` |
| `eda/requirements.txt` | Pip Config | Python dependencies | Lists `pandas`, `numpy`, `matplotlib`, `seaborn`, `jupyter`, `python-dotenv` | pip | `eda/export_data.py`, `eda/lifedesk_eda.ipynb` |
| `eda/export_data.py` | Python Script | PII anonymizer | Hashes `user_name` with SHA-256 (`USER_<6HEX>`) from `lifedesk_dataset.csv` to `anonymized_lifedesk_export.csv` | `os`, `csv`, `hashlib` | `eda/sample_data/*.csv` |
| `eda/lifedesk_eda.ipynb` | Jupyter Notebook | Offline EDA & DV | 8-section notebook: ingestion, cleaning audit, univariate histplot, category barplot, payment pie, asset/warranty & doc plots | `pandas`, `numpy`, `matplotlib`, `seaborn` | `eda/sample_data/anonymized_lifedesk_export.csv` |
| `eda/sample_data/lifedesk_dataset.csv` | CSV Dataset | Raw synthetic dataset | 1,100 rows × 40 columns of synthetic personal finance, asset, warranty, and document records | None | `eda/export_data.py` |
| `eda/sample_data/anonymized_lifedesk_export.csv` | CSV Dataset | Anonymized dataset | 1,100 rows × 40 columns with `user_name` hashed by `export_data.py` | `export_data.py` | `eda/lifedesk_eda.ipynb` |
