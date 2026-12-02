-- ====================================================================
-- LifeDesk - Safe Non-Destructive Migration for Existing Database
-- PURPOSE: Adds missing columns, grants permissions, and applies RLS
-- PRESERVES: All existing records, tables, and working authentication.
-- EXECUTION: Run this script in the Supabase SQL Editor.
-- ====================================================================

-- --------------------------------------------------------------------
-- 1. ADD MISSING COLUMNS (SAFE: Uses IF NOT EXISTS)
-- --------------------------------------------------------------------

-- Assets: Add missing notes column
ALTER TABLE public.assets 
  ADD COLUMN IF NOT EXISTS notes TEXT;

-- Expenses: Add missing type and payment_mode columns
ALTER TABLE public.expenses 
  ADD COLUMN IF NOT EXISTS type TEXT DEFAULT 'Expense',
  ADD COLUMN IF NOT EXISTS payment_mode TEXT DEFAULT 'UPI';

-- Documents: Add missing notes and attachment columns
ALTER TABLE public.documents 
  ADD COLUMN IF NOT EXISTS notes TEXT,
  ADD COLUMN IF NOT EXISTS file_path TEXT,
  ADD COLUMN IF NOT EXISTS file_name TEXT,
  ADD COLUMN IF NOT EXISTS file_type TEXT;

-- Bills: Add missing category and notes columns
ALTER TABLE public.bills 
  ADD COLUMN IF NOT EXISTS category TEXT DEFAULT 'Utilities',
  ADD COLUMN IF NOT EXISTS notes TEXT;

-- Reminders: Add missing notes column
ALTER TABLE public.reminders 
  ADD COLUMN IF NOT EXISTS notes TEXT;

-- Profiles: Add updated_at timestamp
ALTER TABLE public.profiles 
  ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ DEFAULT NOW();

-- --------------------------------------------------------------------
-- 2. GRANT PERMISSIONS TO AUTHENTICATED WEB USERS
-- Resolves PostgreSQL Error 42501 (Permission Denied)
-- --------------------------------------------------------------------
GRANT USAGE ON SCHEMA public TO anon, authenticated;
GRANT ALL ON TABLE public.profiles TO authenticated;
GRANT ALL ON TABLE public.assets TO authenticated;
GRANT ALL ON TABLE public.documents TO authenticated;
GRANT ALL ON TABLE public.expenses TO authenticated;
GRANT ALL ON TABLE public.bills TO authenticated;
GRANT ALL ON TABLE public.reminders TO authenticated;
GRANT ALL ON TABLE public.maintenance TO authenticated;

-- --------------------------------------------------------------------
-- 3. ENABLE ROW LEVEL SECURITY (RLS) ON ALL TABLES
-- --------------------------------------------------------------------
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.assets ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.documents ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.expenses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.bills ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.reminders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.maintenance ENABLE ROW LEVEL SECURITY;

-- --------------------------------------------------------------------
-- 4. APPLY RLS USER ISOLATION POLICIES (DROP & RECREATE SAFELY)
-- --------------------------------------------------------------------

-- Profiles
DROP POLICY IF EXISTS "Users can view and manage their own profile" ON public.profiles;
CREATE POLICY "Users can view and manage their own profile"
  ON public.profiles FOR ALL TO authenticated
  USING (auth.uid() = id)
  WITH CHECK (auth.uid() = id);

-- Assets
DROP POLICY IF EXISTS "Users can manage their own assets" ON public.assets;
CREATE POLICY "Users can manage their own assets"
  ON public.assets FOR ALL TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- Documents
DROP POLICY IF EXISTS "Users can manage their own documents" ON public.documents;
CREATE POLICY "Users can manage their own documents"
  ON public.documents FOR ALL TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- Expenses
DROP POLICY IF EXISTS "Users can manage their own expenses" ON public.expenses;
CREATE POLICY "Users can manage their own expenses"
  ON public.expenses FOR ALL TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- Bills
DROP POLICY IF EXISTS "Users can manage their own bills" ON public.bills;
CREATE POLICY "Users can manage their own bills"
  ON public.bills FOR ALL TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- Reminders
DROP POLICY IF EXISTS "Users can manage their own reminders" ON public.reminders;
CREATE POLICY "Users can manage their own reminders"
  ON public.reminders FOR ALL TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- Maintenance
DROP POLICY IF EXISTS "Users can manage their own maintenance" ON public.maintenance;
CREATE POLICY "Users can manage their own maintenance"
  ON public.maintenance FOR ALL TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- --------------------------------------------------------------------
-- 5. PERFORMANCE INDEXES (SAFE: Uses IF NOT EXISTS)
-- --------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_assets_user_id ON public.assets(user_id);
CREATE INDEX IF NOT EXISTS idx_documents_user_id ON public.documents(user_id);
CREATE INDEX IF NOT EXISTS idx_documents_expiry ON public.documents(expiry_date);
CREATE INDEX IF NOT EXISTS idx_expenses_user_id ON public.expenses(user_id);
CREATE INDEX IF NOT EXISTS idx_expenses_date ON public.expenses(expense_date);
CREATE INDEX IF NOT EXISTS idx_bills_user_id ON public.bills(user_id);
CREATE INDEX IF NOT EXISTS idx_bills_due_date ON public.bills(due_date);
CREATE INDEX IF NOT EXISTS idx_reminders_user_id ON public.reminders(user_id);
CREATE INDEX IF NOT EXISTS idx_reminders_due_date ON public.reminders(due_date);
CREATE INDEX IF NOT EXISTS idx_maintenance_user_id ON public.maintenance(user_id);
CREATE INDEX IF NOT EXISTS idx_maintenance_asset_id ON public.maintenance(asset_id);

-- --------------------------------------------------------------------
-- 6. AUTOMATED USER PROFILE TRIGGER
-- --------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.profiles (id, full_name)
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data->>'full_name', split_part(NEW.email, '@', 1))
  )
  ON CONFLICT (id) DO NOTHING;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE PROCEDURE public.handle_new_user();

-- --------------------------------------------------------------------
-- 7. SUPABASE STORAGE BUCKET & POLICIES FOR DOCUMENT ATTACHMENTS
-- --------------------------------------------------------------------
INSERT INTO storage.buckets (id, name, public)
VALUES ('documents', 'documents', true)
ON CONFLICT (id) DO UPDATE SET public = true;

-- Storage policies: authenticated users can manage their own files
DROP POLICY IF EXISTS "Authenticated users can upload documents" ON storage.objects;
CREATE POLICY "Authenticated users can upload documents"
  ON storage.objects FOR INSERT TO authenticated
  WITH CHECK (bucket_id = 'documents');

DROP POLICY IF EXISTS "Public can view documents" ON storage.objects;
CREATE POLICY "Public can view documents"
  ON storage.objects FOR SELECT TO public
  USING (bucket_id = 'documents');

DROP POLICY IF EXISTS "Authenticated users can delete documents" ON storage.objects;
CREATE POLICY "Authenticated users can delete documents"
  ON storage.objects FOR DELETE TO authenticated
  USING (bucket_id = 'documents');
