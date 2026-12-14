/* =============================================================================
   SCRIPT NAME: 09_pkg_cimerwa_reconciliation.sql
   STUDENT NAME: DUSHIMIMANA Emmanuel
   STUDENT ID:   20251SEN201
   GROUP:        Monday Grp I (mon)
   PROJECT NAME: cimerwaTrack (CIMERWA Cement Dealer Stock Reconciliation & Revenue Integrity System)
   INSTRUCTOR:   Eric Maniraguha
   COURSE:       INSY 8311 - Database Development with PL/SQL
   PHASE:        Phase V - PL/SQL Development (Package Spec & Body)
   =============================================================================
   PURPOSE:
   Groups cohesive monthly reconciliation, transit-loss lookup, and owner
   audit-signoff operations into pkg_cimerwa_reconciliation.
   - PUBLIC SPEC: Constants + 4 public subprograms
   - PRIVATE BODY ONLY: p_write_private_audit & fn_derive_recon_status (hidden
     from external callers so no user can forge audit statuses or raw logs)
   ============================================================================= */

SET DEFINE OFF;

CREATE OR REPLACE PACKAGE pkg_cimerwa_reconciliation AS

    -- Centralized constants (avoiding hardcoded values in business logic)
    c_bulk_limit         CONSTANT PLS_INTEGER := 100;
    c_status_balanced    CONSTANT MONTHLY_RECONCILIATION.recon_status%TYPE := 'BALANCED';
    c_status_discrepancy CONSTANT MONTHLY_RECONCILIATION.recon_status%TYPE := 'DISCREPANCY';
    c_status_audited     CONSTANT MONTHLY_RECONCILIATION.recon_status%TYPE := 'AUDITED';

    -- Public function: returns official regulated price for a dealer
    FUNCTION fn_get_dealer_official_price (
        p_dealer_id IN DEALER.dealer_id%TYPE
    ) RETURN DEALER.official_bag_price_rwf%TYPE;

    -- Public function: total transit shortage bags for a dealer in a given YYYY-MM
    FUNCTION fn_get_dealer_transit_loss (
        p_dealer_id   IN DEALER.dealer_id%TYPE,
        p_recon_month IN MONTHLY_RECONCILIATION.recon_month%TYPE
    ) RETURN NUMBER;

    -- Public procedure: bulk reconciles all active dealers for a month
    PROCEDURE sp_run_monthly_recon_bulk (
        p_recon_month       IN     MONTHLY_RECONCILIATION.recon_month%TYPE,
        p_processed_count   IN OUT NUMBER,
        p_discrepancy_count OUT    NUMBER
    );

    -- Public procedure: marks a reconciliation statement AUDITED after owner review
    PROCEDURE sp_mark_recon_audited (
        p_recon_id   IN  MONTHLY_RECONCILIATION.recon_id%TYPE,
        p_auditor    IN  AUDIT_LOG.username%TYPE,
        p_result_msg OUT VARCHAR2
    );

END pkg_cimerwa_reconciliation;
/

CREATE OR REPLACE PACKAGE BODY pkg_cimerwa_reconciliation AS

    -- =========================================================================
    -- PRIVATE HELPER 1 (Hidden from Package Spec): Derives status label
    -- =========================================================================
    FUNCTION fn_derive_recon_status (
        p_stock_gap   IN MONTHLY_RECONCILIATION.stock_gap%TYPE,
        p_revenue_gap IN MONTHLY_RECONCILIATION.revenue_gap%TYPE
    ) RETURN MONTHLY_RECONCILIATION.recon_status%TYPE
    IS
    BEGIN
        IF NVL(p_stock_gap, 0) != 0 OR NVL(p_revenue_gap, 0) != 0 THEN
            RETURN c_status_discrepancy;
        ELSE
            RETURN c_status_balanced;
        END IF;
    END fn_derive_recon_status;

    -- =========================================================================
    -- PRIVATE HELPER 2 (Hidden from Package Spec): Writes tamper-proof log
    -- =========================================================================
    PROCEDURE p_write_private_audit (
        p_action_type IN AUDIT_LOG.action_type%TYPE,
        p_old_value   IN AUDIT_LOG.old_value%TYPE,
        p_new_value   IN AUDIT_LOG.new_value%TYPE,
        p_operation   IN AUDIT_LOG.operation%TYPE,
        p_table_name  IN AUDIT_LOG.table_name%TYPE,
        p_record_id   IN AUDIT_LOG.record_id%TYPE
    )
    IS
        v_audit_id AUDIT_LOG.audit_id%TYPE;
    BEGIN
        SELECT NVL(MAX(audit_id), 0) + 1 INTO v_audit_id FROM AUDIT_LOG;

        INSERT INTO AUDIT_LOG (
            audit_id, dispatch_id, username, action_type, old_value,
            new_value, operation, table_name, record_id
        ) VALUES (
            v_audit_id, NULL, USER, p_action_type, p_old_value,
            p_new_value, p_operation, p_table_name, p_record_id
        );
    END p_write_private_audit;

    -- =========================================================================
    -- PUBLIC FUNCTION 1: Delegate lookup to fn_get_official_bag_price
    -- =========================================================================
    FUNCTION fn_get_dealer_official_price (
        p_dealer_id IN DEALER.dealer_id%TYPE
    ) RETURN DEALER.official_bag_price_rwf%TYPE
    IS
    BEGIN
        RETURN fn_get_official_bag_price(p_dealer_id);
    END fn_get_dealer_official_price;

    -- =========================================================================
    -- PUBLIC FUNCTION 2: Total transit shortage bags for dealer + month
    -- =========================================================================
    FUNCTION fn_get_dealer_transit_loss (
        p_dealer_id   IN DEALER.dealer_id%TYPE,
        p_recon_month IN MONTHLY_RECONCILIATION.recon_month%TYPE
    ) RETURN NUMBER
    IS
        v_loss NUMBER := 0;
        e_bad_month EXCEPTION;
        PRAGMA EXCEPTION_INIT(e_bad_month, -20004);
    BEGIN
        IF p_recon_month IS NULL OR NOT REGEXP_LIKE(p_recon_month, '^\d{4}-(0[1-9]|1[0-2])$') THEN
            RAISE_APPLICATION_ERROR(-20004, 'Month must be YYYY-MM.');
        END IF;

        SELECT NVL(SUM(d.dispatch_qty - r.received_qty), 0)
        INTO v_loss
        FROM DISPATCH_ORDERS d
        JOIN STOCK_RECEIPTS r ON r.dispatch_id = d.dispatch_id
        WHERE d.dealer_id = p_dealer_id
          AND TO_CHAR(d.dispatch_date, 'YYYY-MM') = p_recon_month;

        RETURN v_loss;
    EXCEPTION
        WHEN e_bad_month THEN RAISE;
        WHEN OTHERS THEN
            RAISE_APPLICATION_ERROR(-20099, 'Error computing transit loss: ' || SQLERRM);
    END fn_get_dealer_transit_loss;

    -- =========================================================================
    -- PUBLIC PROCEDURE 1: Bulk Monthly Reconciliation (Cursor + BULK COLLECT + FORALL)
    -- =========================================================================
    PROCEDURE sp_run_monthly_recon_bulk (
        p_recon_month       IN     MONTHLY_RECONCILIATION.recon_month%TYPE,
        p_processed_count   IN OUT NUMBER,
        p_discrepancy_count OUT    NUMBER
    )
    IS
        CURSOR c_recon_batch IS
            SELECT m.recon_id,
                   m.opening_stock,
                   NVL(rec.tot_rec, 0)  AS tot_rec,
                   NVL(sal.tot_sold, 0) AS tot_sold,
                   m.physical_floor_count,
                   m.bank_deposit_amount,
                   d.official_bag_price_rwf
            FROM MONTHLY_RECONCILIATION m
            JOIN DEALER d ON d.dealer_id = m.dealer_id
            LEFT JOIN (
                SELECT dp.dealer_id, SUM(sr.received_qty) AS tot_rec
                FROM DISPATCH_ORDERS dp
                JOIN STOCK_RECEIPTS sr ON sr.dispatch_id = dp.dispatch_id
                WHERE TO_CHAR(dp.dispatch_date, 'YYYY-MM') = p_recon_month
                GROUP BY dp.dealer_id
            ) rec ON rec.dealer_id = m.dealer_id
            LEFT JOIN (
                SELECT ds.dealer_id, SUM(ds.bags_sold) AS tot_sold
                FROM DAILY_SALES ds
                WHERE TO_CHAR(ds.sale_date, 'YYYY-MM') = p_recon_month
                GROUP BY ds.dealer_id
            ) sal ON sal.dealer_id = m.dealer_id
            WHERE m.recon_month = p_recon_month
              AND d.status = 'ACTIVE';

        TYPE t_row_tab IS TABLE OF c_recon_batch%ROWTYPE;
        TYPE t_id_tab  IS TABLE OF MONTHLY_RECONCILIATION.recon_id%TYPE INDEX BY PLS_INTEGER;
        TYPE t_num_tab IS TABLE OF NUMBER INDEX BY PLS_INTEGER;
        TYPE t_st_tab  IS TABLE OF MONTHLY_RECONCILIATION.recon_status%TYPE INDEX BY PLS_INTEGER;

        v_rows     t_row_tab;
        v_ids      t_id_tab;
        v_stk_gaps t_num_tab;
        v_rev_gaps t_num_tab;
        v_statuses t_st_tab;

        e_bad_month EXCEPTION;
        PRAGMA EXCEPTION_INIT(e_bad_month, -20004);
    BEGIN
        IF p_recon_month IS NULL OR NOT REGEXP_LIKE(p_recon_month, '^\d{4}-(0[1-9]|1[0-2])$') THEN
            RAISE_APPLICATION_ERROR(-20004, 'Reconciliation month must be YYYY-MM.');
        END IF;

        p_processed_count   := NVL(p_processed_count, 0);
        p_discrepancy_count := 0;

        OPEN c_recon_batch;
        LOOP
            FETCH c_recon_batch BULK COLLECT INTO v_rows LIMIT c_bulk_limit;
            EXIT WHEN v_rows.COUNT = 0;

            v_ids.DELETE;
            v_stk_gaps.DELETE;
            v_rev_gaps.DELETE;
            v_statuses.DELETE;

            FOR i IN 1 .. v_rows.COUNT LOOP
                v_ids(i)      := v_rows(i).recon_id;
                v_stk_gaps(i) := fn_calculate_stock_gap(
                                     v_rows(i).opening_stock,
                                     v_rows(i).tot_rec,
                                     v_rows(i).tot_sold,
                                     v_rows(i).physical_floor_count
                                 );
                v_rev_gaps(i) := fn_calculate_revenue_gap(
                                     v_rows(i).tot_sold,
                                     v_rows(i).official_bag_price_rwf,
                                     v_rows(i).bank_deposit_amount
                                 );
                -- Calls private hidden helper function
                v_statuses(i) := fn_derive_recon_status(v_stk_gaps(i), v_rev_gaps(i));

                IF v_statuses(i) = c_status_discrepancy THEN
                    p_discrepancy_count := p_discrepancy_count + 1;
                END IF;
                p_processed_count := p_processed_count + 1;
            END LOOP;

            FORALL i IN 1 .. v_ids.COUNT
                UPDATE MONTHLY_RECONCILIATION
                SET stock_gap    = v_stk_gaps(i),
                    revenue_gap  = v_rev_gaps(i),
                    recon_status = v_statuses(i)
                WHERE recon_id = v_ids(i);
        END LOOP;
        CLOSE c_recon_batch;

        -- Calls private hidden audit procedure
        p_write_private_audit(
            'RECON_BULK_RUN', NULL,
            'Month=' || p_recon_month || ', processed=' || p_processed_count || ', discrepancies=' || p_discrepancy_count,
            'UPDATE', 'MONTHLY_RECONCILIATION', p_recon_month
        );

    EXCEPTION
        WHEN e_bad_month THEN
            IF c_recon_batch%ISOPEN THEN CLOSE c_recon_batch; END IF;
            RAISE;
        WHEN OTHERS THEN
            IF c_recon_batch%ISOPEN THEN CLOSE c_recon_batch; END IF;
            RAISE_APPLICATION_ERROR(-20099, 'Package bulk recon error: ' || SQLERRM);
    END sp_run_monthly_recon_bulk;

    -- =========================================================================
    -- PUBLIC PROCEDURE 2: Owner Audit Sign-Off
    -- =========================================================================
    PROCEDURE sp_mark_recon_audited (
        p_recon_id   IN  MONTHLY_RECONCILIATION.recon_id%TYPE,
        p_auditor    IN  AUDIT_LOG.username%TYPE,
        p_result_msg OUT VARCHAR2
    )
    IS
        v_old_status MONTHLY_RECONCILIATION.recon_status%TYPE;
    BEGIN
        SELECT recon_status INTO v_old_status
        FROM MONTHLY_RECONCILIATION
        WHERE recon_id = p_recon_id;

        UPDATE MONTHLY_RECONCILIATION
        SET recon_status = c_status_audited
        WHERE recon_id = p_recon_id;

        p_write_private_audit(
            'RECON_AUDIT_SIGNOFF',
            'status=' || v_old_status,
            'status=' || c_status_audited || ' by ' || NVL(p_auditor, USER),
            'UPDATE',
            'MONTHLY_RECONCILIATION',
            TO_CHAR(p_recon_id)
        );

        p_result_msg := 'Reconciliation #' || p_recon_id || ' signed off as AUDITED.';

    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20001, 'Reconciliation ID ' || p_recon_id || ' not found.');
        WHEN OTHERS THEN
            RAISE_APPLICATION_ERROR(-20099, 'Error signing off reconciliation: ' || SQLERRM);
    END sp_mark_recon_audited;

END pkg_cimerwa_reconciliation;
/

SHOW ERRORS PACKAGE pkg_cimerwa_reconciliation;
SHOW ERRORS PACKAGE BODY pkg_cimerwa_reconciliation;
