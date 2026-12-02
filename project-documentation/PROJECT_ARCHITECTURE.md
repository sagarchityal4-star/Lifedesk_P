# LifeDesk — System Architecture Documentation

## 1. High-Level System Architecture

LifeDesk is a **client-side Single-Page Application (SPA)** backed by **Supabase Cloud (BaaS)** for authentication, PostgreSQL persistence, and file storage, paired with an **in-browser Demo Mode** and a **dual Exploratory Data Analysis (EDA) layer** (live in-app EDA Lab + offline Python/Jupyter pipeline).

```mermaid
flowchart TD
    User["User (Web Browser)"] -->|"Interacts with SPA"| Frontend["Frontend SPA (Vite + Vanilla JS ES Modules + Chart.js)"]
    
    Frontend -->|"Demo Mode Active"| DemoStore["In-Memory Demo Store (demoData.js)"]
    Frontend -->|"Authenticated Mode"| SupabaseSDK["@supabase/supabase-js Client (supabase.js)"]
    Frontend -->|"EDA Lab View"| StaticCSV["Static Dataset (/public/data/lifedesk_dataset.csv)"]

    SupabaseSDK -->|"JWT Auth (GoTrue)"| SupaAuth["Supabase Auth (auth.users)"]
    SupabaseSDK -->|"PostgREST HTTPS + RLS"| SupaDB["PostgreSQL Database (7 3NF Tables)"]
    SupabaseSDK -->|"Storage API"| SupaStorage["Supabase Storage ('documents' bucket)"]

    SupaAuth -->|"Trigger: handle_new_user()"| SupaDB

    subgraph Offline["Offline Data Science Pipeline (eda/)"]
        RawCSV["eda/sample_data/lifedesk_dataset.csv"] -->|"export_data.py (SHA-256)"| AnonCSV["anonymized_lifedesk_export.csv"]
        AnonCSV -->|"Pandas / Matplotlib / Seaborn"| Notebook["eda/lifedesk_eda.ipynb"]
    end
```

---

## 2. Frontend Architecture

The frontend uses **no UI framework** (no React/Vue/Angular); instead, it uses modular ES6 JavaScript files orchestrated by `src/js/app.js` and `src/js/router.js` over a single HTML shell (`index.html`).

```mermaid
flowchart LR
    Index["index.html (App Shell + 10 Views + 7 Modals)"] --> App["src/js/app.js (Bootstrap & Orchestrator)"]
    App --> Router["router.js (View Switching & Mobile Drawer)"]
    App --> AuthUI["authUI.js"] --> AuthSvc["authService.js"]
    App --> Dash["dashboard.js"]
    App --> ModExp["expenses.js"]
    App --> ModAst["assets.js"]
    App --> ModDoc["documents.js"]
    App --> ModBil["bills.js"]
    App --> ModRem["reminders.js"]
    App --> ModMnt["maintenance.js"]
    App --> EdaLab["edaLab.js"]
    
    Dash --> Charts["charts/dashboardCharts.js (Chart.js)"]
    App --> Charts
    ModMnt -.->|"Reads Asset List"| ModAst
    
    subgraph Shared["Shared Utilities & State"]
        Supa["config/supabase.js"]
        Demo["modules/demoData.js"]
        Dom["utils/dom.js"]
        Fmt["utils/formatters.js"]
    end
```

---

## 3. Backend & Security Architecture (Supabase BaaS)

Because there is no custom Node.js/Express server, backend responsibilities are handled by Supabase:
- **Authentication:** `supabase.auth` issues JWT access/refresh tokens persisted in browser storage.
- **Authorization:** PostgreSQL **Row Level Security (RLS)** inspects `auth.uid()` inside the JWT on every PostgREST query (`USING (auth.uid() = user_id)`).
- **Business Rules & Integrity:** Enforced via PostgreSQL `CHECK` constraints (`amount > 0`, `purchase_price >= 0`, `cost >= 0`, enum checks) and `FOREIGN KEY` constraints (`ON DELETE CASCADE`, `ON DELETE SET NULL`).

```mermaid
sequenceDiagram
    participant U as User Browser
    participant JS as Module (e.g. expenses.js)
    participant SDK as @supabase/supabase-js
    participant Auth as Supabase Auth
    participant PG as PostgreSQL + RLS

    U->>JS: Submit "Add Expense" Form
    JS->>JS: Client-side validation (amount > 0, category, date)
    JS->>SDK: supabase.from('expenses').insert([payload])
    SDK->>PG: POST /rest/v1/expenses (Bearer JWT)
    PG->>Auth: Verify JWT -> auth.uid()
    PG->>PG: Check RLS WITH CHECK (auth.uid() = user_id)
    PG->>PG: Check Constraints (amount > 0, type in ('Expense','Income'))
    PG-->>SDK: 201 Created / Error
    SDK-->>JS: { error }
    JS->>JS: fetchExpenses() -> Re-render table & notify dashboard
```

---

## 4. Data Flow & User Interaction Flowchart

```mermaid
flowchart TD
    Start([Open LifeDesk]) --> CheckEnv{".env.local configured?"}
    CheckEnv -->|No| WarnBanner["Show Config Warning Banner"]
    CheckEnv -->|Yes| InitAuth["initAuth() checks Supabase session"]
    WarnBanner --> InitAuth

    InitAuth -->|Session Valid| LoadApp["Hide Auth, Show App Shell, loadAllUserData()"]
    InitAuth -->|No Session| AuthScreen["Show Login / Register / Demo Prompt"]

    AuthScreen -->|Click Explore Demo| DemoMode["enableDemoMode() -> Load in-memory data"]
    AuthScreen -->|Sign In / Sign Up| SupaAuth["Supabase Auth -> onAuthChange()"]
    SupaAuth --> LoadApp
    DemoMode --> Dashboard["Navigate to Dashboard View"]
    LoadApp --> Dashboard

    Dashboard --> UserAction{"User Action"}
    UserAction -->|Switch Sidebar View| Router["navigateTo(viewName)"]
    UserAction -->|Create/Edit/Delete Record| CRUD["Module saves to Supabase or Demo Store"]
    CRUD --> Refresh["Re-fetch module cache -> Update Dashboard & Reports"]
    UserAction -->|Open EDA Lab| EDA["Fetch /data/lifedesk_dataset.csv -> Parse -> Stats & Charts"]
```
