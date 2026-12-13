/* =============================================================================
   CONTROL FILE: stg_cement_raw.ctl
   STUDENT NAME: DUSHIMIMANA Emmanuel
   STUDENT ID:   20251SEN201
   GROUP:        Monday Grp I (mon)
   PROJECT NAME: cimerwaTrack (CIMERWA Cement Dealer Stock Reconciliation & Revenue Integrity System)
   INSTRUCTOR:   Eric Maniraguha
   COURSE:       INSY 8311 - Database Development with PL/SQL
   PHASE:        Phase IV - Tables, Data Loading and Validation (Task 7)
   =============================================================================
   SQL*Loader alternative for loading data/raw/kaggle_cement_demand_forecasting_raw.csv
   into STG_CEMENT_RAW as pure text columns (no rejected rows).
   Example command:
     sqlldr emmanuel_admin/emmanuel@//localhost:1521/mon_20251_emmanuel_cimerwa_db \
            control=database/dml/stg_cement_raw.ctl log=stg_cement_raw.log
   ============================================================================= */
OPTIONS (SKIP=1, ERRORS=0)
LOAD DATA
INFILE '../../data/raw/kaggle_cement_demand_forecasting_raw.csv'
TRUNCATE INTO TABLE STG_CEMENT_RAW
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
TRAILING NULLCOLS
(
    raw_row_id             SEQUENCE(1,1),
    raw_location           CHAR(100),
    raw_gdp_growth         CHAR(50),
    raw_population         CHAR(50),
    raw_hist_demand        CHAR(50),
    raw_inventory_levels   CHAR(50),
    raw_transport_dist_km  CHAR(50),
    raw_transport_cost     CHAR(50),
    raw_delivery_days      CHAR(50),
    raw_date               CHAR(50),
    raw_price              CHAR(50),
    raw_sales              CHAR(50),
    raw_promotion          CHAR(30),
    raw_promo_cost         CHAR(50),
    raw_cement_type        CHAR(150)
)
