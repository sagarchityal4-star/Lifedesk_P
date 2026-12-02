-- ============================================================================
-- LifeDesk – Your Personal Management System
-- File: 17_reset_database.sql
--
-- !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!
-- WARNING — DESTRUCTIVE PRESENTATION UTILITY (OPTIONAL)
-- This script PERMANENTLY DROPS ONLY the presentation database:
--     `lifedesk_presentation_db`
-- It does NOT drop, alter, or touch `lifedesk_db` (Phase 4) or the Supabase/
-- PostgreSQL production database (`sql/`).
-- DO NOT run this script during normal setup or before your professor checks
-- your populated tables! Only run it if you explicitly want to wipe and
-- rebuild `lifedesk_presentation_db` from `01_database_setup.sql`.
-- !!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!
-- ============================================================================

DROP DATABASE IF EXISTS lifedesk_presentation_db;

-- Confirm `lifedesk_presentation_db` has been removed
SHOW DATABASES LIKE 'lifedesk_presentation_db';
