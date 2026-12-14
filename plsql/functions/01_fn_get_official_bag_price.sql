/* =============================================================================
   SCRIPT NAME: 01_fn_get_official_bag_price.sql
   STUDENT NAME: DUSHIMIMANA Emmanuel
   STUDENT ID:   20251SEN201
   GROUP:        Monday Grp I (mon)
   PROJECT NAME: cimerwaTrack (CIMERWA Cement Dealer Stock Reconciliation & Revenue Integrity System)
   INSTRUCTOR:   Eric Maniraguha
   COURSE:       INSY 8311 - Database Development with PL/SQL
   PHASE:        Phase V - PL/SQL Development (Lookup Function)
   =============================================================================
   PURPOSE:
   Lookup function returning the regulated 50 kg bag price for an ACTIVE dealer.
   Uses %TYPE anchoring so column size/precision changes never break code.
   ============================================================================= */

SET DEFINE OFF;

CREATE OR REPLACE FUNCTION fn_get_official_bag_price (
    p_dealer_id IN DEALER.dealer_id%TYPE
) RETURN DEALER.official_bag_price_rwf%TYPE
IS
    v_price          DEALER.official_bag_price_rwf%TYPE;
    v_status         DEALER.status%TYPE;
    e_inactive_dlr   EXCEPTION;
    e_missing_input  EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_inactive_dlr,  -20001);
    PRAGMA EXCEPTION_INIT(e_missing_input, -20002);
BEGIN
    IF p_dealer_id IS NULL OR TRIM(p_dealer_id) IS NULL THEN
        RAISE_APPLICATION_ERROR(-20002, 'Dealer ID cannot be null or empty.');
    END IF;

    SELECT official_bag_price_rwf, status
    INTO v_price, v_status
    FROM DEALER
    WHERE dealer_id = TRIM(p_dealer_id);

    IF v_status != 'ACTIVE' THEN
        RAISE_APPLICATION_ERROR(
            -20001,
            'Dealership ' || p_dealer_id || ' is currently ' || v_status || ' and cannot transact.'
        );
    END IF;

    RETURN v_price;

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20001, 'Dealership ID "' || p_dealer_id || '" not found in master register.');
    WHEN e_inactive_dlr THEN
        RAISE;
    WHEN e_missing_input THEN
        RAISE;
    WHEN OTHERS THEN
        RAISE_APPLICATION_ERROR(-20099, 'Unexpected lookup error in fn_get_official_bag_price: ' || SQLERRM);
END fn_get_official_bag_price;
/

SHOW ERRORS FUNCTION fn_get_official_bag_price;
