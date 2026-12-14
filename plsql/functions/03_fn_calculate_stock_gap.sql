/* =============================================================================
   SCRIPT NAME: 03_fn_calculate_stock_gap.sql
   STUDENT NAME: DUSHIMIMANA Emmanuel
   STUDENT ID:   20251SEN201
   GROUP:        Monday Grp I (mon)
   PROJECT NAME: cimerwaTrack (CIMERWA Cement Dealer Stock Reconciliation & Revenue Integrity System)
   INSTRUCTOR:   Eric Maniraguha
   COURSE:       INSY 8311 - Database Development with PL/SQL
   PHASE:        Phase V - PL/SQL Development (Calculation Function)
   =============================================================================
   PURPOSE:
   Calculates physical cement bag discrepancy for monthly audit:
     stock_gap = (opening_stock + total_received) - (total_sold + physical_floor_count)
   Positive result indicates unaccounted missing bags; 0 indicates balanced stock.
   ============================================================================= */

SET DEFINE OFF;

CREATE OR REPLACE FUNCTION fn_calculate_stock_gap (
    p_opening_stock        IN MONTHLY_RECONCILIATION.opening_stock%TYPE,
    p_total_received       IN MONTHLY_RECONCILIATION.total_received%TYPE,
    p_total_sold           IN MONTHLY_RECONCILIATION.total_sold%TYPE,
    p_physical_floor_count IN MONTHLY_RECONCILIATION.physical_floor_count%TYPE
) RETURN MONTHLY_RECONCILIATION.stock_gap%TYPE
IS
    v_expected_closing MONTHLY_RECONCILIATION.stock_gap%TYPE;
    v_stock_gap        MONTHLY_RECONCILIATION.stock_gap%TYPE;
    e_negative_qty     EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_negative_qty, -20002);
BEGIN
    IF p_opening_stock IS NULL OR p_total_received IS NULL
       OR p_total_sold IS NULL OR p_physical_floor_count IS NULL THEN
        RAISE_APPLICATION_ERROR(-20002, 'All stock reconciliation quantities are required.');
    END IF;

    IF p_opening_stock < 0 OR p_total_received < 0
       OR p_total_sold < 0 OR p_physical_floor_count < 0 THEN
        RAISE_APPLICATION_ERROR(-20002, 'Stock quantities cannot be negative.');
    END IF;

    v_expected_closing := p_opening_stock + p_total_received - p_total_sold;
    v_stock_gap        := v_expected_closing - p_physical_floor_count;

    RETURN v_stock_gap;

EXCEPTION
    WHEN e_negative_qty THEN
        RAISE;
    WHEN VALUE_ERROR THEN
        RAISE_APPLICATION_ERROR(-20002, 'Numeric overflow or invalid quantity in fn_calculate_stock_gap.');
    WHEN OTHERS THEN
        RAISE_APPLICATION_ERROR(-20099, 'Unexpected error in fn_calculate_stock_gap: ' || SQLERRM);
END fn_calculate_stock_gap;
/

SHOW ERRORS FUNCTION fn_calculate_stock_gap;
