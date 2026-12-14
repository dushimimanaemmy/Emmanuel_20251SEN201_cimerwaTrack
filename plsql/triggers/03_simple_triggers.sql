/* =============================================================================
   SCRIPT NAME: 03_simple_triggers.sql
   STUDENT NAME: DUSHIMIMANA Emmanuel
   STUDENT ID:   20251SEN201
   GROUP:        Monday Grp I (mon)
   PROJECT NAME: cimerwaTrack (CIMERWA Cement Dealer Stock Reconciliation & Revenue Integrity System)
   INSTRUCTOR:   Eric Maniraguha
   COURSE:       INSY 8311 - Database Development with PL/SQL
   PHASE:        Phase VI - Advanced Programming and Auditing (Tasks 3 & 4)
   =============================================================================
   PURPOSE:
   Simple statement-level BEFORE INSERT OR UPDATE OR DELETE triggers protecting:
     1. DISPATCH_ORDERS (trg_restrict_dispatch_dml)
     2. STOCK_RECEIPTS  (trg_restrict_receipts_dml)
     3. DEALER          (trg_restrict_dealer_dml)
   Every attempt is logged (ALLOWED or DENIED) via sp_log_security_audit.
   ============================================================================= */

SET DEFINE OFF;

CREATE OR REPLACE TRIGGER trg_restrict_dispatch_dml
BEFORE INSERT OR UPDATE OR DELETE ON DISPATCH_ORDERS
DECLARE
    v_op       VARCHAR2(15);
    v_eff_date DATE := pkg_security_ctx.get_effective_date;
    v_status   VARCHAR2(150);
BEGIN
    v_op     := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
    v_status := fn_check_dml_restriction(v_eff_date);

    IF v_status != 'ALLOWED' THEN
        sp_log_security_audit(
            'DISPATCH_ORDERS', v_op, 'DENIED', v_eff_date,
            'Blocked ' || v_op || ' on DISPATCH_ORDERS: ' || v_status
        );
        RAISE_APPLICATION_ERROR(
            -20101,
            'Operation DENIED on DISPATCH_ORDERS (' || v_status || '). Employees cannot modify data on weekdays or public holidays.'
        );
    ELSE
        sp_log_security_audit(
            'DISPATCH_ORDERS', v_op, 'ALLOWED', v_eff_date,
            'Permitted ' || v_op || ' on DISPATCH_ORDERS on non-holiday weekend.'
        );
    END IF;
END trg_restrict_dispatch_dml;
/

CREATE OR REPLACE TRIGGER trg_restrict_receipts_dml
BEFORE INSERT OR UPDATE OR DELETE ON STOCK_RECEIPTS
DECLARE
    v_op       VARCHAR2(15);
    v_eff_date DATE := pkg_security_ctx.get_effective_date;
    v_status   VARCHAR2(150);
BEGIN
    v_op     := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
    v_status := fn_check_dml_restriction(v_eff_date);

    IF v_status != 'ALLOWED' THEN
        sp_log_security_audit(
            'STOCK_RECEIPTS', v_op, 'DENIED', v_eff_date,
            'Blocked ' || v_op || ' on STOCK_RECEIPTS: ' || v_status
        );
        RAISE_APPLICATION_ERROR(
            -20101,
            'Operation DENIED on STOCK_RECEIPTS (' || v_status || '). Employees cannot modify data on weekdays or public holidays.'
        );
    ELSE
        sp_log_security_audit(
            'STOCK_RECEIPTS', v_op, 'ALLOWED', v_eff_date,
            'Permitted ' || v_op || ' on STOCK_RECEIPTS on non-holiday weekend.'
        );
    END IF;
END trg_restrict_receipts_dml;
/

CREATE OR REPLACE TRIGGER trg_restrict_dealer_dml
BEFORE INSERT OR UPDATE OR DELETE ON DEALER
DECLARE
    v_op       VARCHAR2(15);
    v_eff_date DATE := pkg_security_ctx.get_effective_date;
    v_status   VARCHAR2(150);
BEGIN
    v_op     := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
    v_status := fn_check_dml_restriction(v_eff_date);

    IF v_status != 'ALLOWED' THEN
        sp_log_security_audit(
            'DEALER', v_op, 'DENIED', v_eff_date,
            'Blocked ' || v_op || ' on DEALER: ' || v_status
        );
        RAISE_APPLICATION_ERROR(
            -20101,
            'Operation DENIED on DEALER (' || v_status || '). Employees cannot modify data on weekdays or public holidays.'
        );
    ELSE
        sp_log_security_audit(
            'DEALER', v_op, 'ALLOWED', v_eff_date,
            'Permitted ' || v_op || ' on DEALER on non-holiday weekend.'
        );
    END IF;
END trg_restrict_dealer_dml;
/

SHOW ERRORS TRIGGER trg_restrict_dispatch_dml;
SHOW ERRORS TRIGGER trg_restrict_receipts_dml;
SHOW ERRORS TRIGGER trg_restrict_dealer_dml;
