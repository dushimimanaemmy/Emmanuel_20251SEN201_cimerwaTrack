/* =============================================================================
   SCRIPT NAME: 07_sp_record_daily_sale.sql
   STUDENT NAME: DUSHIMIMANA Emmanuel
   STUDENT ID:   20251SEN201
   GROUP:        Monday Grp I (mon)
   PROJECT NAME: cimerwaTrack (CIMERWA Cement Dealer Stock Reconciliation & Revenue Integrity System)
   INSTRUCTOR:   Eric Maniraguha
   COURSE:       INSY 8311 - Database Development with PL/SQL
   PHASE:        Phase V - PL/SQL Development (Stored Procedure 3 - IN OUT param)
   =============================================================================
   PURPOSE:
   Records a retail counter sale (DAILY_SALES) after validating unit_price
   against the dealership's official price via fn_validate_sale_price.
   Uses an IN OUT parameter (p_running_shift_cash) to accumulate cashier shift
   totals across calls. Logs rejected tampered prices via an autonomous block.
   ============================================================================= */

SET DEFINE OFF;

CREATE OR REPLACE PROCEDURE sp_record_daily_sale (
    p_dealer_id          IN     DAILY_SALES.dealer_id%TYPE,
    p_product_id         IN     DAILY_SALES.product_id%TYPE,
    p_sale_date          IN     DAILY_SALES.sale_date%TYPE,
    p_bags_sold          IN     DAILY_SALES.bags_sold%TYPE,
    p_unit_price         IN     DAILY_SALES.unit_price%TYPE,
    p_promotion_cost     IN     DAILY_SALES.promotion_cost%TYPE DEFAULT 0,
    p_running_shift_cash IN OUT DAILY_SALES.total_cash%TYPE,
    p_sale_id            OUT    DAILY_SALES.sale_id%TYPE,
    p_total_cash         OUT    DAILY_SALES.total_cash%TYPE
)
IS
    v_price_status   VARCHAR2(20);
    v_prod_exists    NUMBER;
    e_price_tamper   EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_price_tamper, -20003);

    PROCEDURE log_rejected_price_auto(p_msg VARCHAR2) IS
        PRAGMA AUTONOMOUS_TRANSACTION;
        v_aud_id AUDIT_LOG.audit_id%TYPE;
    BEGIN
        SELECT NVL(MAX(audit_id), 0) + 1 INTO v_aud_id FROM AUDIT_LOG;
        INSERT INTO AUDIT_LOG (
            audit_id, dispatch_id, username, action_type, old_value,
            new_value, operation, table_name, record_id
        ) VALUES (
            v_aud_id, NULL, USER, 'PRICE_REJECT',
            'attempted_price=' || TO_CHAR(p_unit_price),
            SUBSTR(p_msg, 1, 200),
            'INSERT', 'DAILY_SALES', p_dealer_id
        );
        COMMIT;
    EXCEPTION
        WHEN OTHERS THEN
            ROLLBACK;
    END log_rejected_price_auto;
BEGIN
    IF p_bags_sold IS NULL OR p_bags_sold <= 0 THEN
        RAISE_APPLICATION_ERROR(-20002, 'Bags sold must be greater than zero.');
    END IF;
    IF p_promotion_cost IS NULL OR p_promotion_cost < 0 THEN
        RAISE_APPLICATION_ERROR(-20002, 'Promotion cost cannot be negative.');
    END IF;

    -- Verify product exists
    SELECT COUNT(*) INTO v_prod_exists FROM CEMENT_PRODUCTS WHERE product_id = p_product_id;
    IF v_prod_exists = 0 THEN
        RAISE_APPLICATION_ERROR(-20001, 'Cement product "' || p_product_id || '" not found.');
    END IF;

    -- Validate counter price against DEALER.official_bag_price_rwf
    v_price_status := fn_validate_sale_price(p_dealer_id, p_unit_price);
    IF v_price_status != 'VALID' THEN
        log_rejected_price_auto('Rejected counter price (' || v_price_status || ') at dealer ' || p_dealer_id);
        RAISE_APPLICATION_ERROR(
            -20003,
            'Price integrity violation (' || v_price_status || '): counter price ' ||
            p_unit_price || ' RWF does not match official CIMERWA price.'
        );
    END IF;

    p_total_cash         := ROUND(p_bags_sold * p_unit_price, 2);
    p_running_shift_cash := NVL(p_running_shift_cash, 0) + p_total_cash;

    SELECT NVL(MAX(sale_id), 0) + 1 INTO p_sale_id FROM DAILY_SALES;

    INSERT INTO DAILY_SALES (
        sale_id, dealer_id, product_id, sale_date,
        bags_sold, unit_price, total_cash, promotion_cost
    ) VALUES (
        p_sale_id, p_dealer_id, p_product_id, NVL(p_sale_date, TRUNC(SYSDATE)),
        p_bags_sold, p_unit_price, p_total_cash, p_promotion_cost
    );

EXCEPTION
    WHEN e_price_tamper THEN
        RAISE;
    WHEN VALUE_ERROR THEN
        RAISE_APPLICATION_ERROR(-20002, 'Invalid numeric value in daily sale input.');
    WHEN OTHERS THEN
        IF SQLCODE BETWEEN -20099 AND -20000 THEN
            RAISE;
        END IF;
        RAISE_APPLICATION_ERROR(-20099, 'Error recording daily sale: ' || SQLERRM);
END sp_record_daily_sale;
/

SHOW ERRORS PROCEDURE sp_record_daily_sale;
