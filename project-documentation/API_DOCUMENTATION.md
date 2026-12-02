# LifeDesk — API & Backend Communication Documentation

## 1. Backend Architecture Overview

LifeDesk does **not** use a custom Node.js, Express.js, Python Flask/Django, or bespoke REST server. Instead, it uses a **Backend-as-a-Service (BaaS)** architecture powered by **Supabase**:

1. **Client SDK:** `@supabase/supabase-js` (`^2.49.1`), initialized in `src/js/config/supabase.js` using `VITE_SUPABASE_URL` and `VITE_SUPABASE_PUBLISHABLE_KEY`.
2. **Authentication API (GoTrue / Supabase Auth):** Handles user registration, password login, logout, and JWT session persistence (`localStorage` + auto-refresh).
3. **Database REST API (PostgREST):** Automatically exposes RESTful endpoints (`/rest/v1/<table>`) over the PostgreSQL `public` schema. Every query from `@supabase/supabase-js` sends the user's JWT `Authorization: Bearer <token>` header, which PostgreSQL evaluates against **Row Level Security (RLS)** policies (`auth.uid() = user_id`).
4. **Object Storage API (Supabase Storage):** Exposes `/storage/v1/object/documents/...` for uploading and retrieving document attachments.
5. **Demo Mode Bypass:** When Demo Mode is active (`isDemoMode() === true`), all CRUD functions short-circuit to in-memory arrays in `src/js/modules/demoData.js` and make **zero** network requests.

---

## 2. Discovered Supabase API Operations

Every endpoint below was verified directly from the `@supabase/supabase-js` calls in `src/js/auth/` and `src/js/modules/`.

### 2.1 Authentication Endpoints (`authService.js`)

| SDK Call / Logical Endpoint | Underlying HTTP Method & Path | Purpose | Request Payload / Params | Response | Implementation File |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `supabase.auth.getSession()` | `GET` / Local storage + token refresh (`POST /auth/v1/token?grant_type=refresh_token`) | Restore active user session on page load | Stored refresh token | `{ data: { session }, error }` | `src/js/auth/authService.js` |
| `supabase.auth.onAuthStateChange()` | Client listener (triggered on auth events) | Subscribe to sign-in / sign-out state changes | Callback `(event, session)` | Subscription object | `src/js/auth/authService.js` |
| `supabase.auth.signUp()` | `POST /auth/v1/signup` | Register a new user and pass `full_name` metadata | `{ email, password, options: { data: { full_name } } }` | `{ data: { user, session }, error }` | `src/js/auth/authService.js` |
| `supabase.auth.signInWithPassword()` | `POST /auth/v1/token?grant_type=password` | Authenticate existing user | `{ email, password }` | `{ data: { user, session }, error }` | `src/js/auth/authService.js` |
| `supabase.auth.signOut()` | `POST /auth/v1/logout` | Invalidate current session and clear local JWT | Bearer JWT | `{ error }` | `src/js/auth/authService.js` |

---

### 2.2 Database REST (PostgREST) Endpoints

| Table / Resource | HTTP Method (PostgREST) | SDK Call | Purpose | Request Payload / Filters | Response | Implementation File |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `profiles` | `GET /rest/v1/profiles` | `.from('profiles').select('id, full_name, created_at').eq('id', user.id).maybeSingle()` | Fetch logged-in user's profile | Filter: `id = user.id` | `{ data: Profile \| null, error }` | `src/js/auth/authService.js` |
| `expenses` | `GET /rest/v1/expenses` | `.from('expenses').select('*').eq('user_id', user.id).order('expense_date', { ascending: false })` | Fetch all income/expense records for user | Filter: `user_id = user.id`, sorted newest first | `{ data: Expense[], error }` | `src/js/modules/expenses.js` |
| `expenses` | `POST /rest/v1/expenses` | `.from('expenses').insert([payload])` | Create a new expense or income record | `{ user_id, amount, type, category, expense_date, payment_mode, note }` | `{ error }` | `src/js/modules/expenses.js` |
| `expenses` | `PATCH /rest/v1/expenses` | `.from('expenses').update(payload).eq('expense_id', id).eq('user_id', user.id)` | Update an existing expense/income record | Payload + filters `expense_id`, `user_id` | `{ error }` | `src/js/modules/expenses.js` |
| `expenses` | `DELETE /rest/v1/expenses` | `.from('expenses').delete().eq('expense_id', id).eq('user_id', user.id)` | Delete an expense/income record | Filters: `expense_id`, `user_id` | `{ error }` | `src/js/modules/expenses.js` |
| `assets` | `GET /rest/v1/assets` | `.from('assets').select('*').eq('user_id', user.id).order('created_at', { ascending: false })` | Fetch all user assets | Filter: `user_id = user.id` | `{ data: Asset[], error }` | `src/js/modules/assets.js` |
| `assets` | `POST /rest/v1/assets` | `.from('assets').insert([payload])` | Add a new asset | `{ user_id, asset_name, category, purchase_date, purchase_price, warranty_end_date, notes }` | `{ error }` | `src/js/modules/assets.js` |
| `assets` | `PATCH /rest/v1/assets` | `.from('assets').update(payload).eq('asset_id', id).eq('user_id', user.id)` | Update an existing asset | Payload + filters `asset_id`, `user_id` | `{ error }` | `src/js/modules/assets.js` |
| `assets` | `DELETE /rest/v1/assets` | `.from('assets').delete().eq('asset_id', id).eq('user_id', user.id)` | Delete an asset | Filters: `asset_id`, `user_id` | `{ error }` | `src/js/modules/assets.js` |
| `documents` | `GET /rest/v1/documents` | `.from('documents').select('*').eq('user_id', user.id).order('expiry_date', { ascending: true, nullsFirst: false })` | Fetch all user documents ordered by expiry | Filter: `user_id = user.id` | `{ data: Document[], error }` | `src/js/modules/documents.js` |
| `documents` | `POST /rest/v1/documents` | `.from('documents').insert([payload])` | Create a new document record (with optional file metadata) | `{ user_id, document_name, category, issue_date, expiry_date, notes, file_path?, file_name?, file_type? }` | `{ error }` | `src/js/modules/documents.js` |
| `documents` | `PATCH /rest/v1/documents` | `.from('documents').update(payload).eq('document_id', id).eq('user_id', user.id)` | Update document record | Payload + filters `document_id`, `user_id` | `{ error }` | `src/js/modules/documents.js` |
| `documents` | `DELETE /rest/v1/documents` | `.from('documents').delete().eq('document_id', id).eq('user_id', user.id)` | Delete document record | Filters: `document_id`, `user_id` | `{ error }` | `src/js/modules/documents.js` |
| `bills` | `GET /rest/v1/bills` | `.from('bills').select('*').eq('user_id', user.id).order('due_date', { ascending: true })` | Fetch all user bills ordered by due date | Filter: `user_id = user.id` | `{ data: Bill[], error }` | `src/js/modules/bills.js` |
| `bills` | `POST /rest/v1/bills` | `.from('bills').insert([payload])` | Create a new bill | `{ user_id, bill_name, amount, due_date, status, category, notes }` | `{ error }` | `src/js/modules/bills.js` |
| `bills` | `PATCH /rest/v1/bills` | `.from('bills').update(payload).eq('bill_id', id).eq('user_id', user.id)` | Update bill details or toggle status (`Pending`/`Paid`) | Full payload or `{ status }` + filters | `{ error }` | `src/js/modules/bills.js` |
| `bills` | `DELETE /rest/v1/bills` | `.from('bills').delete().eq('bill_id', id).eq('user_id', user.id)` | Delete a bill | Filters: `bill_id`, `user_id` | `{ error }` | `src/js/modules/bills.js` |
| `reminders` | `GET /rest/v1/reminders` | `.from('reminders').select('*').eq('user_id', user.id).order('due_date', { ascending: true })` | Fetch all user reminders | Filter: `user_id = user.id` | `{ data: Reminder[], error }` | `src/js/modules/reminders.js` |
| `reminders` | `POST /rest/v1/reminders` | `.from('reminders').insert([payload])` | Create a new reminder | `{ user_id, title, due_date, priority, status, notes }` | `{ error }` | `src/js/modules/reminders.js` |
| `reminders` | `PATCH /rest/v1/reminders` | `.from('reminders').update(payload).eq('reminder_id', id).eq('user_id', user.id)` | Update reminder or toggle `Pending`/`Completed` | Full payload or `{ status }` + filters | `{ error }` | `src/js/modules/reminders.js` |
| `reminders` | `DELETE /rest/v1/reminders` | `.from('reminders').delete().eq('reminder_id', id).eq('user_id', user.id)` | Delete a reminder | Filters: `reminder_id`, `user_id` | `{ error }` | `src/js/modules/reminders.js` |
| `maintenance` | `GET /rest/v1/maintenance` | `.from('maintenance').select('*, assets (asset_id, asset_name)').eq('user_id', user.id).order('service_date', { ascending: false })` | Fetch maintenance logs joined with asset names | Filter: `user_id = user.id`, relational embed `assets` | `{ data: Maintenance[], error }` | `src/js/modules/maintenance.js` |
| `maintenance` | `POST /rest/v1/maintenance` | `.from('maintenance').insert([payload])` | Create a maintenance log | `{ user_id, asset_id, service_date, description, cost }` | `{ error }` | `src/js/modules/maintenance.js` |
| `maintenance` | `PATCH /rest/v1/maintenance` | `.from('maintenance').update(payload).eq('maintenance_id', id).eq('user_id', user.id)` | Update a maintenance log | Payload + filters `maintenance_id`, `user_id` | `{ error }` | `src/js/modules/maintenance.js` |
| `maintenance` | `DELETE /rest/v1/maintenance` | `.from('maintenance').delete().eq('maintenance_id', id).eq('user_id', user.id)` | Delete a maintenance log | Filters: `maintenance_id`, `user_id` | `{ error }` | `src/js/modules/maintenance.js` |

---

### 2.3 Storage & Static Asset Endpoints

| Endpoint / SDK Call | HTTP Method | Purpose | Request | Response | Implementation File |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `supabase.storage.from('documents').upload(filePath, file, opts)` | `POST /storage/v1/object/documents/{user_id}/{ts}_{name}` | Upload JPG, PNG, WebP, or PDF attachment (max 5 MB) | `FormData` / binary file + `cacheControl: '3600'`, `upsert: true` | `{ data, error }` (falls back to `FileReader` Base64 Data URL on error) | `src/js/modules/documents.js` |
| `supabase.storage.from('documents').getPublicUrl(filePath)` | Local URL builder | Construct public URL for uploaded attachment | `filePath` string | `{ data: { publicUrl } }` | `src/js/modules/documents.js` |
| `fetch('/data/lifedesk_dataset.csv')` | `GET /data/lifedesk_dataset.csv` | Load 1,100-row synthetic CSV for EDA Lab | None | Raw CSV text (`text/csv`) | `src/js/modules/edaLab.js` |
