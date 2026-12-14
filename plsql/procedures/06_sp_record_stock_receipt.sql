/* =============================================================================
   SCRIPT NAME: 06_sp_record_stock_receipt.sql
   STUDENT NAME: DUSHIMIMANA Emmanuel
   STUDENT ID:   20251SEN201
   GROUP:        Monday Grp I (mon)
   PROJECT NAME: cimerwaTrack (CIMERWA Cement Dealer Stock Reconciliation & Revenue Integrity System)
   INSTRUCTOR:   Eric Maniraguha
   COURSE:       INSY 8311 - Database Development with PL/SQL
   PHASE:        Phase V - PL/SQL Development (Stored Procedure 2)
   =============================================================================
   PURPOSE:
   Records storefront offloading count (STOCK_RECEIPTS). Enforces business rule
   received_qty <= dispatch_qty (0 allowed for total loss; > dispatch rejected).
   Automatically flags theft_flag = 'Y' when received_qty < dispatch_qty and
   writes a THEFT_ALERT into AUDIT_LOG.
   ============================================================================= */

SET DEFINE OFF;

CREATE OR REPLACE PROCEDURE sp_record_stock_receipt (
    p_dispatch_id   IN  STOCK_RECEIPTS.dispatch_id%TYPE,
    p_received_qty  IN  STOCK_RECEIPTS.received_qty%TYPE,
    p_delivery_days IN  STOCK_RECEIPTS.delivery_days%TYPE,
    p_received_date IN  STOCK_RECEIPTS.received_date%TYPE,
    p_receiver_id   IN  STOCK_RECEIPTS.receiver_id%TYPE,
    p_receipt_id    OUT STOCK_RECEIPTS.receipt_id%TYPE,
    p_shortage_bags OUT DISPATCH_ORDERS.dispatch_qty%TYPE,
    p_theft_flag    OUT STOCK_RECEIPTS.theft_flag%TYPE
)
IS
    v_disp_rec      DISPATCH_ORDERS%ROWTYPE;
    v_next_audit_id AUDIT_LOG.audit_id%TYPE;
    e_bad_receipt   EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_bad_receipt, -20002);
BEGIN
    IF p_received_qty IS NULL OR p_received_qty < 0 THEN
        RAISE_APPLICATION_ERROR(-20002, 'Received quantity cannot be negative.');
    END IF;
    IF p_delivery_days IS NULL OR p_delivery_days < 0 THEN
        RAISE_APPLICATION_ERROR(-20002, 'Delivery days cannot be negative.');
    END IF;
    IF p_receiver_id IS NULL THEN
        RAISE_APPLICATION_ERROR(-20002, 'Receiver ID is required.');
    END IF;

    -- Fetch parent dispatch record using %ROWTYPE
    SELECT * INTO v_disp_rec
    FROM DISPATCH_ORDERS
    WHERE dispatch_id = p_dispatch_id;

    -- Cannot receive more bags than dispatched
    IF p_received_qty > v_disp_rec.dispatch_qty THEN
        RAISE_APPLICATION_ERROR(
            -20002,
            'Received quantity (' || p_received_qty || ') exceeds dispatched quantity (' || v_disp_rec.dispatch_qty || ').'
        );
    END IF;

    p_shortage_bags := v_disp_rec.dispatch_qty - p_received_qty;
    IF p_shortage_bags > 0 THEN
        p_theft_flag := 'Y';
    ELSE
        p_theft_flag := 'N';
    END IF;

    SELECT NVL(MAX(receipt_id), 0) + 1 INTO p_receipt_id FROM STOCK_RECEIPTS;

    INSERT INTO STOCK_RECEIPTS (
        receipt_id, dispatch_id, received_qty, delivery_days,
        received_date, receiver_id, theft_flag
    ) VALUES (
        p_receipt_id, p_dispatch_id, p_received_qty, p_delivery_days,
        NVL(p_received_date, TRUNC(SYSDATE)), p_receiver_id, p_theft_flag
    );

    IF p_theft_flag = 'Y' THEN
        SELECT NVL(MAX(audit_id), 0) + 1 INTO v_next_audit_id FROM AUDIT_LOG;

        INSERT INTO AUDIT_LOG (
            audit_id, dispatch_id, username, action_type, old_value,
            new_value, operation, table_name, record_id
        ) VALUES (
            v_next_audit_id, p_dispatch_id, USER, 'THEFT_ALERT',
            'dispatched=' || v_disp_rec.dispatch_qty,
            'received=' || p_received_qty || ' (shortage=' || p_shortage_bags || ' bags)',
            'INSERT', 'STOCK_RECEIPTS', TO_CHAR(p_receipt_id)
        );
    END IF;

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20001, 'Parent dispatch order ID ' || p_dispatch_id || ' does not exist.');
    WHEN e_bad_receipt THEN
        RAISE;
    WHEN OTHERS THEN
        IF SQLCODE BETWEEN -20099 AND -20000 THEN
            RAISE;
        END IF;
        RAISE_APPLICATION_ERROR(-20099, 'Error recording stock receipt: ' || SQLERRM);
END sp_record_stock_receipt;
/

SHOW ERRORS PROCEDURE sp_record_stock_receipt;
