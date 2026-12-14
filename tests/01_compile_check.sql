/* =============================================================================
   SCRIPT NAME: 01_compile_check.sql
   STUDENT NAME: DUSHIMIMANA Emmanuel
   STUDENT ID:   20251SEN201
   GROUP:        Monday Grp I (mon)
   PROJECT NAME: cimerwaTrack (CIMERWA Cement Dealer Stock Reconciliation & Revenue Integrity System)
   INSTRUCTOR:   Eric Maniraguha
   COURSE:       INSY 8311 - Database Development with PL/SQL
   PHASE:        Phase V - PL/SQL Development (Compilation Proof)
   =============================================================================
   PURPOSE:
   Proves every Phase V PL/SQL object (4 functions, 4 procedures, 1 package spec
   + body) compiled with STATUS = 'VALID' and 0 rows in USER_ERRORS.
   ============================================================================= */

SET DEFINE OFF;
SET LINESIZE 180;
SET PAGESIZE 100;

PROMPT ====================================================================
PROMPT Phase V - PDB & Session Verification
PROMPT ====================================================================
SELECT sys_context('USERENV', 'SESSION_USER') AS db_user,
       sys_context('USERENV', 'CON_NAME')     AS pdb_name
FROM dual;

PROMPT ====================================================================
PROMPT Compilation Status of All Phase V PL/SQL Objects (Expect all VALID):
PROMPT ====================================================================
COLUMN object_name FORMAT A34 HEADING "PL/SQL Object Name"
COLUMN object_type FORMAT A16 HEADING "Object Type"
COLUMN status      FORMAT A10 HEADING "Status"

SELECT object_name, object_type, status
FROM user_objects
WHERE object_type IN ('FUNCTION', 'PROCEDURE', 'PACKAGE', 'PACKAGE BODY')
ORDER BY object_type, object_name;

PROMPT ====================================================================
PROMPT Compilation Errors Check in USER_ERRORS (Expect 0 rows):
PROMPT ====================================================================
SELECT name, type, line, position, text
FROM user_errors
ORDER BY name, sequence;
