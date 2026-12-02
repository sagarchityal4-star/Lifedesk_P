-- ============================================================================
-- LifeDesk – Your Personal Management System
-- File: 13_constraints_demonstration.sql
-- Purpose: Safely demonstrates ALL 6 relational constraint types:
--          1. PRIMARY KEY
--          2. FOREIGN KEY (both invalid insert and ON DELETE RESTRICT)
--          3. NOT NULL
--          4. UNIQUE
--          5. CHECK
--          6. DEFAULT
--
-- IMPORTANT SAFETY DESIGN:
--   - Negative tests are executed inside a controlled stored procedure using
--     `DECLARE CONTINUE HANDLER FOR SQLEXCEPTION` + `GET DIAGNOSTICS` so every
--     expected failure is ACTUALLY triggered by MySQL 8.0, captured with its
--     exact SQLSTATE/ERROR code, and printed cleanly WITHOUT aborting the script
--     or modifying any of the 1,100 real records!
--   - Positive DEFAULT testing runs inside START TRANSACTION ... ROLLBACK.
-- ============================================================================

USE lifedesk_presentation_db;

-- ============================================================================
-- PART A: SAFE POSITIVE DEMONSTRATION OF `DEFAULT` CONSTRAINTS
-- Definition in 02_create_tables.sql:
--   expense_categories.is_recurring BOOLEAN NOT NULL DEFAULT FALSE
--   expenses.payment_status VARCHAR(20) NOT NULL DEFAULT 'Paid'
--   reminders.reminder_priority VARCHAR(20) NOT NULL DEFAULT 'Medium'
--   reminders.reminder_status VARCHAR(20) NOT NULL DEFAULT 'Open'
-- ============================================================================
START TRANSACTION;

INSERT INTO expenses (
  record_id, user_id, category_id, asset_id, expense_date,
  description, merchant, amount_inr, payment_mode, due_date
) VALUES (
  'E9900', 'U001', 6, NULL, '2026-10-20',
  'Default status test', 'Local Store', 250.00, 'UPI', '2026-10-20'
);

INSERT INTO reminders (record_id) VALUES ('E9900');

-- Expected: payment_status='Paid', reminder_priority='Medium', reminder_status='Open'
SELECT
  e.record_id,
  e.payment_status AS defaulted_payment_status,
  r.reminder_priority AS defaulted_priority,
  r.reminder_status AS defaulted_status
FROM expenses e
INNER JOIN reminders r ON e.record_id = r.record_id
WHERE e.record_id = 'E9900';

-- Cleanly revert so zero test records remain
ROLLBACK;

-- ============================================================================
-- PART B: CONTROLLED NEGATIVE CONSTRAINT DEMONSTRATIONS (EXPECTED FAILURES)
-- Raw statements shown in comments for manual interactive testing if desired:
--   1. PK Violation:   INSERT INTO users VALUES ('U001','Dup','25-34','Pune','Salaried',50000);
--   2. FK Violation:   INSERT INTO expenses (record_id,user_id,category_id,expense_date,amount_inr,due_date) VALUES ('E9901','U999',6,'2026-10-20',500,'2026-10-20');
--   3. NOT NULL Viol.: INSERT INTO users (user_id,user_name,age_group,city,occupation,monthly_income_inr) VALUES ('U999',NULL,'25-34','Pune','Salaried',50000);
--   4. UNIQUE Viol.:   INSERT INTO expense_categories (category_name,need_type,is_recurring) VALUES ('Rent','Essential',TRUE);
--   5. CHECK Amount:   INSERT INTO expenses (record_id,user_id,category_id,expense_date,amount_inr,due_date) VALUES ('E9902','U001',6,'2026-10-20',-500.00,'2026-10-20');
--   6. CHECK Dates:    INSERT INTO documents (user_id,document_type,document_issue_date,document_expiry_date) VALUES ('U001','Passport','2026-05-01','2025-05-01');
--   7. ON DEL RESTR.:  DELETE FROM users WHERE user_id = 'U001';
-- ============================================================================

DROP PROCEDURE IF EXISTS demo_run_constraint_tests;

DELIMITER $$

CREATE PROCEDURE demo_run_constraint_tests()
BEGIN
  DECLARE v_errno INT DEFAULT 0;
  DECLARE v_state VARCHAR(10) DEFAULT '';
  DECLARE v_msg   VARCHAR(255) DEFAULT '';
  DECLARE v_test  VARCHAR(100) DEFAULT '';

  CREATE TEMPORARY TABLE tmp_constraint_results (
    test_no          INT PRIMARY KEY,
    constraint_type  VARCHAR(50),
    test_description VARCHAR(120),
    outcome          VARCHAR(30),
    mysql_error_code INT,
    sql_state        VARCHAR(10),
    error_message    VARCHAR(255)
  );

  BEGIN
    DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
    BEGIN
      GET DIAGNOSTICS CONDITION 1
        v_errno = MYSQL_ERRNO,
        v_state = RETURNED_SQLSTATE,
        v_msg   = MESSAGE_TEXT;
    END;

    -- Test 1: PRIMARY KEY (`pk_users`) — reject duplicate 'U001'
    SET v_errno = 0; SET v_state = ''; SET v_msg = '';
    INSERT INTO users (user_id, user_name, age_group, city, occupation, monthly_income_inr)
    VALUES ('U001', 'Duplicate User', '25-34', 'Pune', 'Salaried', 50000.00);
    INSERT INTO tmp_constraint_results VALUES
      (1, 'PRIMARY KEY (pk_users)', 'Duplicate user_id = U001', IF(v_errno > 0, 'REJECTED (PASS)', 'UNEXPECTED PASS'), v_errno, v_state, v_msg);

    -- Test 2: FOREIGN KEY (`fk_expenses_user`) — reject nonexistent 'U999'
    SET v_errno = 0; SET v_state = ''; SET v_msg = '';
    INSERT INTO expenses (record_id, user_id, category_id, expense_date, amount_inr, due_date)
    VALUES ('E9901', 'U999', 6, '2026-10-20', 500.00, '2026-10-20');
    INSERT INTO tmp_constraint_results VALUES
      (2, 'FOREIGN KEY (fk_expenses_user)', 'Orphan user_id = U999 in expenses', IF(v_errno > 0, 'REJECTED (PASS)', 'UNEXPECTED PASS'), v_errno, v_state, v_msg);

    -- Test 3: NOT NULL (`users.user_name`) — reject NULL name
    SET v_errno = 0; SET v_state = ''; SET v_msg = '';
    INSERT INTO users (user_id, user_name, age_group, city, occupation, monthly_income_inr)
    VALUES ('U999', NULL, '25-34', 'Pune', 'Salaried', 50000.00);
    INSERT INTO tmp_constraint_results VALUES
      (3, 'NOT NULL (users.user_name)', 'Insert NULL into mandatory user_name', IF(v_errno > 0, 'REJECTED (PASS)', 'UNEXPECTED PASS'), v_errno, v_state, v_msg);

    -- Test 4: UNIQUE (`uq_expense_categories_name`) — reject duplicate category 'Rent'
    SET v_errno = 0; SET v_state = ''; SET v_msg = '';
    INSERT INTO expense_categories (category_name, need_type, is_recurring)
    VALUES ('Rent', 'Essential', TRUE);
    INSERT INTO tmp_constraint_results VALUES
      (4, 'UNIQUE (uq_expense_categories_name)', 'Duplicate category_name = Rent', IF(v_errno > 0, 'REJECTED (PASS)', 'UNEXPECTED PASS'), v_errno, v_state, v_msg);

    -- Test 5: CHECK (`chk_expenses_amount_pos`) — reject negative amount -500.00
    SET v_errno = 0; SET v_state = ''; SET v_msg = '';
    INSERT INTO expenses (record_id, user_id, category_id, expense_date, amount_inr, due_date)
    VALUES ('E9902', 'U001', 6, '2026-10-20', -500.00, '2026-10-20');
    INSERT INTO tmp_constraint_results VALUES
      (5, 'CHECK (chk_expenses_amount_pos)', 'Negative amount_inr = -500.00', IF(v_errno > 0, 'REJECTED (PASS)', 'UNEXPECTED PASS'), v_errno, v_state, v_msg);

    -- Test 6: CHECK (`chk_documents_dates`) — reject expiry_date <= issue_date
    SET v_errno = 0; SET v_state = ''; SET v_msg = '';
    INSERT INTO documents (user_id, document_type, document_issue_date, document_expiry_date)
    VALUES ('U001', 'Passport', '2026-05-01', '2025-05-01');
    INSERT INTO tmp_constraint_results VALUES
      (6, 'CHECK (chk_documents_dates)', 'document_expiry_date <= document_issue_date', IF(v_errno > 0, 'REJECTED (PASS)', 'UNEXPECTED PASS'), v_errno, v_state, v_msg);

    -- Test 7: FOREIGN KEY Referential Action (`ON DELETE RESTRICT`) — protect user U001
    SET v_errno = 0; SET v_state = ''; SET v_msg = '';
    DELETE FROM users WHERE user_id = 'U001';
    INSERT INTO tmp_constraint_results VALUES
      (7, 'ON DELETE RESTRICT (fk_assets_user)', 'Attempt DELETE FROM users WHERE user_id = U001', IF(v_errno > 0, 'REJECTED (PASS)', 'UNEXPECTED PASS'), v_errno, v_state, v_msg);
  END;

  SELECT * FROM tmp_constraint_results ORDER BY test_no;
  DROP TEMPORARY TABLE IF EXISTS tmp_constraint_results;
END$$

DELIMITER ;

CALL demo_run_constraint_tests();
DROP PROCEDURE IF EXISTS demo_run_constraint_tests;

-- Confirm baseline 1,100-row dataset remains 100% untouched
SELECT
  (SELECT COUNT(*) FROM users) AS users_count,
  (SELECT COUNT(*) FROM expenses) AS expenses_count,
  (SELECT COUNT(*) FROM reminders) AS reminders_count;
