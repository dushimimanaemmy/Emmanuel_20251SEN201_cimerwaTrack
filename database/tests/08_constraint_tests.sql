/* =============================================================================
   SCRIPT NAME: 08_constraint_tests.sql
   STUDENT NAME: DUSHIMIMANA Emmanuel
   STUDENT ID:   20251SEN201
   GROUP:        Monday Grp I (mon)
   PROJECT NAME: cimerwaTrack (CIMERWA Cement Dealer Stock Reconciliation & Revenue Integrity System)
   INSTRUCTOR:   Eric Maniraguha
   COURSE:       INSY 8311 - Database Development with PL/SQL
   PHASE:        Phase IV - Tables, Data Loading and Validation (Task 3)
   =============================================================================
   PURPOSE:
   Proves every constraint type (PK, UNIQUE, FK, NOT NULL, CHECK, and View
   WITH READ ONLY / WITH CHECK OPTION) rejects invalid data with exact
   Oracle error messages, and verifies all constraints remain ENABLED & VALIDATED.
   ============================================================================= */

SET DEFINE OFF;
SET SERVEROUTPUT ON;
SET LINESIZE 180;
SET PAGESIZE 150;

PROMPT ====================================================================
PROMPT Phase IV - Task 3.3: Constraint Violation Proof Tests
PROMPT ====================================================================

DECLARE
    v_err VARCHAR2(300);
BEGIN
    -- 1. PRIMARY KEY test (pk_dealer)
    BEGIN
        INSERT INTO DEALER (dealer_id, dealer_name, district_location)
        VALUES ('DLR-001', 'Duplicate Dealer Test', 'Kigali');
        DBMS_OUTPUT.PUT_LINE('[FAIL] PK test did not reject duplicate dealer_id');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[PASS - PK]     Rejected duplicate DEALER PK: ' || SQLERRM);
    END;

    -- 2. UNIQUE test (uq_dispatch_orders_code)
    BEGIN
        INSERT INTO DISPATCH_ORDERS (
            dispatch_id, product_id, dealer_id, driver_id, dispatch_code,
            truck_plate, transport_cost, dispatch_qty, dispatch_date
        ) VALUES (
            9991, 'PRD-001', 'DLR-001', 'DRV-001', 'DSP-2024-0001',
            'RAB214B', 15000, 200, DATE '2024-06-15'
        );
        DBMS_OUTPUT.PUT_LINE('[FAIL] UQ test did not reject duplicate dispatch_code');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[PASS - UNIQUE] Rejected duplicate dispatch_code: ' || SQLERRM);
    END;

    -- 3. FOREIGN KEY test (fk_sales_dealer)
    BEGIN
        INSERT INTO DAILY_SALES (
            sale_id, dealer_id, product_id, sale_date, bags_sold, unit_price, total_cash
        ) VALUES (
            9991, 'DLR-999', 'PRD-001', DATE '2024-06-15', 10, 8500, 85000
        );
        DBMS_OUTPUT.PUT_LINE('[FAIL] FK test did not reject nonexistent dealer_id');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[PASS - FK]     Rejected orphan DAILY_SALES dealer_id: ' || SQLERRM);
    END;

    -- 4. NOT NULL test (nn_disp_driver_id)
    BEGIN
        INSERT INTO DISPATCH_ORDERS (
            dispatch_id, product_id, dealer_id, driver_id, dispatch_code,
            truck_plate, transport_cost, dispatch_qty, dispatch_date
        ) VALUES (
            9992, 'PRD-001', 'DLR-001', NULL, 'DSP-2024-9992',
            'RAB214B', 15000, 200, DATE '2024-06-15'
        );
        DBMS_OUTPUT.PUT_LINE('[FAIL] NOT NULL test did not reject NULL driver_id');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[PASS - NN]     Rejected NULL driver_id: ' || SQLERRM);
    END;

    -- 5a. CHECK test (ck_sales_bags_sold > 0)
    BEGIN
        INSERT INTO DAILY_SALES (
            sale_id, dealer_id, product_id, sale_date, bags_sold, unit_price, total_cash
        ) VALUES (
            9993, 'DLR-001', 'PRD-001', DATE '2024-06-15', -5, 8500, 0
        );
        DBMS_OUTPUT.PUT_LINE('[FAIL] CHECK test did not reject negative bags_sold');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[PASS - CHECK1] Rejected bags_sold <= 0: ' || SQLERRM);
    END;

    -- 5b. CHECK test (ck_receipts_theft_flag IN ('Y','N'))
    BEGIN
        INSERT INTO STOCK_RECEIPTS (
            receipt_id, dispatch_id, received_qty, delivery_days,
            received_date, receiver_id, theft_flag
        ) VALUES (
            9994, 1, 100, 2, DATE '2024-06-15', 'RCV-001', 'X'
        );
        DBMS_OUTPUT.PUT_LINE('[FAIL] CHECK test did not reject invalid theft_flag');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[PASS - CHECK2] Rejected invalid theft_flag ''X'': ' || SQLERRM);
    END;

    -- 5c. CHECK test (ck_dealer_status IN ('ACTIVE','SUSPENDED','INACTIVE'))
    BEGIN
        UPDATE DEALER SET status = 'CLOSED' WHERE dealer_id = 'DLR-001';
        DBMS_OUTPUT.PUT_LINE('[FAIL] CHECK test did not reject invalid status');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[PASS - CHECK3] Rejected invalid dealer status: ' || SQLERRM);
    END;

    -- 6a. PROTECTED VIEW WITH READ ONLY test
    BEGIN
        DELETE FROM vw_audit_security_readonly WHERE audit_id = 1;
        DBMS_OUTPUT.PUT_LINE('[FAIL] READ ONLY view allowed DELETE');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[PASS - VW RO]  Rejected DML on WITH READ ONLY view: ' || SQLERRM);
    END;

    -- 6b. PROTECTED VIEW WITH CHECK OPTION test
    BEGIN
        INSERT INTO vw_active_dealers_entry (
            dealer_id, dealer_name, district_location, official_bag_price_rwf, status
        ) VALUES (
            'DLR-998', 'Blocked Suspended Outlet', 'Gicumbi', 8500, 'SUSPENDED'
        );
        DBMS_OUTPUT.PUT_LINE('[FAIL] CHECK OPTION view allowed SUSPENDED insert');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[PASS - VW CHK] Rejected non-ACTIVE insert on WITH CHECK OPTION view: ' || SQLERRM);
    END;

    ROLLBACK;
END;
/

PROMPT ====================================================================
PROMPT Confirming All Constraints Are ENABLED and VALIDATED:
PROMPT ====================================================================
SELECT status, validated, COUNT(*) AS constraint_count
FROM user_constraints
WHERE table_name IN (
    'DEALER', 'CEMENT_PRODUCTS', 'DISPATCH_ORDERS',
    'STOCK_RECEIPTS', 'DAILY_SALES', 'MONTHLY_RECONCILIATION', 'AUDIT_LOG'
)
GROUP BY status, validated;
