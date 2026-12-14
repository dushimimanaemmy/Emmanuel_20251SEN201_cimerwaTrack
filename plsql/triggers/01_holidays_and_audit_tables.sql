/* =============================================================================
   SCRIPT NAME: 01_holidays_and_audit_tables.sql
   STUDENT NAME: DUSHIMIMANA Emmanuel
   STUDENT ID:   20251SEN201
   GROUP:        Monday Grp I (mon)
   PROJECT NAME: cimerwaTrack (CIMERWA Cement Dealer Stock Reconciliation & Revenue Integrity System)
   INSTRUCTOR:   Eric Maniraguha
   COURSE:       INSY 8311 - Database Development with PL/SQL
   PHASE:        Phase VI - Advanced Programming and Auditing (Task 1)
   =============================================================================
   PURPOSE:
   Creates:
     1. HOLIDAYS table storing official Rwanda public holidays (including the
        upcoming month, e.g., Jan 2027 New Year's Day & Feb 2027 Heroes' Day)
     2. SECURITY_AUDIT_LOG table recording user, timestamp, table, operation,
        attempt_result (ALLOWED or DENIED), and detailed reason message
     3. pkg_security_ctx package holding an optional session test-date override
        so weekend and holiday behavior can be tested cleanly on any weekday
   ============================================================================= */

SET DEFINE OFF;
SET SERVEROUTPUT ON;

BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE SECURITY_AUDIT_LOG PURGE';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -942 THEN RAISE; END IF;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE HOLIDAYS PURGE';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -942 THEN RAISE; END IF;
END;
/

CREATE TABLE HOLIDAYS (
    holiday_id   NUMBER(10)    CONSTRAINT nn_hol_id     NOT NULL,
    holiday_date DATE          CONSTRAINT nn_hol_date   NOT NULL,
    holiday_name VARCHAR2(100) CONSTRAINT nn_hol_name   NOT NULL,
    country_code VARCHAR2(10)  DEFAULT 'RW' CONSTRAINT nn_hol_country NOT NULL,
    is_active    CHAR(1)       DEFAULT 'Y'  CONSTRAINT nn_hol_active  NOT NULL,
    CONSTRAINT pk_holidays PRIMARY KEY (holiday_id) USING INDEX TABLESPACE cimerwa_idx,
    CONSTRAINT uq_holidays_date UNIQUE (holiday_date) USING INDEX TABLESPACE cimerwa_idx,
    CONSTRAINT ck_holidays_active CHECK (is_active IN ('Y', 'N'))
) TABLESPACE cimerwa_data;

CREATE TABLE SECURITY_AUDIT_LOG (
    sec_audit_id      NUMBER(10)    CONSTRAINT nn_sec_aud_id     NOT NULL,
    attempt_user      VARCHAR2(50)  DEFAULT USER CONSTRAINT nn_sec_aud_user NOT NULL,
    attempt_timestamp TIMESTAMP     DEFAULT SYSTIMESTAMP CONSTRAINT nn_sec_aud_ts NOT NULL,
    table_name        VARCHAR2(50)  CONSTRAINT nn_sec_aud_tbl    NOT NULL,
    operation         VARCHAR2(15)  CONSTRAINT nn_sec_aud_op     NOT NULL,
    attempt_result    VARCHAR2(10)  CONSTRAINT nn_sec_aud_res    NOT NULL,
    effective_date    DATE          CONSTRAINT nn_sec_aud_effdt  NOT NULL,
    reason_message    VARCHAR2(300) CONSTRAINT nn_sec_aud_msg    NOT NULL,
    CONSTRAINT pk_security_audit_log PRIMARY KEY (sec_audit_id) USING INDEX TABLESPACE cimerwa_idx,
    CONSTRAINT ck_sec_aud_op CHECK (operation IN ('INSERT', 'UPDATE', 'DELETE')),
    CONSTRAINT ck_sec_aud_result CHECK (attempt_result IN ('ALLOWED', 'DENIED'))
) TABLESPACE cimerwa_data;

-- Seed Rwandan public holidays (covering Dec 2026 + upcoming month Jan 2027 + Feb 2027)
INSERT INTO HOLIDAYS (holiday_id, holiday_date, holiday_name, country_code, is_active)
VALUES (1, DATE '2026-12-25', 'Christmas Day (Rwanda)', 'RW', 'Y');

INSERT INTO HOLIDAYS (holiday_id, holiday_date, holiday_name, country_code, is_active)
VALUES (2, DATE '2026-12-26', 'Boxing Day (Rwanda)', 'RW', 'Y');

INSERT INTO HOLIDAYS (holiday_id, holiday_date, holiday_name, country_code, is_active)
VALUES (3, DATE '2027-01-01', 'New Year''s Day (Upcoming Month Holiday)', 'RW', 'Y');

INSERT INTO HOLIDAYS (holiday_id, holiday_date, holiday_name, country_code, is_active)
VALUES (4, DATE '2027-01-02', 'Day After New Year (Upcoming Month Holiday)', 'RW', 'Y');

INSERT INTO HOLIDAYS (holiday_id, holiday_date, holiday_name, country_code, is_active)
VALUES (5, DATE '2027-02-01', 'National Heroes'' Day (Rwanda)', 'RW', 'Y');

COMMIT;

-- Session-level context package for controlled weekend/holiday testing
CREATE OR REPLACE PACKAGE pkg_security_ctx AS
    g_test_date DATE := NULL;
    PROCEDURE set_test_date(p_date IN DATE);
    PROCEDURE clear_test_date;
    FUNCTION  get_effective_date RETURN DATE;
END pkg_security_ctx;
/

CREATE OR REPLACE PACKAGE BODY pkg_security_ctx AS
    PROCEDURE set_test_date(p_date IN DATE) IS
    BEGIN
        g_test_date := TRUNC(p_date);
    END set_test_date;

    PROCEDURE clear_test_date IS
    BEGIN
        g_test_date := NULL;
    END clear_test_date;

    FUNCTION get_effective_date RETURN DATE IS
    BEGIN
        RETURN NVL(g_test_date, TRUNC(SYSDATE));
    END get_effective_date;
END pkg_security_ctx;
/

SHOW ERRORS PACKAGE pkg_security_ctx;
SHOW ERRORS PACKAGE BODY pkg_security_ctx;

SELECT holiday_id, TO_CHAR(holiday_date, 'YYYY-MM-DD (DY)') AS holiday_dt, holiday_name
FROM HOLIDAYS
ORDER BY holiday_date;
