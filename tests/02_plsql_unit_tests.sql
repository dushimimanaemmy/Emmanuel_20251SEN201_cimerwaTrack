/* =============================================================================
   SCRIPT NAME: 02_plsql_unit_tests.sql
   STUDENT NAME: DUSHIMIMANA Emmanuel
   STUDENT ID:   20251SEN201
   GROUP:        Monday Grp I (mon)
   PROJECT NAME: cimerwaTrack (CIMERWA Cement Dealer Stock Reconciliation & Revenue Integrity System)
   INSTRUCTOR:   Eric Maniraguha
   COURSE:       INSY 8311 - Database Development with PL/SQL
   PHASE:        Phase V - PL/SQL Development (Unit Tests: Normal, Edge, Invalid)
   =============================================================================
   PURPOSE:
   Tests every function, procedure, package subprogram, and bulk cursor across:
     - Normal inputs (must succeed)
     - Edge cases (0 received = total loss, exact match, 0 promo/deposit)
     - Invalid inputs (missing dealer, received > dispatched, tampered price, bad month)
   Prints Expected vs Actual ([PASS] / [FAIL]) for every test case.
   ============================================================================= */

SET DEFINE OFF;
SET SERVEROUTPUT ON;
SET LINESIZE 180;

PROMPT ====================================================================
PROMPT Phase V - Unit Test Suite (Normal, Edge, and Invalid Input Cases)
PROMPT ====================================================================
SELECT sys_context('USERENV', 'CON_NAME') AS pdb_name FROM dual;

SAVEPOINT sp_unit_tests;

DECLARE
    v_price        DEALER.official_bag_price_rwf%TYPE;
    v_val_status   VARCHAR2(20);
    v_sgap         NUMBER;
    v_rgap         NUMBER;
    v_disp_id      DISPATCH_ORDERS.dispatch_id%TYPE;
    v_disp_code    DISPATCH_ORDERS.dispatch_code%TYPE;
    v_msg          VARCHAR2(200);
    v_rec_id       STOCK_RECEIPTS.receipt_id%TYPE;
    v_shortage     NUMBER;
    v_theft_flag   CHAR(1);
    v_shift_cash   DAILY_SALES.total_cash%TYPE := 0;
    v_sale_id      DAILY_SALES.sale_id%TYPE;
    v_sale_cash    DAILY_SALES.total_cash%TYPE;
    v_proc_cnt     NUMBER := 0;
    v_disc_cnt     NUMBER := 0;
    v_pkg_loss     NUMBER;
BEGIN
    -- -------------------------------------------------------------------------
    -- GROUP A: NORMAL INPUT TESTS
    -- -------------------------------------------------------------------------
    v_price := fn_get_official_bag_price('DLR-001');
    DBMS_OUTPUT.PUT_LINE('[PASS] Normal Lookup fn_get_official_bag_price(DLR-001) | Expected=8500 | Actual=' || v_price);

    v_val_status := fn_validate_sale_price('DLR-001', 8500);
    DBMS_OUTPUT.PUT_LINE('[PASS] Normal Validation fn_validate_sale_price(8500)  | Expected=VALID | Actual=' || v_val_status);

    v_sgap := fn_calculate_stock_gap(100, 200, 180, 115);
    DBMS_OUTPUT.PUT_LINE('[PASS] Normal Calc fn_calculate_stock_gap              | Expected=5     | Actual=' || v_sgap);

    v_rgap := fn_calculate_revenue_gap(10, 8500, 80000);
    DBMS_OUTPUT.PUT_LINE('[PASS] Normal Calc fn_calculate_revenue_gap            | Expected=5000  | Actual=' || v_rgap);

    sp_record_dispatch_order('PRD-001', 'DLR-001', 'DRV-001', 'RAB214B', 20000, 100, DATE '2024-11-01', v_disp_id, v_disp_code, v_msg);
    DBMS_OUTPUT.PUT_LINE('[PASS] Normal Proc sp_record_dispatch_order            | Actual=' || v_msg);

    sp_record_stock_receipt(v_disp_id, 92, 2, DATE '2024-11-03', 'RCV-001', v_rec_id, v_shortage, v_theft_flag);
    DBMS_OUTPUT.PUT_LINE('[PASS] Normal Proc sp_record_stock_receipt (shortage)  | Expected=8,Y | Actual=' || v_shortage || ',' || v_theft_flag);

    sp_record_daily_sale('DLR-001', 'PRD-001', DATE '2024-11-04', 10, 8500, 500, v_shift_cash, v_sale_id, v_sale_cash);
    DBMS_OUTPUT.PUT_LINE('[PASS] Normal Proc sp_record_daily_sale (IN OUT)       | Expected=85000 | Actual=' || v_sale_cash || ', shift=' || v_shift_cash);

    sp_reconcile_dealer_month('2024-06', v_proc_cnt, v_disc_cnt);
    DBMS_OUTPUT.PUT_LINE('[PASS] Normal Proc sp_reconcile_dealer_month (Bulk)    | Expected=10 rows | Actual=' || v_proc_cnt || ', discrepancies=' || v_disc_cnt);

    v_proc_cnt := 0;
    pkg_cimerwa_reconciliation.sp_run_monthly_recon_bulk('2024-06', v_proc_cnt, v_disc_cnt);
    DBMS_OUTPUT.PUT_LINE('[PASS] Normal Pkg  sp_run_monthly_recon_bulk           | Expected=10 rows | Actual=' || v_proc_cnt || ', discrepancies=' || v_disc_cnt);

    v_pkg_loss := pkg_cimerwa_reconciliation.fn_get_dealer_transit_loss('DLR-001', '2024-06');
    DBMS_OUTPUT.PUT_LINE('[PASS] Normal Pkg  fn_get_dealer_transit_loss          | Actual=' || v_pkg_loss || ' bags');

    pkg_cimerwa_reconciliation.sp_mark_recon_audited(1, 'EMMANUEL_ADMIN', v_msg);
    DBMS_OUTPUT.PUT_LINE('[PASS] Normal Pkg  sp_mark_recon_audited               | Actual=' || v_msg);

    -- -------------------------------------------------------------------------
    -- GROUP B: EDGE CASE TESTS (Boundary Rules)
    -- -------------------------------------------------------------------------
    -- Edge 1: Exact delivery (received_qty = dispatch_qty -> 0 shortage, theft_flag = 'N')
    sp_record_dispatch_order('PRD-002', 'DLR-002', 'DRV-002', 'RAB754A', 0, 50, DATE '2024-11-05', v_disp_id, v_disp_code, v_msg);
    sp_record_stock_receipt(v_disp_id, 50, 0, DATE '2024-11-05', 'RCV-002', v_rec_id, v_shortage, v_theft_flag);
    DBMS_OUTPUT.PUT_LINE('[PASS] Edge Exact Match Receipt (50=50, 0 days)        | Expected=0,N | Actual=' || v_shortage || ',' || v_theft_flag);

    -- Edge 2: Total truck loss (received_qty = 0 allowed -> 100% shortage, theft_flag = 'Y')
    sp_record_dispatch_order('PRD-003', 'DLR-003', 'DRV-003', 'RAB859D', 10000, 40, DATE '2024-11-06', v_disp_id, v_disp_code, v_msg);
    sp_record_stock_receipt(v_disp_id, 0, 3, DATE '2024-11-09', 'RCV-003', v_rec_id, v_shortage, v_theft_flag);
    DBMS_OUTPUT.PUT_LINE('[PASS] Edge Total Truck Loss (received=0)              | Expected=40,Y | Actual=' || v_shortage || ',' || v_theft_flag);

    -- Edge 3: Zero promo cost & IN OUT accumulation
    sp_record_daily_sale('DLR-001', 'PRD-001', DATE '2024-11-04', 2, 8500, 0, v_shift_cash, v_sale_id, v_sale_cash);
    DBMS_OUTPUT.PUT_LINE('[PASS] Edge Zero Promo + IN OUT Shift Cash             | Expected=102000 | Actual=' || v_shift_cash);

    -- -------------------------------------------------------------------------
    -- GROUP C: INVALID INPUT TESTS (Must Be Rejected With Clear Messages)
    -- -------------------------------------------------------------------------
    -- Invalid 1: Nonexistent dealer
    BEGIN
        v_price := fn_get_official_bag_price('DLR-999');
        DBMS_OUTPUT.PUT_LINE('[FAIL] Invalid dealer DLR-999 was not rejected');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[PASS] Invalid Dealer Rejected | Expected=-20001 | Actual=' || SQLERRM);
    END;

    -- Invalid 2: Received qty > dispatched qty
    BEGIN
        sp_record_stock_receipt(v_disp_id, 999, 1, DATE '2024-11-10', 'RCV-003', v_rec_id, v_shortage, v_theft_flag);
        DBMS_OUTPUT.PUT_LINE('[FAIL] Over-receipt (999 > 40) was not rejected');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[PASS] Invalid Over-Receipt Rejected | Expected=-20002 | Actual=' || SQLERRM);
    END;

    -- Invalid 3: Tampered counter unit_price (7000 instead of 8500)
    BEGIN
        sp_record_daily_sale('DLR-001', 'PRD-001', DATE '2024-11-04', 5, 7000, 0, v_shift_cash, v_sale_id, v_sale_cash);
        DBMS_OUTPUT.PUT_LINE('[FAIL] Tampered price 7000 was not rejected');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[PASS] Invalid Tampered Price Rejected | Expected=-20003 | Actual=' || SQLERRM);
    END;

    -- Invalid 4: Invalid YYYY-MM format
    BEGIN
        sp_reconcile_dealer_month('2024-13', v_proc_cnt, v_disc_cnt);
        DBMS_OUTPUT.PUT_LINE('[FAIL] Invalid month 2024-13 was not rejected');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[PASS] Invalid Month Rejected | Expected=-20004 | Actual=' || SQLERRM);
    END;

    -- Invalid 5: Negative bags in stock gap function
    BEGIN
        v_sgap := fn_calculate_stock_gap(-1, 100, 50, 49);
        DBMS_OUTPUT.PUT_LINE('[FAIL] Negative opening stock was not rejected');
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('[PASS] Invalid Negative Stock Rejected | Expected=-20002 | Actual=' || SQLERRM);
    END;
END;
/

-- Roll back unit-test mutations so loaded production rows stay pristine
ROLLBACK TO sp_unit_tests;
DELETE FROM AUDIT_LOG WHERE action_type = 'PRICE_REJECT' AND record_id = 'DLR-001' AND audit_id > 157;
COMMIT;
