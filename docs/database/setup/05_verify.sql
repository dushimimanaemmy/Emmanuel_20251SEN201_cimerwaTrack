-- =========================================================
-- Name: DUSHIMIMANA Emmanuel
-- Student ID: 20251SEN201
-- Group: MON
-- Project: CIMERWA Cement Dealer Stock Reconciliation and
--          Revenue Integrity System
-- =========================================================

-- Script: 05_verify.sql
-- Purpose: Verify PDB, admin user, tablespaces, quotas and archive mode.
--
-- Run the first section from CIMERWA_SYS_ROOT as SYSDBA in CDB$ROOT.
-- The script then switches to the project PDB for PDB-level checks.

--Verify that your PDB exists and is open

SELECT NAME,
       OPEN_MODE
FROM V$PDBS
WHERE NAME = 'MON_20251SEN201_EMMANUEL_CD_DB';

--Verify default and temporary tablespaces
SELECT USERNAME,
       DEFAULT_TABLESPACE,
       TEMPORARY_TABLESPACE
FROM DBA_USERS
WHERE USERNAME = 'EMMANUEL_ADMIN';
--Verify all three tablespaces
SELECT TABLESPACE_NAME,
       FILE_NAME,
       ROUND(BYTES / 1024 / 1024, 2) AS SIZE_MB,
       AUTOEXTENSIBLE,
       ROUND(MAXBYTES / 1024 / 1024, 2) AS MAX_SIZE_MB
FROM DBA_DATA_FILES
WHERE TABLESPACE_NAME IN ('CD_DATA', 'CD_IDX')

UNION ALL

SELECT TABLESPACE_NAME,
       FILE_NAME,
       ROUND(BYTES / 1024 / 1024, 2) AS SIZE_MB,
       AUTOEXTENSIBLE,
       ROUND(MAXBYTES / 1024 / 1024, 2) AS MAX_SIZE_MB
FROM DBA_TEMP_FILES
WHERE TABLESPACE_NAME = 'CD_TEMP';
--Verify archive log mode
SELECT NAME,
       LOG_MODE
FROM V$DATABASE;