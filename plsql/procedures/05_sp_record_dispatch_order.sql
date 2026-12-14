/* =============================================================================
   SCRIPT NAME: 05_sp_record_dispatch_order.sql
   STUDENT NAME: DUSHIMIMANA Emmanuel
   STUDENT ID:   20251SEN201
   GROUP:        Monday Grp I (mon)
   PROJECT NAME: cimerwaTrack (CIMERWA Cement Dealer Stock Reconciliation & Revenue Integrity System)
   INSTRUCTOR:   Eric Maniraguha
   COURSE:       INSY 8311 - Database Development with PL/SQL
   PHASE:        Phase V - PL/SQL Development (Stored Procedure 1)
   =============================================================================
   PURPOSE:
   Records a factory warehouse cement shipment (DISPATCH_ORDERS) and logs
   an initial custody trail entry (AUDIT_LOG).
   Parameters: IN (shipment details), OUT (generated dispatch_id, code, message).
   Transaction control: Caller commits or rolls back (no internal COMMIT).
   ============================================================================= */

SET DEFINE OFF;

CREATE OR REPLACE PROCEDURE sp_record_dispatch_order (
    p_product_id     IN  DISPATCH_ORDERS.product_id%TYPE,
    p_dealer_id      IN  DISPATCH_ORDERS.dealer_id%TYPE,
    p_driver_id      IN  DISPATCH_ORDERS.driver_id%TYPE,
    p_truck_plate    IN  DISPATCH_ORDERS.truck_plate%TYPE,
    p_transport_cost IN  DISPATCH_ORDERS.transport_cost%TYPE,
    p_dispatch_qty   IN  DISPATCH_ORDERS.dispatch_qty%TYPE,
    p_dispatch_date  IN  DISPATCH_ORDERS.dispatch_date%TYPE,
    p_dispatch_id    OUT DISPATCH_ORDERS.dispatch_id%TYPE,
    p_dispatch_code  OUT DISPATCH_ORDERS.dispatch_code%TYPE,
    p_status_msg     OUT VARCHAR2
)
IS
    v_dummy_price   DEALER.official_bag_price_rwf%TYPE;
    v_prod_exists   NUMBER;
    v_next_audit_id AUDIT_LOG.audit_id%TYPE;
    e_bad_qty       EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_bad_qty, -20002);
BEGIN
    IF p_dispatch_qty IS NULL OR p_dispatch_qty <= 0 THEN
        RAISE_APPLICATION_ERROR(-20002, 'Dispatch quantity must be greater than 0 bags.');
    END IF;
    IF p_transport_cost IS NULL OR p_transport_cost < 0 THEN
        RAISE_APPLICATION_ERROR(-20002, 'Transport cost cannot be negative.');
    END IF;
    IF p_driver_id IS NULL OR p_truck_plate IS NULL THEN
        RAISE_APPLICATION_ERROR(-20002, 'Driver ID and truck plate are required.');
    END IF;

    -- Verify dealer exists & is ACTIVE (reuses lookup function)
    v_dummy_price := fn_get_official_bag_price(p_dealer_id);

    -- Verify cement product exists
    SELECT COUNT(*) INTO v_prod_exists
    FROM CEMENT_PRODUCTS
    WHERE product_id = p_product_id;

    IF v_prod_exists = 0 THEN
        RAISE NO_DATA_FOUND;
    END IF;

    SELECT NVL(MAX(dispatch_id), 0) + 1 INTO p_dispatch_id FROM DISPATCH_ORDERS;
    p_dispatch_code := 'DSP-' || TO_CHAR(NVL(p_dispatch_date, SYSDATE), 'YYYY') || '-' || LPAD(p_dispatch_id, 4, '0');

    INSERT INTO DISPATCH_ORDERS (
        dispatch_id, product_id, dealer_id, driver_id, dispatch_code,
        truck_plate, transport_cost, dispatch_qty, dispatch_date
    ) VALUES (
        p_dispatch_id, p_product_id, p_dealer_id, p_driver_id, p_dispatch_code,
        p_truck_plate, p_transport_cost, p_dispatch_qty, NVL(p_dispatch_date, TRUNC(SYSDATE))
    );

    SELECT NVL(MAX(audit_id), 0) + 1 INTO v_next_audit_id FROM AUDIT_LOG;

    INSERT INTO AUDIT_LOG (
        audit_id, dispatch_id, username, action_type, old_value,
        new_value, operation, table_name, record_id
    ) VALUES (
        v_next_audit_id, p_dispatch_id, USER, 'DISPATCH_CREATED', NULL,
        p_dispatch_code || ' qty=' || p_dispatch_qty || ' bags',
        'INSERT', 'DISPATCH_ORDERS', TO_CHAR(p_dispatch_id)
    );

    p_status_msg := 'Dispatch ' || p_dispatch_code || ' recorded (' || p_dispatch_qty || ' bags).';

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20001, 'Cement product "' || p_product_id || '" not found.');
    WHEN DUP_VAL_ON_INDEX THEN
        RAISE_APPLICATION_ERROR(-20005, 'Duplicate dispatch ID or waybill code encountered.');
    WHEN e_bad_qty THEN
        RAISE;
    WHEN OTHERS THEN
        IF SQLCODE BETWEEN -20099 AND -20000 THEN
            RAISE;
        END IF;
        RAISE_APPLICATION_ERROR(-20099, 'Error recording dispatch order: ' || SQLERRM);
END sp_record_dispatch_order;
/

SHOW ERRORS PROCEDURE sp_record_dispatch_order;
