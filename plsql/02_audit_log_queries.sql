/* =============================================================================
   SCRIPT NAME: 02_audit_log_queries.sql
   STUDENT NAME: DUSHIMIMANA Emmanuel
   STUDENT ID:   20251SEN201
   GROUP:        Monday Grp I (mon)
   PROJECT NAME: cimerwaTrack (CIMERWA Cement Dealer Stock Reconciliation & Revenue Integrity System)
   INSTRUCTOR:   Eric Maniraguha
   COURSE:       INSY 8311 - Database Development with PL/SQL
   PHASE:        Phase VI - Advanced Programming and Auditing (Audit Log Queries)
   =============================================================================
   PURPOSE:
   Provides operational security audit reports over SECURITY_AUDIT_LOG:
     1. Summary counts by user, table, operation, and ALLOWED vs DENIED result
     2. Detailed security audit trail (latest 30 attempts)
     3. Denied-only security violations report
   ============================================================================= */

SET DEFINE OFF;
SET LINESIZE 180;
SET PAGESIZE 100;

PROMPT ====================================================================
PROMPT Audit Query 1: Security Attempts Summary (ALLOWED vs DENIED)
PROMPT ====================================================================
COLUMN attempt_user   FORMAT A18 HEADING "User"
COLUMN table_name     FORMAT A18 HEADING "Table"
COLUMN operation      FORMAT A10 HEADING "Operation"
COLUMN attempt_result FORMAT A10 HEADING "Result"
COLUMN attempt_count  FORMAT 9999 HEADING "Attempts"

SELECT attempt_user,
       table_name,
       operation,
       attempt_result,
       COUNT(*) AS attempt_count
FROM SECURITY_AUDIT_LOG
GROUP BY attempt_user, table_name, operation, attempt_result
ORDER BY table_name, operation, attempt_result;

PROMPT ====================================================================
PROMPT Audit Query 2: Detailed Security Audit Trail (Latest 30 Entries)
PROMPT ====================================================================
COLUMN sec_audit_id   FORMAT 99999 HEADING "ID"
COLUMN attempt_ts     FORMAT A19   HEADING "Timestamp"
COLUMN effective_dt   FORMAT A16   HEADING "Effective Date"
COLUMN reason_message FORMAT A52   HEADING "Reason / Rule Message"

SELECT sec_audit_id,
       attempt_user,
       TO_CHAR(attempt_timestamp, 'YYYY-MM-DD HH24:MI:SS') AS attempt_ts,
       table_name,
       operation,
       attempt_result,
       TO_CHAR(effective_date, 'YYYY-MM-DD (DY)') AS effective_dt,
       reason_message
FROM SECURITY_AUDIT_LOG
ORDER BY sec_audit_id DESC
FETCH FIRST 30 ROWS ONLY;

PROMPT ====================================================================
PROMPT Audit Query 3: Denied DML Violations Only
PROMPT ====================================================================
SELECT sec_audit_id,
       attempt_user,
       table_name,
       operation,
       TO_CHAR(effective_date, 'YYYY-MM-DD (DY)') AS effective_dt,
       reason_message
FROM SECURITY_AUDIT_LOG
WHERE attempt_result = 'DENIED'
ORDER BY sec_audit_id DESC;
