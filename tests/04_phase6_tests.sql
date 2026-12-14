/* =============================================================================
   SCRIPT NAME: 04_phase6_tests.sql
   STUDENT NAME: DUSHIMIMANA Emmanuel
   STUDENT ID:   20251SEN201
   GROUP:        Monday Grp I (mon)
   PROJECT NAME: cimerwaTrack (CIMERWA Cement Dealer Stock Reconciliation & Revenue Integrity System)
   INSTRUCTOR:   Eric Maniraguha
   COURSE:       INSY 8311 - Database Development with PL/SQL
   PHASE:        Phase VI - Advanced Programming and Auditing (Verification Tests 1-7)
   =============================================================================
   PURPOSE:
   Executes Phase VI verification tests:
     Test 1: Weekday INSERT denied on DISPATCH_ORDERS (MON 2026-12-14)
     Test 2: Weekday UPDATE denied on DEALER (MON 2026-12-14)
     Test 3: Weekday DELETE denied on DAILY_SALES via compound trigger (MON 2026-12-14)
     Test 4: Weekend INSERT allowed on DISPATCH_ORDERS & DAILY_SALES (SUN 2026-12-13)
     Test 5: Upcoming-month Holiday INSERT denied (2027-01-01 New Year's Day)
     Test 6: Audit log preserves ALLOWED & DENIED rows even after ROLLBACK
     Test 7: SQL Injection payload succeeds on vulnerable lookup vs blocked on safe lookup
   (Test 8 - Least-Privilege User Access Block runs in 04b_privilege_block_test.sql)
   ============================================================================= */

SET DEFINE OFF;
SET SERVEROUTPUT ON;
SET LINESIZE 180;

PROMPT ====================================================================
PROMPT Phase VI - Verification Suite (Tests 1 through 7)
PROMPT ====================================================================

DECLARE
    v_test_disp_id  NUMBER := 999901;
    v_test_sale_id  NUMBER := 999901;
    v_aud_before    NUMBER := 0;
    v_aud_after     NUMBER := 0;
    v_name          VARCHAR2(100);
    v_district      VARCHAR2(60);
    v_cnt           NUMBER;

    PROCEDURE assert_denied(p_label IN VARCHAR2, p_sqlcode IN NUMBER, p_sqlerrm IN VARCHAR2) IS
    BEGIN
        IF p_sqlcode = -20101 THEN
            DBMS_OUTPUT.PUT_LINE('[PASS] ' || p_label || ' | Code=' || p_sqlcode || ' | Msg=' || SUBSTR(p_sqlerrm, 1, 110));
        ELSE
            DBMS_OUTPUT.PUT_LINE('[FAIL] ' || p_label || ' | Expected=-20101 | Actual=' || p_sqlcode || ' ' || p_sqlerrm);
        END IF;
    END assert_denied;
BEGIN
    SELECT COUNT(*) INTO v_aud_before FROM SECURITY_AUDIT_LOG;

    -- =================================================================
    -- TEST 1: Weekday INSERT denied on DISPATCH_ORDERS (2026-12-14 MON)
    -- =================================================================
    pkg_security_ctx.set_test_date(DATE '2026-12-14');
    BEGIN
        INSERT INTO DISPATCH_ORDERS (
            dispatch_id, product_id, dealer_id, driver_id, dispatch_code,
            truck_plate, transport_cost, dispatch_qty, dispatch_date
        ) VALUES (
            v_test_disp_id, 'PRD-001', 'DLR-001', 'DRV-999', 'DSP-TEST-01',
            'RAD-999Z', 50000, 100, DATE '2026-12-14'
        );
        DBMS_OUTPUT.PUT_LINE('[FAIL] Test 1: Weekday INSERT was unexpectedly allowed.');
        ROLLBACK;
    EXCEPTION
        WHEN OTHERS THEN
            assert_denied('Test 1: Weekday INSERT on DISPATCH_ORDERS (MON 2026-12-14)', SQLCODE, SQLERRM);
    END;

    -- =================================================================
    -- TEST 2: Weekday UPDATE denied on DEALER (2026-12-14 MON)
    -- =================================================================
    BEGIN
        UPDATE DEALER
        SET official_bag_price_rwf = official_bag_price_rwf
        WHERE dealer_id = 'DLR-001';
        DBMS_OUTPUT.PUT_LINE('[FAIL] Test 2: Weekday UPDATE was unexpectedly allowed.');
        ROLLBACK;
    EXCEPTION
        WHEN OTHERS THEN
            assert_denied('Test 2: Weekday UPDATE on DEALER (MON 2026-12-14)', SQLCODE, SQLERRM);
    END;

    -- =================================================================
    -- TEST 3: Weekday DELETE denied on DAILY_SALES (Compound Trigger)
    -- =================================================================
    BEGIN
        DELETE FROM DAILY_SALES WHERE sale_id = 1;
        DBMS_OUTPUT.PUT_LINE('[FAIL] Test 3: Weekday DELETE on DAILY_SALES was unexpectedly allowed.');
        ROLLBACK;
    EXCEPTION
        WHEN OTHERS THEN
            assert_denied('Test 3: Weekday DELETE on DAILY_SALES (Compound Trigger)', SQLCODE, SQLERRM);
    END;

    -- =================================================================
    -- TEST 4: Weekend INSERT allowed (2026-12-13 SUN) + Compound Trigger
    -- =================================================================
    pkg_security_ctx.set_test_date(DATE '2026-12-13');
    BEGIN
        INSERT INTO DISPATCH_ORDERS (
            dispatch_id, product_id, dealer_id, driver_id, dispatch_code,
            truck_plate, transport_cost, dispatch_qty, dispatch_date
        ) VALUES (
            v_test_disp_id, 'PRD-001', 'DLR-001', 'DRV-999', 'DSP-TEST-02',
            'RAD-999Z', 50000, 100, DATE '2026-12-13'
        );

        INSERT INTO DAILY_SALES (
            sale_id, dealer_id, product_id, sale_date, bags_sold,
            unit_price, total_cash, promotion_cost
        ) VALUES (
            v_test_sale_id, 'DLR-001', 'PRD-001', DATE '2026-12-13', 10,
            8500, 85000, 0
        );

        -- Roll back test rows so baseline 1,000-row dataset remains untouched;
        -- Autonomous audit entries remain committed!
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('[PASS] Test 4: Weekend INSERT allowed on DISPATCH_ORDERS & DAILY_SALES (SUN 2026-12-13) with no ORA-04091.');
    EXCEPTION
        WHEN OTHERS THEN
            ROLLBACK;
            DBMS_OUTPUT.PUT_LINE('[FAIL] Test 4: Weekend INSERT failed: ' || SQLCODE || ' ' || SQLERRM);
    END;

    -- =================================================================
    -- TEST 5: Upcoming-Month Holiday INSERT denied (2027-01-01 New Year)
    -- =================================================================
    pkg_security_ctx.set_test_date(DATE '2027-01-01');
    BEGIN
        INSERT INTO DISPATCH_ORDERS (
            dispatch_id, product_id, dealer_id, driver_id, dispatch_code,
            truck_plate, transport_cost, dispatch_qty, dispatch_date
        ) VALUES (
            v_test_disp_id, 'PRD-001', 'DLR-001', 'DRV-999', 'DSP-TEST-03',
            'RAD-999Z', 50000, 100, DATE '2027-01-01'
        );
        DBMS_OUTPUT.PUT_LINE('[FAIL] Test 5: Holiday INSERT was unexpectedly allowed.');
        ROLLBACK;
    EXCEPTION
        WHEN OTHERS THEN
            assert_denied('Test 5: Holiday INSERT denied (2027-01-01 New Year''s Day)', SQLCODE, SQLERRM);
    END;

    -- Clear test date override
    pkg_security_ctx.clear_test_date;

    -- =================================================================
    -- TEST 6: Audit Log Persistence Verification
    -- =================================================================
    SELECT COUNT(*) INTO v_aud_after FROM SECURITY_AUDIT_LOG;
    IF v_aud_after >= v_aud_before + 6 THEN
        DBMS_OUTPUT.PUT_LINE('[PASS] Test 6: Autonomous SECURITY_AUDIT_LOG persisted '
            || (v_aud_after - v_aud_before) || ' new ALLOWED/DENIED records (total=' || v_aud_after || ').');
    ELSE
        DBMS_OUTPUT.PUT_LINE('[FAIL] Test 6: Expected >= 6 new audit rows, found ' || (v_aud_after - v_aud_before));
    END IF;

    -- =================================================================
    -- TEST 7: SQL Injection Demo (Vulnerable vs Safe Bind + Regex)
    -- =================================================================
    DBMS_OUTPUT.PUT_LINE('--- Test 7a: Vulnerable dynamic SQL with payload ''DLR-001'''' OR ''''1''''=''''1'' ---');
    sp_vulnerable_dealer_lookup('DLR-001'' OR ''1''=''1');

    DBMS_OUTPUT.PUT_LINE('--- Test 7b: Safe bind + regex procedure with same SQLi payload ---');
    BEGIN
        sp_safe_dealer_lookup('DLR-001'' OR ''1''=''1', v_name, v_district);
        DBMS_OUTPUT.PUT_LINE('[FAIL] Test 7b: Safe lookup did not block SQLi payload!');
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE = -20102 THEN
                DBMS_OUTPUT.PUT_LINE('[PASS] Test 7b: Safe lookup blocked SQLi payload | ' || SQLERRM);
            ELSE
                DBMS_OUTPUT.PUT_LINE('[FAIL] Test 7b: Unexpected error: ' || SQLERRM);
            END IF;
    END;

    sp_safe_dealer_lookup('DLR-001', v_name, v_district);
    sp_safe_table_row_count('DEALER', v_cnt);
    DBMS_OUTPUT.PUT_LINE('[PASS] Test 7c: Valid bind lookup succeeded -> ' || v_name || ' (' || v_district || '), DEALER rows=' || v_cnt);
END;
/
