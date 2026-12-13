/* =============================================================================
   SCRIPT NAME: 05_staging_load.sql
   STUDENT NAME: DUSHIMIMANA Emmanuel
   STUDENT ID:   20251SEN201
   GROUP:        Monday Grp I (mon)
   PROJECT NAME: cimerwaTrack (CIMERWA Cement Dealer Stock Reconciliation & Revenue Integrity System)
   INSTRUCTOR:   Eric Maniraguha
   COURSE:       INSY 8311 - Database Development with PL/SQL
   PHASE:        Phase IV - Tables, Data Loading and Validation (Task 7)
   =============================================================================
   PURPOSE:
   Creates staging table STG_CEMENT_RAW with ALL 15 columns stored as VARCHAR2
   text so ZERO rows from the raw 1,000-record Kaggle dataset are rejected
   during staging ingestion. Loads all 1,000 verbatim raw rows via
   05b_load_raw_data.sql (and documents SQL*Loader stg_cement_raw.ctl).
   ============================================================================= */

SET DEFINE OFF;
SET SERVEROUTPUT ON;
SET LINESIZE 180;
SET PAGESIZE 100;

PROMPT ====================================================================
PROMPT Phase IV - Task 7: Creating Staging Table STG_CEMENT_RAW (All Text)
PROMPT ====================================================================
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE STG_CEMENT_RAW PURGE';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE != -942 THEN RAISE; END IF;
END;
/

CREATE TABLE STG_CEMENT_RAW (
    raw_row_id            VARCHAR2(20),
    raw_location          VARCHAR2(100),
    raw_gdp_growth        VARCHAR2(50),
    raw_population        VARCHAR2(50),
    raw_hist_demand       VARCHAR2(50),
    raw_inventory_levels  VARCHAR2(50),
    raw_transport_dist_km VARCHAR2(50),
    raw_transport_cost    VARCHAR2(50),
    raw_delivery_days     VARCHAR2(50),
    raw_date              VARCHAR2(50),
    raw_price             VARCHAR2(50),
    raw_sales             VARCHAR2(50),
    raw_promotion         VARCHAR2(30),
    raw_promo_cost        VARCHAR2(50),
    raw_cement_type       VARCHAR2(150)
) TABLESPACE cimerwa_data;

PROMPT ====================================================================
PROMPT Loading 1,000 Raw Kaggle Records into STG_CEMENT_RAW ...
PROMPT ====================================================================
@@05b_load_raw_data.sql

PROMPT ====================================================================
PROMPT Staging Load Verification (Expect 1,000 raw rows, 0 rejected):
PROMPT ====================================================================
SELECT COUNT(*) AS stg_raw_row_count FROM STG_CEMENT_RAW;

COLUMN raw_row_id      FORMAT A6  HEADING "Row#"
COLUMN raw_location    FORMAT A14 HEADING "Raw Location"
COLUMN raw_date        FORMAT A12 HEADING "Raw Date"
COLUMN raw_price       FORMAT A10 HEADING "Raw Price"
COLUMN raw_sales       FORMAT A10 HEADING "Raw Sales"
COLUMN raw_promotion   FORMAT A6  HEADING "Promo"
COLUMN raw_cement_type FORMAT A38 HEADING "Raw Cement Type"

SELECT raw_row_id, raw_location, raw_date, raw_price, raw_sales, raw_promotion, raw_cement_type
FROM STG_CEMENT_RAW
WHERE TO_NUMBER(raw_row_id) <= 5
ORDER BY TO_NUMBER(raw_row_id);
