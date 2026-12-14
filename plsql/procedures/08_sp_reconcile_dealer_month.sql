/* =============================================================================
   SCRIPT NAME: 08_sp_reconcile_dealer_month.sql
   STUDENT NAME: DUSHIMIMANA Emmanuel
   STUDENT ID:   20251SEN201
   GROUP:        Monday Grp I (mon)
   PROJECT NAME: cimerwaTrack (CIMERWA Cement Dealer Stock Reconciliation & Revenue Integrity System)
   INSTRUCTOR:   Eric Maniraguha
   COURSE:       INSY 8311 - Database Development with PL/SQL
   PHASE:        Phase V - PL/SQL Development (Stored Procedure 4 - Explicit Cursor + BULK COLLECT + FORALL)
   =============================================================================
   PURPOSE:
   Batch-reconciles all ACTIVE dealerships for a target month (YYYY-MM) using:
     - An EXPLICIT CURSOR (c_dealer_month_activity)
     - BULK COLLECT with LIMIT 100 into a nested table collection
     - FORALL bulk DML updating MONTHLY_RECONCILIATION gaps & status
   Parameters: IN (p_recon_month), IN OUT (p_processed_count), OUT (p_discrepancy_count).
   ============================================================================= */

SET DEFINE OFF;

CREATE OR REPLACE PROCEDURE sp_reconcile_dealer_month (
    p_recon_month       IN     MONTHLY_RECONCILIATION.recon_month%TYPE,
    p_processed_count   IN OUT NUMBER,
    p_discrepancy_count OUT    NUMBER
)
IS
    c_bulk_limit CONSTANT PLS_INTEGER := 100;

    CURSOR c_dealer_month_activity IS
        SELECT m.recon_id,
               m.dealer_id,
               d.official_bag_price_rwf,
               m.opening_stock,
               NVL(rec.tot_rec, 0)         AS calc_received,
               NVL(sal.tot_sold, 0)        AS calc_sold,
               m.physical_floor_count,
               m.bank_deposit_amount
        FROM MONTHLY_RECONCILIATION m
        JOIN DEALER d
          ON d.dealer_id = m.dealer_id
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

    TYPE t_recon_row IS RECORD (
        recon_id        MONTHLY_RECONCILIATION.recon_id%TYPE,
        dealer_id       MONTHLY_RECONCILIATION.dealer_id%TYPE,
        official_price  DEALER.official_bag_price_rwf%TYPE,
        opening_stock   MONTHLY_RECONCILIATION.opening_stock%TYPE,
        calc_received   MONTHLY_RECONCILIATION.total_received%TYPE,
        calc_sold       MONTHLY_RECONCILIATION.total_sold%TYPE,
        phys_count      MONTHLY_RECONCILIATION.physical_floor_count%TYPE,
        bank_deposit    MONTHLY_RECONCILIATION.bank_deposit_amount%TYPE
    );
    TYPE t_recon_tab       IS TABLE OF t_recon_row;
    TYPE t_id_tab          IS TABLE OF MONTHLY_RECONCILIATION.recon_id%TYPE INDEX BY PLS_INTEGER;
    TYPE t_qty_tab         IS TABLE OF MONTHLY_RECONCILIATION.total_received%TYPE INDEX BY PLS_INTEGER;
    TYPE t_gap_tab         IS TABLE OF MONTHLY_RECONCILIATION.revenue_gap%TYPE INDEX BY PLS_INTEGER;
    TYPE t_sgap_tab        IS TABLE OF MONTHLY_RECONCILIATION.stock_gap%TYPE INDEX BY PLS_INTEGER;
    TYPE t_status_tab      IS TABLE OF MONTHLY_RECONCILIATION.recon_status%TYPE INDEX BY PLS_INTEGER;

    v_batch      t_recon_tab;
    v_ids        t_id_tab;
    v_recs       t_qty_tab;
    v_solds      t_qty_tab;
    v_rev_gaps   t_gap_tab;
    v_stk_gaps   t_sgap_tab;
    v_statuses   t_status_tab;

    e_bad_month  EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_bad_month, -20004);
BEGIN
    IF p_recon_month IS NULL OR NOT REGEXP_LIKE(p_recon_month, '^\d{4}-(0[1-9]|1[0-2])$') THEN
        RAISE_APPLICATION_ERROR(-20004, 'Reconciliation month must be in YYYY-MM format (e.g., 2024-06).');
    END IF;

    p_processed_count   := NVL(p_processed_count, 0);
    p_discrepancy_count := 0;

    OPEN c_dealer_month_activity;
    LOOP
        FETCH c_dealer_month_activity BULK COLLECT INTO v_batch LIMIT c_bulk_limit;
        EXIT WHEN v_batch.COUNT = 0;

        v_ids.DELETE;
        v_recs.DELETE;
        v_solds.DELETE;
        v_rev_gaps.DELETE;
        v_stk_gaps.DELETE;
        v_statuses.DELETE;

        FOR i IN 1 .. v_batch.COUNT LOOP
            v_ids(i)      := v_batch(i).recon_id;
            v_recs(i)     := v_batch(i).calc_received;
            v_solds(i)    := v_batch(i).calc_sold;
            v_stk_gaps(i) := fn_calculate_stock_gap(
                                 v_batch(i).opening_stock,
                                 v_batch(i).calc_received,
                                 v_batch(i).calc_sold,
                                 v_batch(i).phys_count
                             );
            v_rev_gaps(i) := fn_calculate_revenue_gap(
                                 v_batch(i).calc_sold,
                                 v_batch(i).official_price,
                                 v_batch(i).bank_deposit
                             );

            IF v_stk_gaps(i) != 0 OR v_rev_gaps(i) != 0 THEN
                v_statuses(i)       := 'DISCREPANCY';
                p_discrepancy_count := p_discrepancy_count + 1;
            ELSE
                v_statuses(i)       := 'BALANCED';
            END IF;

            p_processed_count := p_processed_count + 1;
        END LOOP;

        -- Bulk update all rows in the batch in a single context switch
        FORALL i IN 1 .. v_ids.COUNT
            UPDATE MONTHLY_RECONCILIATION
            SET total_received = v_recs(i),
                total_sold     = v_solds(i),
                stock_gap      = v_stk_gaps(i),
                revenue_gap    = v_rev_gaps(i),
                recon_status   = v_statuses(i)
            WHERE recon_id = v_ids(i);
    END LOOP;
    CLOSE c_dealer_month_activity;

EXCEPTION
    WHEN e_bad_month THEN
        IF c_dealer_month_activity%ISOPEN THEN CLOSE c_dealer_month_activity; END IF;
        RAISE;
    WHEN OTHERS THEN
        IF c_dealer_month_activity%ISOPEN THEN CLOSE c_dealer_month_activity; END IF;
        RAISE_APPLICATION_ERROR(-20099, 'Bulk reconciliation error: ' || SQLERRM);
END sp_reconcile_dealer_month;
/

SHOW ERRORS PROCEDURE sp_reconcile_dealer_month;
