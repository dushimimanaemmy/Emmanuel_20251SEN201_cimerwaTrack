/* =============================================================================
   SCRIPT NAME: 05_trace_transactions.sql
   STUDENT NAME: DUSHIMIMANA Emmanuel
   STUDENT ID:   20251SEN201
   GROUP:        Monday Grp I (mon)
   PROJECT NAME: cimerwaTrack (CIMERWA Cement Dealer Stock Reconciliation & Revenue Integrity System)
   INSTRUCTOR:   Eric Maniraguha
   COURSE:       INSY 8311 - Database Development with PL/SQL
   PHASE:        Phase VI - Advanced Programming and Auditing (Performance & SQL Trace)
   =============================================================================
   PURPOSE:
   Demonstrates SQL_TRACE and TKPROF comparison between two real transactions:
     - TX1 (CIMERWA_TX1_SINGLE): Row-by-row PL/SQL loop with unindexed predicate
       (TO_CHAR(sale_date, ...) suppressing idx_daily_sales_dealer_date) and
       repeated single-row UPDATE statements.
     - TX2 (CIMERWA_TX2_BULK):   Set-based BULK COLLECT using composite index
       idx_daily_sales_dealer_date + FORALL bulk UPDATE.
   Outputs the exact Diag Trace directory and TKPROF commands to run locally.
   ============================================================================= */

SET DEFINE OFF;
SET SERVEROUTPUT ON;
SET LINESIZE 180;
SET PAGESIZE 100;

PROMPT ====================================================================
PROMPT Phase VI - SQL Trace: TX1 (Row-by-Row) vs TX2 (Indexed + FORALL)
PROMPT ====================================================================

-- Set effective date to a valid Sunday (2026-12-13) so Phase VI triggers allow DML
BEGIN
    pkg_security_ctx.set_test_date(DATE '2026-12-13');
END;
/

ALTER SESSION SET TIMED_STATISTICS = TRUE;

-- =========================================================================
-- TRANSACTION 1: Row-by-row unindexed processing (CIMERWA_TX1_SINGLE)
-- =========================================================================
ALTER SESSION SET TRACEFILE_IDENTIFIER = 'CIMERWA_TX1_SINGLE';
ALTER SESSION SET SQL_TRACE = TRUE;

DECLARE
    v_count NUMBER := 0;
BEGIN
    FOR rec IN (
        SELECT sale_id, promotion_cost
        FROM DAILY_SALES
        WHERE TO_CHAR(sale_date, 'YYYY-MM') = '2024-06'
          AND ROWNUM <= 100
    ) LOOP
        UPDATE DAILY_SALES
        SET promotion_cost = rec.promotion_cost
        WHERE sale_id = rec.sale_id;
        v_count := v_count + 1;
    END LOOP;
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('[TX1] Row-by-row updates completed: ' || v_count || ' rows.');
END;
/

ALTER SESSION SET SQL_TRACE = FALSE;

-- =========================================================================
-- TRANSACTION 2: Indexed BULK COLLECT + FORALL (CIMERWA_TX2_BULK)
-- =========================================================================
ALTER SESSION SET TRACEFILE_IDENTIFIER = 'CIMERWA_TX2_BULK';
ALTER SESSION SET SQL_TRACE = TRUE;

DECLARE
    TYPE t_id_tab IS TABLE OF DAILY_SALES.sale_id%TYPE;
    TYPE t_cost_tab IS TABLE OF DAILY_SALES.promotion_cost%TYPE;
    l_ids   t_id_tab;
    l_costs t_cost_tab;
BEGIN
    SELECT /*+ INDEX(DAILY_SALES idx_daily_sales_dealer_date) */
           sale_id, promotion_cost
    BULK COLLECT INTO l_ids, l_costs
    FROM DAILY_SALES
    WHERE dealer_id = 'DLR-001'
      AND sale_date BETWEEN DATE '2024-06-01' AND DATE '2024-06-30';

    FORALL i IN 1 .. l_ids.COUNT
        UPDATE DAILY_SALES
        SET promotion_cost = l_costs(i)
        WHERE sale_id = l_ids(i);

    COMMIT;
    DBMS_OUTPUT.PUT_LINE('[TX2] Bulk FORALL updates completed: ' || l_ids.COUNT || ' rows.');
END;
/

ALTER SESSION SET SQL_TRACE = FALSE;

-- Restore normal system date context
BEGIN
    pkg_security_ctx.clear_test_date;
END;
/

PROMPT ====================================================================
PROMPT Trace File Location (Run TKPROF on the *_CIMERWA_TX1_SINGLE.trc and
PROMPT *_CIMERWA_TX2_BULK.trc files in the Diag Trace directory below)
PROMPT ====================================================================
COLUMN name  FORMAT A25 HEADING "Diagnostic Item"
COLUMN value FORMAT A110 HEADING "Path"
SELECT name, value
FROM v$diag_info
WHERE name IN ('Diag Trace', 'Default Trace File');
