/* =============================================================================
   SCRIPT NAME: 04b_privilege_block_test.sql
   STUDENT NAME: DUSHIMIMANA Emmanuel
   STUDENT ID:   20251SEN201
   GROUP:        Monday Grp I (mon)
   PROJECT NAME: cimerwaTrack (CIMERWA Cement Dealer Stock Reconciliation & Revenue Integrity System)
   INSTRUCTOR:   Eric Maniraguha
   COURSE:       INSY 8311 - Database Development with PL/SQL
   PHASE:        Phase VI - Advanced Programming and Auditing (Test 8: Privilege Block)
   =============================================================================
   PURPOSE:
   Connects as least-privilege user CIMERWA_CLERK and proves:
     1. Authorized read on VW_DISPATCH_CUSTODY_REPORT succeeds.
     2. Unauthorized SELECT on HOLIDAYS / SECURITY_AUDIT_LOG fails (ORA-00942).
     3. Unauthorized DELETE on DEALER fails (ORA-00942 / ORA-01031).
   Then reconnects as EMMANUEL_ADMIN.
   ============================================================================= */

SET DEFINE OFF;
SET SERVEROUTPUT ON;
WHENEVER SQLERROR CONTINUE;

PROMPT ====================================================================
PROMPT Test 8: Least-Privilege Access Control Check (User: CIMERWA_CLERK)
PROMPT ====================================================================

CONNECT cimerwa_clerk/clerk123@//localhost:1521/mon_20251sen201_emmanuel_cd_db;

PROMPT 8a. Allowed SELECT on granted view VW_DISPATCH_CUSTODY_REPORT (Expected: 1000 rows):
SELECT COUNT(*) AS authorized_view_rows
FROM emmanuel_admin.vw_dispatch_custody_report;

PROMPT 8b. Blocked SELECT on EMMANUEL_ADMIN.HOLIDAYS (Expected: ORA-00942):
SELECT COUNT(*) FROM emmanuel_admin.HOLIDAYS;

PROMPT 8c. Blocked SELECT on EMMANUEL_ADMIN.SECURITY_AUDIT_LOG (Expected: ORA-00942):
SELECT COUNT(*) FROM emmanuel_admin.SECURITY_AUDIT_LOG;

PROMPT 8d. Blocked DELETE on EMMANUEL_ADMIN.DEALER (Expected: ORA-00942 / ORA-01031):
DELETE FROM emmanuel_admin.DEALER WHERE dealer_id = 'DLR-001';

PROMPT Reconnecting as EMMANUEL_ADMIN...
CONNECT emmanuel_admin/emmanuel@//localhost:1521/mon_20251sen201_emmanuel_cd_db;
SET SERVEROUTPUT ON;
PROMPT [PASS] Test 8 complete: Least-privilege user blocked from sensitive tables and DML.
