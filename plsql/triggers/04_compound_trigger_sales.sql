/* =============================================================================
   SCRIPT NAME: 04_compound_trigger_sales.sql
   STUDENT NAME: DUSHIMIMANA Emmanuel
   STUDENT ID:   20251SEN201
   GROUP:        Monday Grp I (mon)
   PROJECT NAME: cimerwaTrack (CIMERWA Cement Dealer Stock Reconciliation & Revenue Integrity System)
   INSTRUCTOR:   Eric Maniraguha
   COURSE:       INSY 8311 - Database Development with PL/SQL
   PHASE:        Phase VI - Advanced Programming and Auditing (Tasks 3 & 4)
   =============================================================================
   PURPOSE:
   Compound trigger on DAILY_SALES (trg_compound_daily_sales_guard) solving two
   problems that simple row-level triggers cannot handle alone:
     1. Evaluates the weekday/holiday restriction ONCE in BEFORE STATEMENT
        (instead of repeating lookups for every affected row).
     2. Collects affected dealer IDs in AFTER EACH ROW and safely queries
        DAILY_SALES in AFTER STATEMENT without hitting ORA-04091 (mutating table).
   ============================================================================= */

SET DEFINE OFF;

CREATE OR REPLACE TRIGGER trg_compound_daily_sales_guard
FOR INSERT OR UPDATE OR DELETE ON DAILY_SALES
COMPOUND TRIGGER

    TYPE t_dealer_tab IS TABLE OF DAILY_SALES.dealer_id%TYPE INDEX BY PLS_INTEGER;
    g_dealers    t_dealer_tab;
    g_row_count  PLS_INTEGER := 0;
    g_op         VARCHAR2(15);
    g_eff_date   DATE;

    BEFORE STATEMENT IS
        v_status VARCHAR2(150);
    BEGIN
        g_dealers.DELETE;
        g_row_count := 0;
        g_eff_date  := pkg_security_ctx.get_effective_date;
        g_op        := CASE WHEN INSERTING THEN 'INSERT' WHEN UPDATING THEN 'UPDATE' ELSE 'DELETE' END;
        v_status    := fn_check_dml_restriction(g_eff_date);

        IF v_status != 'ALLOWED' THEN
            sp_log_security_audit(
                'DAILY_SALES', g_op, 'DENIED', g_eff_date,
                'Compound trigger blocked ' || g_op || ' on DAILY_SALES: ' || v_status
            );
            RAISE_APPLICATION_ERROR(
                -20101,
                'Operation DENIED on DAILY_SALES (' || v_status || '). Employees cannot modify sales on weekdays or public holidays.'
            );
        END IF;
    END BEFORE STATEMENT;

    AFTER EACH ROW IS
    BEGIN
        g_row_count := g_row_count + 1;
        IF DELETING THEN
            g_dealers(g_row_count) := :OLD.dealer_id;
        ELSE
            g_dealers(g_row_count) := :NEW.dealer_id;
        END IF;
    END AFTER EACH ROW;

    AFTER STATEMENT IS
        v_dealer_tx_count NUMBER := 0;
    BEGIN
        -- Safe table read in AFTER STATEMENT (avoids ORA-04091 mutating table error)
        IF g_dealers.COUNT > 0 THEN
            SELECT COUNT(*)
            INTO v_dealer_tx_count
            FROM DAILY_SALES
            WHERE dealer_id = g_dealers(1);
        END IF;

        sp_log_security_audit(
            'DAILY_SALES', g_op, 'ALLOWED', g_eff_date,
            'Compound trigger permitted ' || g_op || ' (' || g_row_count ||
            ' row(s); dealer total tx=' || v_dealer_tx_count || ').'
        );
    END AFTER STATEMENT;

END trg_compound_daily_sales_guard;
/

SHOW ERRORS TRIGGER trg_compound_daily_sales_guard;
