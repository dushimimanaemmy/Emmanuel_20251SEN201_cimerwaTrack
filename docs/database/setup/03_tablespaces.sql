
-- Name: DUSHIMIMANA Emmanuel
-- Student ID: 20251SEN201
-- Group: MON
-- Project: CIMERWA Cement Dealer Stock Reconciliation and
--          Revenue Integrity System

-- Script: 03_tablespaces.sql
-- Purpose: Create the required data, index and temporary
--          tablespaces and configure the PDB admin user.
--
-- Run from CIMERWA_SYS_ROOT as SYSDBA after connecting to
-- the project PDB. The destination directory must exist:
-- C:\APP\DUSHI\PRODUCT\26AI\ORADATA\FREE\
--   mon_20251sen201_emmanuel_cd_db\
--
-- Run this creation section only once. If a tablespace already
-- exists, verify it rather than creating a duplicate.

ALTER SESSION SET CONTAINER = mon_20251sen201_emmanuel_cd_db;

CREATE TABLESPACE cd_data
  DATAFILE
    'C:\APP\DUSHI\PRODUCT\26AI\ORADATA\FREE\mon_20251sen201_emmanuel_cd_db\cd_data01.dbf'
  SIZE 100M
  AUTOEXTEND ON NEXT 10M MAXSIZE 1G;

CREATE TABLESPACE cd_idx
  DATAFILE
    'C:\APP\DUSHI\PRODUCT\26AI\ORADATA\FREE\mon_20251sen201_emmanuel_cd_db\cd_idx01.dbf'
  SIZE 50M
  AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

CREATE TEMPORARY TABLESPACE cd_temp
  TEMPFILE
    'C:\APP\DUSHI\PRODUCT\26AI\ORADATA\FREE\mon_20251sen201_emmanuel_cd_db\cd_temp01.dbf'
  SIZE 50M
  AUTOEXTEND ON NEXT 10M MAXSIZE 500M;

-- Configure the administrator's default and temporary tablespaces.
ALTER USER emmanuel_admin
  DEFAULT TABLESPACE cd_data
  TEMPORARY TABLESPACE cd_temp;

-- Grant unlimited quota on the data and index tablespaces.
ALTER USER emmanuel_admin QUOTA UNLIMITED ON cd_data;
ALTER USER emmanuel_admin QUOTA UNLIMITED ON cd_idx;

-- Verify user tablespace assignments.
SELECT USERNAME, DEFAULT_TABLESPACE, TEMPORARY_TABLESPACE
FROM DBA_USERS
WHERE USERNAME = 'EMMANUEL_ADMIN';

-- Verify quotas.
SELECT USERNAME, TABLESPACE_NAME, MAX_BYTES
FROM DBA_TS_QUOTAS
WHERE USERNAME = 'EMMANUEL_ADMIN'
ORDER BY TABLESPACE_NAME;



ALTER SESSION SET CONTAINER =
mon_20251sen201_emmanuel_cd_db;

SELECT TABLESPACE_NAME, STATUS, CONTENTS
FROM DBA_TABLESPACES
ORDER BY TABLESPACE_NAME;
