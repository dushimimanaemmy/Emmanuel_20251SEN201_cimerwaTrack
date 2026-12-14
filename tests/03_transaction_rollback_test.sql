/* =============================================================================
   SCRIPT NAME: 03_transaction_rollback_test.sql
   STUDENT NAME: DUSHIMIMANA Emmanuel
   STUDENT ID:   20251SEN201
   PDB: MON_20251SEN201_EMMANUEL_CD_DB
   GROUP:        Monday Grp I (mon)
   PROJECT NAME: cimerwaTrack (CIMERWA Cement Dealer Stock Reconciliation & Revenue Integrity System)
   INSTRUCTOR:   Eric Maniraguha
   COURSE:       INSY 8311 - Database Development with PL/SQL
   PHASE:        Phase V - PL/SQL Development (Transaction Atomicity & Rollback Proof)
   =============================================================================
   PURPOSE:
   Proves that when a multi-step business transaction fails part-way:
     Step 1: sp_record_dispatch_order succeeds (inserts DISPATCH_ORDERS + AUDIT_LOG)
     Step 2: sp_record_stock_receipt fails intentionally (received_qty > dispatch_qty)
     Action: ROLLBACK TO sp_atomic_workflow
   Confirms final table counts match initial counts identically (0 partial rows).
   ============================================================================= */

SET DEFINE OFF;
SET SERVEROUTPUT ON;
SET LINESIZE 180;

PROMPT ====================================================================
PROMPT Phase V - Transaction Atomicity & Partial-Failure Rollback Proof
PROMPT ====================================================================
SELECT sys_context('USERENV', 'CON_NAME') AS pdb_name FROM dual;

DECLARE
    v_disp_before  NUMBER;
    v_rec_before   NUMBER;
    v_aud_before   NUMBER;
    v_disp_mid     NUMBER;
    v_disp_after   NUMBER;
    v_rec_after    NUMBER;
    v_aud_after    NUMBER;

    v_disp_id      DISPATCH_ORDERS.dispatch_id%TYPE;
    v_disp_code    DISPATCH_ORDERS.dispatch_code%TYPE;
    v_msg          VARCHAR2(200);
    v_rec_id       STOCK_RECEIPTS.receipt_id%TYPE;
    v_shortage     NUMBER;
    v_theft_flag   CHAR(1);
BEGIN
    SELECT COUNT(*) INTO v_disp_before FROM DISPATCH_ORDERS;
    SELECT COUNT(*) INTO v_rec_before  FROM STOCK_RECEIPTS;
    SELECT COUNT(*) INTO v_aud_before  FROM AUDIT_LOG;

    DBMS_OUTPUT.PUT_LINE('Initial counts -> DISPATCH_ORDERS=' || v_disp_before ||
                         ', STOCK_RECEIPTS=' || v_rec_before ||
                         ', AUDIT_LOG=' || v_aud_before);

    SAVEPOINT sp_atomic_workflow;

    -- Step 1: Succeeds inside uncommitted transaction
    sp_record_dispatch_order(
        'PRD-001', 'DLR-001', 'DRV-005', 'RAD109F', 18000, 120,
        DATE '2024-11-15', v_disp_id, v_disp_code, v_msg
    );
    SELECT COUNT(*) INTO v_disp_mid FROM DISPATCH_ORDERS;
    DBMS_OUTPUT.PUT_LINE('After Step 1 (before failure) -> DISPATCH_ORDERS=' || v_disp_mid);

    -- Step 2: Fails intentionally (receiving 500 bags when only 120 were dispatched)
    sp_record_stock_receipt(
        v_disp_id, 500, 2, DATE '2024-11-17', 'RCV-005',
        v_rec_id, v_shortage, v_theft_flag
    );

    COMMIT;
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('Step 2 failed as expected: ' || SQLERRM);
        ROLLBACK TO sp_atomic_workflow;

        SELECT COUNT(*) INTO v_disp_after FROM DISPATCH_ORDERS;
        SELECT COUNT(*) INTO v_rec_after  FROM STOCK_RECEIPTS;
        SELECT COUNT(*) INTO v_aud_after  FROM AUDIT_LOG;

        DBMS_OUTPUT.PUT_LINE('After ROLLBACK TO sp_atomic_workflow -> DISPATCH_ORDERS=' || v_disp_after ||
                             ', STOCK_RECEIPTS=' || v_rec_after ||
                             ', AUDIT_LOG=' || v_aud_after);

        IF v_disp_after = v_disp_before AND v_rec_after = v_rec_before AND v_aud_after = v_aud_before THEN
            DBMS_OUTPUT.PUT_LINE('[PASS] Atomic rollback verified: zero partial data remained.');
        ELSE
            DBMS_OUTPUT.PUT_LINE('[FAIL] Partial data remained after rollback!');
        END IF;
END;
/
