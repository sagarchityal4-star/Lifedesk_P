-- ============================================================================
-- LifeDesk – Your Personal Management System
-- File: 02_create_tables.sql
-- Purpose: Implements the finalized Phase 3 BCNF Normalized Relational Schema
--          inside `lifedesk_presentation_db` using MySQL 8.0+ (InnoDB).
-- Design Notes:
--   1. Implements all 7 finalized BCNF entities:
--      USER -> users, EXPENSE_CATEGORY -> expense_categories,
--      ASSET_TYPE -> asset_types, ASSET -> assets, DOCUMENT -> documents,
--      EXPENSE -> expenses, REMINDER -> reminders.
--   2. Reserved SQL keyword `USER` mapped cleanly to table `users`.
--   3. Optional future modules (`BILL`, `MAINTENANCE`) remain excluded as
--      finalized in Phase 2 and Phase 3.
--   4. Excludes the 9 derived CSV snapshot columns (`month`, `weekday`,
--      `fiscal_quarter`, `income_spent_pct`, `days_to_due`, etc.); computed
--      dynamically later via views in `12_views.sql`.
--   5. Two additional performance indexes are left to `15_indexes_and_performance.sql`
--      so live `CREATE INDEX` + `EXPLAIN` improvement can be demonstrated.
-- ============================================================================

USE lifedesk_presentation_db;

-- Drop in reverse child-to-parent FK order for safe re-execution
DROP TABLE IF EXISTS reminders;
DROP TABLE IF EXISTS expenses;
DROP TABLE IF EXISTS documents;
DROP TABLE IF EXISTS assets;
DROP TABLE IF EXISTS asset_types;
DROP TABLE IF EXISTS expense_categories;
DROP TABLE IF EXISTS users;

-- ============================================================================
-- TABLE 1: users (Phase 3 Entity: USER)
-- ============================================================================
CREATE TABLE users (
  user_id            VARCHAR(20)   NOT NULL,
  user_name          VARCHAR(100)  NOT NULL,
  age_group          VARCHAR(20)   NOT NULL,
  city               VARCHAR(50)   NOT NULL,
  occupation         VARCHAR(30)   NOT NULL,
  monthly_income_inr DECIMAL(12,2) NOT NULL,
  CONSTRAINT pk_users PRIMARY KEY (user_id),
  CONSTRAINT chk_users_age_group
    CHECK (age_group IN ('18-24', '25-34', '35-44', '45-54', '55+')),
  CONSTRAINT chk_users_income_pos
    CHECK (monthly_income_inr > 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE INDEX idx_users_city ON users (city);
CREATE INDEX idx_users_occupation ON users (occupation);

-- ============================================================================
-- TABLE 2: expense_categories (Phase 3 Entity: EXPENSE_CATEGORY)
-- Eliminates transitive FD: category_name -> {need_type, is_recurring}
-- ============================================================================
CREATE TABLE expense_categories (
  category_id   INT         NOT NULL AUTO_INCREMENT,
  category_name VARCHAR(50) NOT NULL,
  need_type     VARCHAR(20) NOT NULL,
  is_recurring  BOOLEAN     NOT NULL DEFAULT FALSE,
  CONSTRAINT pk_expense_categories PRIMARY KEY (category_id),
  CONSTRAINT uq_expense_categories_name UNIQUE (category_name),
  CONSTRAINT chk_expense_categories_need
    CHECK (need_type IN ('Essential', 'Non-Essential'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- TABLE 3: asset_types (Phase 3 Entity: ASSET_TYPE)
-- Eliminates transitive FD: reference_asset -> asset_category
-- ============================================================================
CREATE TABLE asset_types (
  asset_type_id   INT         NOT NULL AUTO_INCREMENT,
  reference_asset VARCHAR(50) NOT NULL,
  asset_category  VARCHAR(30) NOT NULL,
  CONSTRAINT pk_asset_types PRIMARY KEY (asset_type_id),
  CONSTRAINT uq_asset_types_ref UNIQUE (reference_asset)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- TABLE 4: assets (Phase 3 Entity: ASSET)
-- FK Actions: ON DELETE RESTRICT protects user & asset_type referential integrity.
-- ============================================================================
CREATE TABLE assets (
  asset_id                 INT           NOT NULL AUTO_INCREMENT,
  user_id                  VARCHAR(20)   NOT NULL,
  asset_type_id            INT           NOT NULL,
  asset_purchase_date      DATE          NOT NULL,
  asset_purchase_price_inr DECIMAL(12,2) NOT NULL DEFAULT 0.00,
  asset_condition          VARCHAR(20)   NOT NULL,
  last_service_date        DATE          NULL,
  warranty_period_months   SMALLINT      NOT NULL,
  warranty_end_date        DATE          NOT NULL,
  CONSTRAINT pk_assets PRIMARY KEY (asset_id),
  CONSTRAINT fk_assets_user
    FOREIGN KEY (user_id) REFERENCES users (user_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_assets_type
    FOREIGN KEY (asset_type_id) REFERENCES asset_types (asset_type_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT chk_assets_price_nonneg
    CHECK (asset_purchase_price_inr >= 0),
  CONSTRAINT chk_assets_condition
    CHECK (asset_condition IN ('Excellent', 'Good', 'Fair', 'Needs Repair')),
  CONSTRAINT chk_assets_warranty_months
    CHECK (warranty_period_months > 0),
  CONSTRAINT chk_assets_warranty_dates
    CHECK (warranty_end_date >= asset_purchase_date),
  CONSTRAINT chk_assets_service_date
    CHECK (last_service_date IS NULL OR last_service_date >= asset_purchase_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE INDEX idx_assets_user_id ON assets (user_id);
CREATE INDEX idx_assets_type_id ON assets (asset_type_id);
CREATE INDEX idx_assets_warranty_end ON assets (warranty_end_date);

-- ============================================================================
-- TABLE 5: documents (Phase 3 Entity: DOCUMENT)
-- FK Action: ON DELETE CASCADE (documents are strictly user-dependent).
-- ============================================================================
CREATE TABLE documents (
  document_id          INT         NOT NULL AUTO_INCREMENT,
  user_id              VARCHAR(20) NOT NULL,
  document_type        VARCHAR(50) NOT NULL,
  document_issue_date  DATE        NOT NULL,
  document_expiry_date DATE        NOT NULL,
  CONSTRAINT pk_documents PRIMARY KEY (document_id),
  CONSTRAINT fk_documents_user
    FOREIGN KEY (user_id) REFERENCES users (user_id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT chk_documents_dates
    CHECK (document_expiry_date > document_issue_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE INDEX idx_documents_user_id ON documents (user_id);
CREATE INDEX idx_documents_expiry ON documents (document_expiry_date);
CREATE INDEX idx_documents_type ON documents (document_type);

-- ============================================================================
-- TABLE 6: expenses (Phase 3 Entity: EXPENSE)
-- Nullable asset_id represents unlinked general expenses (CSV 'General' -> NULL).
-- FK Action on asset_id: ON DELETE SET NULL (retains spend history if asset removed).
-- ============================================================================
CREATE TABLE expenses (
  record_id      VARCHAR(20)   NOT NULL,
  user_id        VARCHAR(20)   NOT NULL,
  category_id    INT           NOT NULL,
  asset_id       INT           NULL,
  expense_date   DATE          NOT NULL,
  description    VARCHAR(255)  NULL,
  merchant       VARCHAR(150)  NULL,
  amount_inr     DECIMAL(12,2) NOT NULL,
  payment_mode   VARCHAR(30)   NULL,
  due_date       DATE          NOT NULL,
  payment_status VARCHAR(20)   NOT NULL DEFAULT 'Paid',
  CONSTRAINT pk_expenses PRIMARY KEY (record_id),
  CONSTRAINT fk_expenses_user
    FOREIGN KEY (user_id) REFERENCES users (user_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_expenses_category
    FOREIGN KEY (category_id) REFERENCES expense_categories (category_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_expenses_asset
    FOREIGN KEY (asset_id) REFERENCES assets (asset_id)
    ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT chk_expenses_amount_pos
    CHECK (amount_inr > 0),
  CONSTRAINT chk_expenses_payment_mode
    CHECK (payment_mode IS NULL OR payment_mode IN ('UPI', 'Credit Card', 'Debit Card', 'Net Banking', 'Cash')),
  CONSTRAINT chk_expenses_payment_status
    CHECK (payment_status IN ('Paid', 'Pending', 'Overdue')),
  CONSTRAINT chk_expenses_due_date
    CHECK (due_date >= expense_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE INDEX idx_expenses_user_id ON expenses (user_id);
CREATE INDEX idx_expenses_category_id ON expenses (category_id);
CREATE INDEX idx_expenses_asset_id ON expenses (asset_id);
CREATE INDEX idx_expenses_date ON expenses (expense_date);
CREATE INDEX idx_expenses_status ON expenses (payment_status);
CREATE INDEX idx_expenses_user_date ON expenses (user_id, expense_date);

-- ============================================================================
-- TABLE 7: reminders (Phase 3 Entity: REMINDER)
-- FK Action: ON DELETE CASCADE (alerts are existence-dependent on parent expense).
-- ============================================================================
CREATE TABLE reminders (
  reminder_id       INT         NOT NULL AUTO_INCREMENT,
  record_id         VARCHAR(20) NOT NULL,
  reminder_priority VARCHAR(20) NOT NULL DEFAULT 'Medium',
  reminder_status   VARCHAR(20) NOT NULL DEFAULT 'Open',
  CONSTRAINT pk_reminders PRIMARY KEY (reminder_id),
  CONSTRAINT fk_reminders_expense
    FOREIGN KEY (record_id) REFERENCES expenses (record_id)
    ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT chk_reminders_priority
    CHECK (reminder_priority IN ('Low', 'Medium', 'High')),
  CONSTRAINT chk_reminders_status
    CHECK (reminder_status IN ('Completed', 'Open', 'Overdue'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE INDEX idx_reminders_record_id ON reminders (record_id);
CREATE INDEX idx_reminders_status_priority ON reminders (reminder_status, reminder_priority);

-- Confirm all 7 tables were created in InnoDB
SHOW TABLES;
