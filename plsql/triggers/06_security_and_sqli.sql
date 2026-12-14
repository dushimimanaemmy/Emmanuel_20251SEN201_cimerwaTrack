/* =============================================================================
   SCRIPT NAME: 06_security_and_sqli.sql
   STUDENT NAME: DUSHIMIMANA Emmanuel
   STUDENT ID:   20251SEN201
   GROUP:        Monday Grp I (mon)
   PROJECT NAME: cimerwaTrack (CIMERWA Cement Dealer Stock Reconciliation & Revenue Integrity System)
   INSTRUCTOR:   Eric Maniraguha
   COURSE:       INSY 8311 - Database Development with PL/SQL
   PHASE:        Phase VI - Advanced Programming and Auditing (Access Control & SQLi)
   =============================================================================
   PURPOSE:
   1. Creates a least-privilege database user (cimerwa_clerk) with ONLY
      CREATE SESSION and SELECT on vw_dispatch_custody_report (no access to
      HOLIDAYS, SECURITY_AUDIT_LOG, DEALER, or DML on core tables).
   2. Demonstrates a vulnerable dynamic SQL lookup (sp_vulnerable_dealer_lookup)
      vs. a hardened bind-variable + regex-validated lookup (sp_safe_dealer_lookup)
      and a DBMS_ASSERT-validated identifier lookup (sp_safe_table_row_count).
   ============================================================================= */

SET DEFINE OFF;
SET SERVEROUTPUT ON;
SET LINESIZE 180;

PROMPT ====================================================================
PROMPT Phase VI - Access Control: Creating Least-Privilege User cimerwa_clerk
PROMPT ====================================================================

DECLARE
    v_exists NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_exists FROM all_users WHERE username = 'CIMERWA_CLERK';
    IF v_exists > 0 THEN
        EXECUTE IMMEDIATE 'DROP USER cimerwa_clerk CASCADE';
    END IF;
END;
/

CREATE USER cimerwa_clerk IDENTIFIED BY clerk123
    DEFAULT TABLESPACE cimerwa_data
    TEMPORARY TABLESPACE cimerwa_temp
    QUOTA 0 ON cimerwa_data;

GRANT CREATE SESSION TO cimerwa_clerk;
GRANT SELECT ON emmanuel_admin.vw_dispatch_custody_report TO cimerwa_clerk;

PROMPT Least-privilege user CIMERWA_CLERK created with SELECT only on VW_DISPATCH_CUSTODY_REPORT.

PROMPT ====================================================================
PROMPT Phase VI - SQL Injection Prevention Procedures
PROMPT ====================================================================

-- 1. VULNERABLE PROCEDURE (FOR EDUCATIONAL DEMONSTRATION ONLY)
-- Concatenates user input directly into dynamic SQL without bind variables.
CREATE OR REPLACE PROCEDURE sp_vulnerable_dealer_lookup (
    p_dealer_input IN VARCHAR2
) IS
    TYPE t_cur IS REF CURSOR;
    v_cur    t_cur;
    v_id     DEALER.dealer_id%TYPE;
    v_name   DEALER.dealer_name%TYPE;
    v_sql    VARCHAR2(1000);
    v_rows   NUMBER := 0;
BEGIN
    v_sql := 'SELECT dealer_id, dealer_name FROM DEALER WHERE dealer_id = ''' || p_dealer_input || '''';
    OPEN v_cur FOR v_sql;
    LOOP
        FETCH v_cur INTO v_id, v_name;
        EXIT WHEN v_cur%NOTFOUND;
        v_rows := v_rows + 1;
        IF v_rows <= 3 THEN
            DBMS_OUTPUT.PUT_LINE('  [VULN ROW ' || v_rows || '] ' || v_id || ' - ' || v_name);
        END IF;
    END LOOP;
    CLOSE v_cur;
    DBMS_OUTPUT.PUT_LINE('  [VULN TOTAL ROWS RETURNED]: ' || v_rows);
END sp_vulnerable_dealer_lookup;
/

-- 2. SAFE PROCEDURE (INPUT REGEX VALIDATION + BIND VARIABLE)
-- Strictly enforces DLR-NNN format and binds input with :id placeholder.
CREATE OR REPLACE PROCEDURE sp_safe_dealer_lookup (
    p_dealer_input IN  VARCHAR2,
    p_dealer_name  OUT VARCHAR2,
    p_district     OUT VARCHAR2
) IS
    v_clean VARCHAR2(50);
    v_sql   VARCHAR2(500);
BEGIN
    v_clean := TRIM(p_dealer_input);

    IF v_clean IS NULL OR NOT REGEXP_LIKE(v_clean, '^DLR-[0-9]{3}$') THEN
        RAISE_APPLICATION_ERROR(
            -20102,
            'SQLi / Invalid input blocked: dealer_id must match pattern DLR-NNN.'
        );
    END IF;

    v_sql := 'SELECT dealer_name, district_location FROM DEALER WHERE dealer_id = :id';
    EXECUTE IMMEDIATE v_sql INTO p_dealer_name, p_district USING v_clean;
END sp_safe_dealer_lookup;
/

-- 3. SAFE IDENTIFIER PROCEDURE (DBMS_ASSERT + WHITELIST)
CREATE OR REPLACE PROCEDURE sp_safe_table_row_count (
    p_table_name IN  VARCHAR2,
    p_row_count  OUT NUMBER
) IS
    v_safe_tbl VARCHAR2(128);
BEGIN
    v_safe_tbl := DBMS_ASSERT.SIMPLE_SQL_NAME(UPPER(TRIM(p_table_name)));

    IF v_safe_tbl NOT IN ('DEALER', 'CEMENT_PRODUCTS', 'DISPATCH_ORDERS', 'STOCK_RECEIPTS', 'DAILY_SALES') THEN
        RAISE_APPLICATION_ERROR(-20103, 'Table not on approved read whitelist: ' || v_safe_tbl);
    END IF;

    EXECUTE IMMEDIATE 'SELECT COUNT(*) FROM ' || v_safe_tbl INTO p_row_count;
END sp_safe_table_row_count;
/

SHOW ERRORS PROCEDURE sp_vulnerable_dealer_lookup;
SHOW ERRORS PROCEDURE sp_safe_dealer_lookup;
SHOW ERRORS PROCEDURE sp_safe_table_row_count;
