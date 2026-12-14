/* =============================================================================
   MASTER RUNNER: run_phase5_all.sql
   STUDENT NAME: DUSHIMIMANA Emmanuel
   STUDENT ID:   20251SEN201
   GROUP:        Monday Grp I (mon)
   PROJECT NAME: cimerwaTrack (CIMERWA Cement Dealer Stock Reconciliation & Revenue Integrity System)
   INSTRUCTOR:   Eric Maniraguha
   COURSE:       INSY 8311 - Database Development with PL/SQL
   PHASE:        Phase V - PL/SQL Development (Complete Runner)
   =============================================================================
   Target PDB: MON_20251SEN201_EMMANUEL_CD_DB
   Run from repository root:
     sqlplus /nolog @plsql/run_phase5_all.sql
   ============================================================================= */

SET DEFINE OFF;
SET SERVEROUTPUT ON;
WHENEVER SQLERROR CONTINUE;

CONNECT emmanuel_admin/emmanuel@//localhost:1521/mon_20251sen201_emmanuel_cd_db;

SPOOL screenshots/phase5_verification_spool.txt

PROMPT ============================================================================
PROMPT PHASE V MASTER EXECUTION STARTED (PDB: MON_20251SEN201_EMMANUEL_CD_DB)
PROMPT ============================================================================

-- 1. Compile Functions (01..04)
@plsql/functions/01_fn_get_official_bag_price.sql
@plsql/functions/02_fn_validate_sale_price.sql
@plsql/functions/03_fn_calculate_stock_gap.sql
@plsql/functions/04_fn_calculate_revenue_gap.sql

-- 2. Compile Procedures (05..08)
@plsql/procedures/05_sp_record_dispatch_order.sql
@plsql/procedures/06_sp_record_stock_receipt.sql
@plsql/procedures/07_sp_record_daily_sale.sql
@plsql/procedures/08_sp_reconcile_dealer_month.sql

-- 3. Compile Package Spec & Body (09)
@plsql/packages/09_pkg_cimerwa_reconciliation.sql

-- 4. Verify Zero Compilation Errors
@tests/01_compile_check.sql

-- 5. Run Unit Tests (Normal, Edge, Invalid) & Atomic Rollback Proof
@tests/02_plsql_unit_tests.sql
@tests/03_transaction_rollback_test.sql

-- 6. Run Window Function Business Analytics
@plsql/analytics/01_window_analytics.sql

PROMPT ============================================================================
PROMPT PHASE V MASTER EXECUTION COMPLETE
PROMPT ============================================================================

SPOOL OFF
EXIT;
