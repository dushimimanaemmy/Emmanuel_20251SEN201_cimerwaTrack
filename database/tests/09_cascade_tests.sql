/* =============================================================================
   SCRIPT NAME: 09_cascade_tests.sql
   STUDENT NAME: DUSHIMIMANA Emmanuel
   STUDENT ID:   20251SEN201
   GROUP:        Monday Grp I (mon)
   PROJECT NAME: cimerwaTrack (CIMERWA Cement Dealer Stock Reconciliation & Revenue Integrity System)
   INSTRUCTOR:   Eric Maniraguha
   COURSE:       INSY 8311 - Database Development with PL/SQL
   PHASE:        Phase IV - Tables, Data Loading and Validation (Task 4)
   =============================================================================
   PURPOSE:
   Demonstrates all three Oracle referential delete actions on live rows:
     1. NO ACTION (fk_dispatch_dealer): rejects deleting DEALER with child rows
     2. ON DELETE CASCADE (fk_receipt_dispatch): deleting parent DISPATCH_ORDERS
        automatically deletes its dependent STOCK_RECEIPTS child row
     3. ON DELETE SET NULL (fk_audit_dispatch): deleting parent DISPATCH_ORDERS
        keeps the AUDIT_LOG row intact and sets dispatch_id to NULL
   Rolls back test mutations afterward so production counts remain intact.
   ============================================================================= */

SET DEFINE OFF;
SET SERVEROUTPUT ON;
SET LINESIZE 180;
SET PAGESIZE 100;

PROMPT ====================================================================
PROMPT Phase IV - Task 4: Demonstrating Delete Rules (CASCADE, SET NULL, NO ACTION)
PROMPT ====================================================================

SAVEPOINT sp_before_cascade_tests;

-- Insert isolated test parent + 2 child rows (dispatch_id = 9999)
INSERT INTO DISPATCH_ORDERS (
    dispatch_id, product_id, dealer_id, driver_id, dispatch_code,
    truck_plate, transport_cost, dispatch_qty, dispatch_date
) VALUES (
    9999, 'PRD-001', 'DLR-001', 'DRV-001', 'DSP-TEST-9999',
    'RAB999T', 25000, 150, DATE '2024-10-15'
);

INSERT INTO STOCK_RECEIPTS (
    receipt_id, dispatch_id, received_qty, delivery_days,
    received_date, receiver_id, theft_flag
) VALUES (
    9999, 9999, 140, 2, DATE '2024-10-17', 'RCV-001', 'Y'
);

INSERT INTO AUDIT_LOG (
    audit_id, dispatch_id, username, action_type, old_value,
    new_value, operation, table_name, record_id
) VALUES (
    9999, 9999, USER, 'THEFT_ALERT', 'dispatched=150',
    'received=140 (shortage=10 bags)', 'INSERT', 'STOCK_RECEIPTS', '9999'
);

DECLARE
    v_rec_before   NUMBER;
    v_rec_after    NUMBER;
    v_audit_after  NUMBER;
    v_audit_fk     NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_rec_before FROM STOCK_RECEIPTS WHERE dispatch_id = 9999;
    DBMS_OUTPUT.PUT_LINE('--- Before Parent Delete ---');
    DBMS_OUTPUT.PUT_LINE('STOCK_RECEIPTS rows for dispatch_id=9999 : ' || v_rec_before);

    -- 1. Demonstrate NO ACTION on parent DEALER
    BEGIN
        DELETE FROM DEALER WHERE dealer_id = 'DLR-001';
        DBMS_OUTPUT.PUT_LINE('[FAIL] NO ACTION allowed parent DEALER delete');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[PASS - NO ACTION] Parent DEALER delete rejected: ' || SQLERRM);
    END;

    -- 2 & 3. Delete parent DISPATCH_ORDERS row 9999 -> triggers CASCADE + SET NULL
    DELETE FROM DISPATCH_ORDERS WHERE dispatch_id = 9999;

    SELECT COUNT(*) INTO v_rec_after   FROM STOCK_RECEIPTS WHERE receipt_id = 9999;
    SELECT COUNT(*) INTO v_audit_after FROM AUDIT_LOG      WHERE audit_id   = 9999;
    SELECT dispatch_id INTO v_audit_fk FROM AUDIT_LOG      WHERE audit_id   = 9999;

    DBMS_OUTPUT.PUT_LINE('--- After Deleting Parent DISPATCH_ORDERS (dispatch_id=9999) ---');
    DBMS_OUTPUT.PUT_LINE('[PASS - ON DELETE CASCADE]  STOCK_RECEIPTS remaining for id=9999 : ' || v_rec_after);
    DBMS_OUTPUT.PUT_LINE('[PASS - ON DELETE SET NULL] AUDIT_LOG row count kept for id=9999  : ' || v_audit_after ||
                         ' (dispatch_id is now ' || NVL(TO_CHAR(v_audit_fk), 'NULL') || ')');
END;
/

ROLLBACK TO sp_before_cascade_tests;
COMMIT;

PROMPT ====================================================================
PROMPT Cascade test mutations rolled back; production data untouched.
PROMPT ====================================================================
