/* =============================================================================
   MASTER RUNNER: run_phase4_all.sql
   STUDENT NAME: DUSHIMIMANA Emmanuel
   STUDENT ID:   20251SEN201
   GROUP:        Monday Grp I (mon)
   PROJECT NAME: cimerwaTrack (CIMERWA Cement Dealer Stock Reconciliation & Revenue Integrity System)
   INSTRUCTOR:   Eric Maniraguha
   COURSE:       INSY 8311 - Database Development with PL/SQL
   PHASE:        Phase IV - Tables, Data Loading and Validation (Complete Runner)
   =============================================================================
   Target PDB: MON_20251SEN201_EMMANUEL_CD_DB
   Run from your project root folder:
     sqlplus /nolog @database/run_phase4_all.sql
   ============================================================================= */

SET DEFINE OFF;
SET SERVEROUTPUT ON;
WHENEVER SQLERROR CONTINUE;

-- 1. Ensure tablespaces and emmanuel_admin exist inside MON_20251SEN201_EMMANUEL_CD_DB
CONNECT / AS SYSDBA;
ALTER SESSION SET CONTAINER = MON_20251SEN201_EMMANUEL_CD_DB;

DECLARE
    v_cnt NUMBER;
    v_dir VARCHAR2(500);
BEGIN
    -- Detect the exact PDB datafile folder so non-OMF Windows/Linux paths always work
    SELECT REGEXP_REPLACE(file_name, '[^\/]+$', '')
    INTO v_dir
    FROM dba_data_files
    WHERE ROWNUM = 1;

    SELECT COUNT(*) INTO v_cnt FROM dba_tablespaces WHERE tablespace_name = 'CIMERWA_DATA';
    IF v_cnt = 0 THEN
        EXECUTE IMMEDIATE 'CREATE TABLESPACE cimerwa_data DATAFILE ''' || v_dir || 'cimerwa_data01.dbf'' SIZE 100M AUTOEXTEND ON NEXT 10M MAXSIZE 1G EXTENT MANAGEMENT LOCAL AUTOALLOCATE SEGMENT SPACE MANAGEMENT AUTO';
        DBMS_OUTPUT.PUT_LINE('Created tablespace CIMERWA_DATA in ' || v_dir);
    END IF;

    SELECT COUNT(*) INTO v_cnt FROM dba_tablespaces WHERE tablespace_name = 'CIMERWA_IDX';
    IF v_cnt = 0 THEN
        EXECUTE IMMEDIATE 'CREATE TABLESPACE cimerwa_idx DATAFILE ''' || v_dir || 'cimerwa_idx01.dbf'' SIZE 50M AUTOEXTEND ON NEXT 10M MAXSIZE 500M EXTENT MANAGEMENT LOCAL AUTOALLOCATE SEGMENT SPACE MANAGEMENT AUTO';
        DBMS_OUTPUT.PUT_LINE('Created tablespace CIMERWA_IDX in ' || v_dir);
    END IF;

    SELECT COUNT(*) INTO v_cnt FROM dba_tablespaces WHERE tablespace_name = 'CIMERWA_TEMP';
    IF v_cnt = 0 THEN
        EXECUTE IMMEDIATE 'CREATE TEMPORARY TABLESPACE cimerwa_temp TEMPFILE ''' || v_dir || 'cimerwa_temp01.dbf'' SIZE 50M AUTOEXTEND ON NEXT 10M MAXSIZE 500M EXTENT MANAGEMENT LOCAL UNIFORM SIZE 1M';
        DBMS_OUTPUT.PUT_LINE('Created tablespace CIMERWA_TEMP in ' || v_dir);
    END IF;

    SELECT COUNT(*) INTO v_cnt FROM dba_users WHERE username = 'EMMANUEL_ADMIN';
    IF v_cnt = 0 THEN
        EXECUTE IMMEDIATE 'CREATE USER emmanuel_admin IDENTIFIED BY emmanuel DEFAULT TABLESPACE cimerwa_data TEMPORARY TABLESPACE cimerwa_temp';
        EXECUTE IMMEDIATE 'GRANT DBA, CREATE SESSION, CREATE TABLE, CREATE VIEW, CREATE PROCEDURE, CREATE TRIGGER, CREATE SEQUENCE TO emmanuel_admin';
        DBMS_OUTPUT.PUT_LINE('Created user EMMANUEL_ADMIN in MON_20251SEN201_EMMANUEL_CD_DB.');
    ELSE
        EXECUTE IMMEDIATE 'ALTER USER emmanuel_admin IDENTIFIED BY emmanuel';
    END IF;

    EXECUTE IMMEDIATE 'ALTER USER emmanuel_admin DEFAULT TABLESPACE cimerwa_data TEMPORARY TABLESPACE cimerwa_temp';
    EXECUTE IMMEDIATE 'ALTER USER emmanuel_admin QUOTA UNLIMITED ON cimerwa_data';
    EXECUTE IMMEDIATE 'ALTER USER emmanuel_admin QUOTA UNLIMITED ON cimerwa_idx';
END;
/

-- 2. Connect as emmanuel_admin inside MON_20251SEN201_EMMANUEL_CD_DB
CONNECT emmanuel_admin/emmanuel@//localhost:1521/mon_20251sen201_emmanuel_cd_db;

SPOOL screenshots/phase4_verification_spool.txt

PROMPT ============================================================================
PROMPT PHASE IV MASTER EXECUTION STARTED (PDB: MON_20251SEN201_EMMANUEL_CD_DB)
PROMPT ============================================================================

@database/ddl/01_create_tables.sql
@database/ddl/02_constraints.sql
@database/ddl/03_indexes.sql
@database/ddl/04_views.sql
@database/dml/05_staging_load.sql
@database/dml/06_clean.sql
@database/dml/07_load_tables.sql
@database/tests/08_constraint_tests.sql
@database/tests/09_cascade_tests.sql
@database/tests/10_validation.sql
@queries/01_analysis_queries.sql

PROMPT ============================================================================
PROMPT PHASE IV MASTER EXECUTION COMPLETE
PROMPT ============================================================================

SPOOL OFF
EXIT;
