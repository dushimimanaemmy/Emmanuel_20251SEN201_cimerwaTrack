/* =============================================================================
   SCRIPT NAME: 04_fn_calculate_revenue_gap.sql
   STUDENT NAME: DUSHIMIMANA Emmanuel
   STUDENT ID:   20251SEN201
   GROUP:        Monday Grp I (mon)
   PROJECT NAME: cimerwaTrack (CIMERWA Cement Dealer Stock Reconciliation & Revenue Integrity System)
   INSTRUCTOR:   Eric Maniraguha
   COURSE:       INSY 8311 - Database Development with PL/SQL
   PHASE:        Phase V - PL/SQL Development (Calculation Function)
   =============================================================================
   PURPOSE:
   Calculates unbanked cash variance for monthly owner audit:
     revenue_gap = (total_sold * official_bag_price) - bank_deposit_amount
   Positive result indicates unbanked/missing cash; 0 indicates full bank deposit.
   ============================================================================= */

SET DEFINE OFF;

CREATE OR REPLACE FUNCTION fn_calculate_revenue_gap (
    p_total_sold          IN MONTHLY_RECONCILIATION.total_sold%TYPE,
    p_official_price      IN DEALER.official_bag_price_rwf%TYPE,
    p_bank_deposit_amount IN MONTHLY_RECONCILIATION.bank_deposit_amount%TYPE
) RETURN MONTHLY_RECONCILIATION.revenue_gap%TYPE
IS
    v_expected_cash MONTHLY_RECONCILIATION.revenue_gap%TYPE;
    v_revenue_gap   MONTHLY_RECONCILIATION.revenue_gap%TYPE;
    e_invalid_amt   EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_invalid_amt, -20002);
BEGIN
    IF p_total_sold IS NULL OR p_official_price IS NULL OR p_bank_deposit_amount IS NULL THEN
        RAISE_APPLICATION_ERROR(-20002, 'Sold bags, official price, and bank deposit are all required.');
    END IF;

    IF p_total_sold < 0 OR p_official_price <= 0 OR p_bank_deposit_amount < 0 THEN
        RAISE_APPLICATION_ERROR(-20002, 'Invalid negative quantity/deposit or non-positive bag price.');
    END IF;

    v_expected_cash := p_total_sold * p_official_price;
    v_revenue_gap   := v_expected_cash - p_bank_deposit_amount;

    RETURN ROUND(v_revenue_gap, 2);

EXCEPTION
    WHEN e_invalid_amt THEN
        RAISE;
    WHEN VALUE_ERROR THEN
        RAISE_APPLICATION_ERROR(-20002, 'Numeric overflow or invalid amount in fn_calculate_revenue_gap.');
    WHEN OTHERS THEN
        RAISE_APPLICATION_ERROR(-20099, 'Unexpected error in fn_calculate_revenue_gap: ' || SQLERRM);
END fn_calculate_revenue_gap;
/

SHOW ERRORS FUNCTION fn_calculate_revenue_gap;
