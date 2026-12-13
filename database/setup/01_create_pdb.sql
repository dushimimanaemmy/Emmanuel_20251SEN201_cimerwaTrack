
/*
-- Name: DUSHIMIMANA Emmanuel
-- Student ID: 20251SEN201
-- Group: MON
-- Project: CIMERWA Cement Dealer Stock Reconciliation
-- Phase III: Create Project PDB
*/

CREATE PLUGGABLE DATABASE mon_20251sen201_emmanuel_cd_db
ADMIN USER emmanuel_admin
IDENTIFIED BY Emmanuel
ROLES = (DBA)
FILE_NAME_CONVERT = (
    'C:\APP\DUSHI\PRODUCT\26AI\ORADATA\FREE\PDBSEED\',
    'C:\APP\DUSHI\PRODUCT\26AI\ORADATA\FREE\mon_20251sen201_emmanuel_cd_db\'
);
//Save PDB state
ALTER PLUGGABLE DATABASE
mon_20251sen201_emmanuel_cd_db
SAVE STATE;
//verify pdb if created
SELECT CON_NAME, STATE
FROM DBA_PDB_SAVED_STATES
WHERE CON_NAME = 'MON_20251SEN201_EMMANUEL_CD_DB';