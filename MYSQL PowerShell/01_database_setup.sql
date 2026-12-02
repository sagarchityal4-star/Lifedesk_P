-- ============================================================================
-- LifeDesk – Your Personal Management System
-- File: 01_database_setup.sql
-- Purpose: Creates the dedicated presentation database `lifedesk_presentation_db`
--          for Windows PowerShell / MySQL 8.0+ practical demonstration.
-- Safe Isolation: Keeps the presentation database completely separate from
--                 `lifedesk_db` (Phase 4) and Supabase/PostgreSQL production.
-- ============================================================================

-- Re-create cleanly when resetting the presentation database in a demo
DROP DATABASE IF EXISTS lifedesk_presentation_db;

CREATE DATABASE lifedesk_presentation_db
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

-- Select the newly created presentation database
USE lifedesk_presentation_db;

-- Configure connection character set and strict integrity rules
SET NAMES utf8mb4;
SET SESSION sql_mode = 'STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION';

-- Quick confirmation output in PowerShell
SELECT
  DATABASE() AS active_database,
  @@character_set_database AS charset_name,
  @@collation_database AS collation_name,
  VERSION() AS mysql_version;
