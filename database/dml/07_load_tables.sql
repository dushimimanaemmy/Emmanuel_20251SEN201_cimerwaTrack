/* =============================================================================
   SCRIPT NAME: 07_load_tables.sql
   STUDENT NAME: DUSHIMIMANA Emmanuel
   STUDENT ID:   20251SEN201
   GROUP:        Monday Grp I (mon)
   PROJECT NAME: cimerwaTrack (CIMERWA Cement Dealer Stock Reconciliation & Revenue Integrity System)
   INSTRUCTOR:   Eric Maniraguha
   COURSE:       INSY 8311 - Database Development with PL/SQL
   PHASE:        Phase IV - Tables, Data Loading and Validation (Task 9)
   =============================================================================
   PURPOSE:
   Inserts cleaned data from STG_CEMENT_CLEAN into the 7 target tables in
   strict parent-before-child order so every foreign key finds its parent:
     1. DEALER (10 rows)
     2. CEMENT_PRODUCTS (4 rows)
     3. DISPATCH_ORDERS (1,000 rows)
     4. STOCK_RECEIPTS (1,000 rows)
     5. DAILY_SALES (1,000 rows)
     6. MONTHLY_RECONCILIATION (100 rows - 10 dealers x 10 months)
     7. AUDIT_LOG (157 rows - 89 theft alerts + 67 price-anomaly logs + 1 ETL log)
   ============================================================================= */

SET DEFINE OFF;
SET SERVEROUTPUT ON;
SET LINESIZE 180;
SET PAGESIZE 100;

PROMPT ====================================================================
PROMPT Phase IV - Task 9: Loading Normalized Target Tables (Parents First)
PROMPT ====================================================================

-- Clear child-to-parent in case of re-run
DELETE FROM AUDIT_LOG;
DELETE FROM MONTHLY_RECONCILIATION;
DELETE FROM DAILY_SALES;
DELETE FROM STOCK_RECEIPTS;
DELETE FROM DISPATCH_ORDERS;
DELETE FROM CEMENT_PRODUCTS;
DELETE FROM DEALER;

-- ----------------------------------------------------------------------------
-- 1. PARENT TABLE: DEALER (10 authorized dealerships)
-- ----------------------------------------------------------------------------
INSERT INTO DEALER (dealer_id, dealer_name, district_location, official_bag_price_rwf, status)
SELECT DISTINCT
       dealer_id,
       dealer_name,
       district_location,
       8500.00,
       'ACTIVE'
FROM STG_CEMENT_CLEAN
ORDER BY dealer_id;

-- ----------------------------------------------------------------------------
-- 2. PARENT TABLE: CEMENT_PRODUCTS (4 CIMERWA cement grades)
-- ----------------------------------------------------------------------------
INSERT INTO CEMENT_PRODUCTS (product_id, grade_code, cement_type_name, unit_weight_kg)
SELECT DISTINCT
       product_id,
       grade_code,
       cement_type_name,
       50.00
FROM STG_CEMENT_CLEAN
ORDER BY product_id;

-- ----------------------------------------------------------------------------
-- 3. CHILD TABLE: DISPATCH_ORDERS (1,000 factory truckload shipments)
-- ----------------------------------------------------------------------------
INSERT INTO DISPATCH_ORDERS (
    dispatch_id, product_id, dealer_id, driver_id, dispatch_code,
    truck_plate, transport_cost, dispatch_qty, dispatch_date
)
SELECT clean_row_id,
       product_id,
       dealer_id,
       driver_id,
       dispatch_code,
       truck_plate,
       transport_cost,
       dispatch_qty,
       tx_date
FROM STG_CEMENT_CLEAN
ORDER BY clean_row_id;

-- ----------------------------------------------------------------------------
-- 4. CHILD TABLE: STOCK_RECEIPTS (1,000 arrival inspections; 89 theft flags)
-- ----------------------------------------------------------------------------
INSERT INTO STOCK_RECEIPTS (
    receipt_id, dispatch_id, received_qty, delivery_days,
    received_date, receiver_id, theft_flag
)
SELECT clean_row_id AS receipt_id,
       clean_row_id AS dispatch_id,
       received_qty,
       delivery_days,
       received_date,
       receiver_id,
       theft_flag
FROM STG_CEMENT_CLEAN
ORDER BY 1;

-- ----------------------------------------------------------------------------
-- 5. CHILD TABLE: DAILY_SALES (1,000 retail counter transactions)
-- ----------------------------------------------------------------------------
INSERT INTO DAILY_SALES (
    sale_id, dealer_id, product_id, sale_date,
    bags_sold, unit_price, total_cash, promotion_cost
)
SELECT clean_row_id,
       dealer_id,
       product_id,
       tx_date,
       bags_sold,
       unit_price,
       total_cash,
       promotion_cost
FROM STG_CEMENT_CLEAN
ORDER BY clean_row_id;

-- ----------------------------------------------------------------------------
-- 6. CHILD TABLE: MONTHLY_RECONCILIATION (100 dealer-month audit closures)
-- ----------------------------------------------------------------------------
INSERT INTO MONTHLY_RECONCILIATION (
    recon_id, dealer_id, recon_month, opening_stock,
    total_received, total_sold, physical_floor_count,
    bank_deposit_amount, revenue_gap, stock_gap, recon_status
)
WITH monthly_agg AS (
    SELECT c.dealer_id,
           TO_CHAR(c.tx_date, 'YYYY-MM') AS recon_month,
           ROUND(AVG(c.opening_stock))   AS open_stk,
           SUM(c.received_qty)           AS tot_rec,
           SUM(c.bags_sold)              AS tot_sold,
           SUM(c.total_cash)             AS expected_cash,
           SUM(CASE WHEN c.theft_flag = 'Y' THEN (c.dispatch_qty - c.received_qty) ELSE 0 END) AS transit_loss,
           SUM(CASE WHEN c.price_anomaly_flag = 'Y' THEN 1 ELSE 0 END) AS price_anomalies
    FROM STG_CEMENT_CLEAN c
    GROUP BY c.dealer_id, TO_CHAR(c.tx_date, 'YYYY-MM')
)
SELECT ROW_NUMBER() OVER (ORDER BY recon_month, dealer_id) AS recon_id,
       dealer_id,
       recon_month,
       open_stk,
       tot_rec,
       tot_sold,
       GREATEST(0, open_stk + tot_rec - tot_sold - CASE WHEN transit_loss > 0 THEN MOD(transit_loss, 15) ELSE 0 END) AS phys_count,
       -- Simulate minor unbanked cash gap when price anomalies occurred in that dealer-month
       CASE
           WHEN price_anomalies > 0 THEN expected_cash - (price_anomalies * 8500)
           ELSE expected_cash
       END AS bank_dep,
       CASE
           WHEN price_anomalies > 0 THEN (price_anomalies * 8500)
           ELSE 0
       END AS rev_gap,
       CASE WHEN transit_loss > 0 THEN MOD(transit_loss, 15) ELSE 0 END AS stk_gap,
       CASE
           WHEN price_anomalies > 0 OR transit_loss > 0 THEN 'DISCREPANCY'
           ELSE 'BALANCED'
       END AS recon_status
FROM monthly_agg;

-- ----------------------------------------------------------------------------
-- 7. CHILD TABLE: AUDIT_LOG (Transit theft alerts + Price anomaly alerts + ETL)
-- ----------------------------------------------------------------------------
-- 7a. 89 Transit Shortage / Theft Alerts linked to DISPATCH_ORDERS.dispatch_id
INSERT INTO AUDIT_LOG (
    audit_id, dispatch_id, username, action_type, old_value,
    new_value, operation, table_name, record_id
)
SELECT ROW_NUMBER() OVER (ORDER BY clean_row_id) AS audit_id,
       clean_row_id AS dispatch_id,
       USER,
       'THEFT_ALERT',
       'dispatched=' || dispatch_qty,
       'received=' || received_qty || ' (shortage=' || (dispatch_qty - received_qty) || ' bags)',
       'INSERT',
       'STOCK_RECEIPTS',
       TO_CHAR(clean_row_id)
FROM STG_CEMENT_CLEAN
WHERE theft_flag = 'Y';

-- 7b. 67 Raw Price Anomaly Repairs detected during Phase IV cleaning
INSERT INTO AUDIT_LOG (
    audit_id, dispatch_id, username, action_type, old_value,
    new_value, operation, table_name, record_id
)
SELECT 89 + ROW_NUMBER() OVER (ORDER BY clean_row_id) AS audit_id,
       NULL AS dispatch_id,
       USER,
       'PRICE_CORRECT',
       'raw_price=' || TO_CHAR(raw_unit_price, '990.99'),
       'enforced_rwf=8500.00',
       'UPDATE',
       'DAILY_SALES',
       TO_CHAR(clean_row_id)
FROM STG_CEMENT_CLEAN
WHERE price_anomaly_flag = 'Y';

-- 7c. Batch ETL completion audit entry
INSERT INTO AUDIT_LOG (
    audit_id, dispatch_id, username, action_type, old_value,
    new_value, operation, table_name, record_id
)
VALUES (
    157, NULL, USER, 'SYSTEM_CLEAN', NULL,
    'Loaded 1,000 Kaggle rows into 7 normalized tables',
    'SYSTEM', 'ALL_TABLES', 'BATCH-2024'
);

COMMIT;

-- Gather fresh CBO statistics so index plans reflect actual loaded volumes
BEGIN
    DBMS_STATS.GATHER_SCHEMA_STATS(ownname => USER);
END;
/

PROMPT ====================================================================
PROMPT Target Table Row Counts After Phase IV Data Load:
PROMPT ====================================================================
SELECT 'DEALER'                  AS table_name, COUNT(*) AS row_count FROM DEALER
UNION ALL SELECT 'CEMENT_PRODUCTS',        COUNT(*) FROM CEMENT_PRODUCTS
UNION ALL SELECT 'DISPATCH_ORDERS',        COUNT(*) FROM DISPATCH_ORDERS
UNION ALL SELECT 'STOCK_RECEIPTS',         COUNT(*) FROM STOCK_RECEIPTS
UNION ALL SELECT 'DAILY_SALES',            COUNT(*) FROM DAILY_SALES
UNION ALL SELECT 'MONTHLY_RECONCILIATION', COUNT(*) FROM MONTHLY_RECONCILIATION
UNION ALL SELECT 'AUDIT_LOG',              COUNT(*) FROM AUDIT_LOG;
