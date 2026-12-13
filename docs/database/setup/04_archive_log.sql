
/*
============================================================
Name        : DUSHIMIMANA Emmanuel
Student ID  : 20251SEN201
Group       : MON
Project     : CIMERWA Cement Dealer Stock Reconciliation
              and Revenue Integrity System
Phase       : III - Database Setup
Script      : 04_archive_log.sql
Purpose     : Check the archive logging mode of the CDB.
============================================================

IMPORTANT EXPLANATION:

ARCHIVELOG mode is configured at the Container Database (CDB) level.
All Pluggable Databases (PDBs) share the CDB's redo log infrastructure.
Therefore, ARCHIVELOG mode cannot be enabled independently for one PDB.
Changing this setting requires restarting the entire CDB.

For this local installation, enable ARCHIVELOG only if required
and only after confirming that this is not a shared lab server.
*/

/*
TASK 1: Confirm that the current container is CDB$ROOT.
*/

SHOW CON_NAME;

/*
TASK 2: Check the database name and archive logging mode.
*/

SELECT NAME,
       LOG_MODE
FROM V$DATABASE;

/*
TASK 3: Display archive log configuration.
*/

ARCHIVE LOG LIST;

/*
TASK 4: Check the recovery file destination and space usage.
*/

SELECT NAME,
       ROUND(SPACE_LIMIT / 1024 / 1024, 2) AS LIMIT_MB,
       ROUND(SPACE_USED / 1024 / 1024, 2) AS USED_MB
FROM V$RECOVERY_FILE_DEST;


SHOW CON_NAME;

SELECT NAME, LOG_MODE
FROM V$DATABASE;








