/* =============================================================================
   MASTER RUNNER: run_phase6_all.sql
   STUDENT NAME: DUSHIMIMANA Emmanuel
   STUDENT ID:   20251SEN201
   GROUP:        Monday Grp I (mon)
   PROJECT NAME: cimerwaTrack (CIMERWA Cement Dealer Stock Reconciliation & Revenue Integrity System)
   INSTRUCTOR:   Eric Maniraguha
   COURSE:       INSY 8311 - Database Development with PL/SQL
   PHASE:        Phase VI - Advanced Programming and Auditing (Complete Runner)
   =============================================================================
   Target PDB: MON_20251SEN201_EMMANUEL_CD_DB
   Run from repository root:
     sqlplus /nolog @plsql/run_phase6_all.sql
   ============================================================================= */

SET DEFINE OFF;
SET SERVEROUTPUT ON;
WHENEVER SQLERROR CONTINUE;

CONNECT emmanuel_admin/emmanuel@//localhost:1521/mon_20251sen201_emmanuel_cd_db;

SPOOL screenshots/phase6_verification_spool.txt

PROMPT ============================================================================
PROMPT PHASE VI MASTER EXECUTION STARTED (PDB: MON_20251SEN201_EMMANUEL_CD_DB)
PROMPT ============================================================================

-- 1. Create HOLIDAYS, SECURITY_AUDIT_LOG, and pkg_security_ctx
@plsql/triggers/01_holidays_and_audit_tables.sql

-- 2. Compile autonomous audit logger & weekday/upcoming-month holiday restriction function
@plsql/triggers/02_fn_check_dml_restriction.sql

-- 3. Compile simple triggers (DISPATCH_ORDERS, STOCK_RECEIPTS, DEALER)
@plsql/triggers/03_simple_triggers.sql

-- 4. Compile compound trigger (DAILY_SALES - avoids ORA-04091 mutating table)
@plsql/triggers/04_compound_trigger_sales.sql

-- 5. Run traced performance transactions (SQL_TRACE TX1 vs TX2)
@plsql/triggers/05_trace_transactions.sql

-- 6. Setup least-privilege user cimerwa_clerk & SQL injection defense procedures
@plsql/triggers/06_security_and_sqli.sql

-- 7. Run all Phase VI verification tests (Tests 1-7 + Test 8 privilege block)
@tests/04_phase6_tests.sql
@tests/04b_privilege_block_test.sql

-- 8. Query Security Audit Log reports
@queries/02_audit_log_queries.sql

-- 9. Verify all Phase VI objects are VALID with 0 errors
COLUMN object_name FORMAT A34 HEADING "Object Name"
COLUMN object_type FORMAT A20 HEADING "Type"
COLUMN status      FORMAT A10 HEADING "Status"

SELECT object_name, object_type, status
FROM user_objects
WHERE object_type IN ('FUNCTION', 'PROCEDURE', 'PACKAGE', 'PACKAGE BODY', 'TRIGGER')
ORDER BY object_type, object_name;

SELECT COUNT(*) AS total_compile_errors FROM user_errors;

PROMPT ============================================================================
PROMPT PHASE VI MASTER EXECUTION COMPLETE
PROMPT ============================================================================

SPOOL OFF
EXIT;
