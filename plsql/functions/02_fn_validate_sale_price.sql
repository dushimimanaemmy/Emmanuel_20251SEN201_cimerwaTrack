/* =============================================================================
   SCRIPT NAME: 02_fn_validate_sale_price.sql
   STUDENT NAME: DUSHIMIMANA Emmanuel
   STUDENT ID:   20251SEN201
   GROUP:        Monday Grp I (mon)
   PROJECT NAME: cimerwaTrack (CIMERWA Cement Dealer Stock Reconciliation & Revenue Integrity System)
   INSTRUCTOR:   Eric Maniraguha
   COURSE:       INSY 8311 - Database Development with PL/SQL
   PHASE:        Phase V - PL/SQL Development (Validation Function)
   =============================================================================
   PURPOSE:
   Validation function comparing a proposed counter unit_price against the
   dealership's regulated official bag price (never hardcoded).
   Returns: 'VALID', 'PRICE_TOO_LOW', or 'PRICE_TOO_HIGH'.
   ============================================================================= */

SET DEFINE OFF;

CREATE OR REPLACE FUNCTION fn_validate_sale_price (
    p_dealer_id  IN DEALER.dealer_id%TYPE,
    p_unit_price IN DAILY_SALES.unit_price%TYPE
) RETURN VARCHAR2
IS
    v_official_price DEALER.official_bag_price_rwf%TYPE;
    e_invalid_price  EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_invalid_price, -20002);
BEGIN
    IF p_unit_price IS NULL OR p_unit_price <= 0 THEN
        RAISE_APPLICATION_ERROR(-20002, 'Unit price must be greater than zero.');
    END IF;

    v_official_price := fn_get_official_bag_price(p_dealer_id);

    IF p_unit_price = v_official_price THEN
        RETURN 'VALID';
    ELSIF p_unit_price < v_official_price THEN
        RETURN 'PRICE_TOO_LOW';
    ELSE
        RETURN 'PRICE_TOO_HIGH';
    END IF;

EXCEPTION
    WHEN e_invalid_price THEN
        RAISE;
    WHEN VALUE_ERROR THEN
        RAISE_APPLICATION_ERROR(-20002, 'Invalid numeric price value supplied.');
    WHEN OTHERS THEN
        IF SQLCODE BETWEEN -20099 AND -20000 THEN
            RAISE;
        END IF;
        RAISE_APPLICATION_ERROR(-20099, 'Unexpected validation error in fn_validate_sale_price: ' || SQLERRM);
END fn_validate_sale_price;
/

SHOW ERRORS FUNCTION fn_validate_sale_price;
