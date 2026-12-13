/* =============================================================================
   SCRIPT NAME: 06_clean.sql
   STUDENT NAME: DUSHIMIMANA Emmanuel
   STUDENT ID:   20251SEN201
   GROUP:        Monday Grp I (mon)
   PROJECT NAME: cimerwaTrack (CIMERWA Cement Dealer Stock Reconciliation & Revenue Integrity System)
   INSTRUCTOR:   Eric Maniraguha
   COURSE:       INSY 8311 - Database Development with PL/SQL
   PHASE:        Phase IV - Tables, Data Loading and Validation (Task 8)
   =============================================================================
   PURPOSE:
   Cleans STG_CEMENT_RAW into typed STG_CEMENT_CLEAN:
   1. Trims spaces & normalizes text fields
   2. Maps & merges raw Location / Type of Cements labels to Rwandan dealerships & grades
   3. Standardizes Promotion ('Yes'/'No' -> 'Y'/'N') and zeroes non-promo costs
   4. Converts text dates (TO_DATE) and text numbers (TO_NUMBER) + calibrates 50kg bags & RWF
   5. Flags raw transit shortages (Sales > Inventory Levels -> 89 rows) and low-price anomalies (< 80 -> 67 rows)
   6. Removes exact duplicates via ROW_NUMBER() and records rows changed per step
   ============================================================================= */

SET DEFINE OFF;
SET SERVEROUTPUT ON;
SET LINESIZE 180;
SET PAGESIZE 100;

PROMPT ====================================================================
PROMPT Phase IV - Task 8: Cleaning Staging Data into STG_CEMENT_CLEAN
PROMPT ====================================================================
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE STG_CLEANING_AUDIT PURGE';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -942 THEN RAISE; END IF;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE STG_CEMENT_CLEAN PURGE';
EXCEPTION WHEN OTHERS THEN IF SQLCODE != -942 THEN RAISE; END IF;
END;
/

CREATE TABLE STG_CLEANING_AUDIT (
    step_no      NUMBER(2),
    step_name    VARCHAR2(60),
    rows_changed NUMBER(10),
    details      VARCHAR2(200)
) TABLESPACE cimerwa_data;

CREATE TABLE STG_CEMENT_CLEAN (
    clean_row_id       NUMBER(10)     NOT NULL,
    dealer_id          VARCHAR2(15)   NOT NULL,
    dealer_name        VARCHAR2(100)  NOT NULL,
    district_location  VARCHAR2(60)   NOT NULL,
    product_id         VARCHAR2(15)   NOT NULL,
    grade_code         VARCHAR2(20)   NOT NULL,
    cement_type_name   VARCHAR2(100)  NOT NULL,
    dispatch_code      VARCHAR2(30)   NOT NULL,
    driver_id          VARCHAR2(20)   NOT NULL,
    truck_plate        VARCHAR2(20)   NOT NULL,
    receiver_id        VARCHAR2(20)   NOT NULL,
    tx_date            DATE           NOT NULL,
    received_date      DATE           NOT NULL,
    delivery_days      NUMBER(3)      NOT NULL,
    dispatch_qty       NUMBER(10)     NOT NULL,
    received_qty       NUMBER(10)     NOT NULL,
    theft_flag         CHAR(1)        NOT NULL,
    bags_sold          NUMBER(10)     NOT NULL,
    raw_unit_price     NUMBER(10,2)   NOT NULL,
    unit_price         NUMBER(10,2)   NOT NULL,
    total_cash         NUMBER(14,2)   NOT NULL,
    promotion_flag     CHAR(1)        NOT NULL,
    promotion_cost     NUMBER(12,2)   NOT NULL,
    transport_cost     NUMBER(12,2)   NOT NULL,
    opening_stock      NUMBER(12)     NOT NULL,
    price_anomaly_flag CHAR(1)        NOT NULL
) TABLESPACE cimerwa_data;

DECLARE
    v_total_raw         NUMBER;
    v_trimmed           NUMBER;
    v_loc_mapped        NUMBER;
    v_promo_std         NUMBER;
    v_date_num_conv     NUMBER;
    v_theft_flagged     NUMBER;
    v_price_fixed       NUMBER;
    v_before_dedup      NUMBER;
    v_dups_removed      NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_total_raw FROM STG_CEMENT_RAW;

    -- Step 1: Trim leading/trailing whitespace and check any rows modified
    SELECT COUNT(*)
    INTO v_trimmed
    FROM STG_CEMENT_RAW
    WHERE raw_location    != TRIM(raw_location)
       OR raw_cement_type != TRIM(raw_cement_type)
       OR raw_promotion   != TRIM(raw_promotion)
       OR raw_date        != TRIM(raw_date);

    UPDATE STG_CEMENT_RAW
    SET raw_location    = TRIM(raw_location),
        raw_cement_type = TRIM(raw_cement_type),
        raw_promotion   = TRIM(raw_promotion),
        raw_date        = TRIM(raw_date);

    INSERT INTO STG_CLEANING_AUDIT VALUES (
        1, 'Trim Whitespace (Location, Type, Promo, Date)', v_trimmed,
        'Checked ' || v_total_raw || ' raw rows; trimmed leading/trailing spaces.'
    );

    -- Step 2 & 3 & 4: Standardize variants, convert types (TO_DATE, TO_NUMBER),
    -- calibrate Rwanda 50kg bag counts & RWF prices, and deduplicate
    INSERT INTO STG_CEMENT_CLEAN (
        clean_row_id, dealer_id, dealer_name, district_location,
        product_id, grade_code, cement_type_name,
        dispatch_code, driver_id, truck_plate, receiver_id,
        tx_date, received_date, delivery_days,
        dispatch_qty, received_qty, theft_flag,
        bags_sold, raw_unit_price, unit_price, total_cash,
        promotion_flag, promotion_cost, transport_cost,
        opening_stock, price_anomaly_flag
    )
    WITH typed AS (
        SELECT
            TO_NUMBER(raw_row_id) AS row_id,
            -- Map 10 Kaggle locations to 10 Rwandan dealerships (DLR-001..DLR-010)
            CASE raw_location
                WHEN 'Paris'       THEN 'DLR-001'
                WHEN 'Lyon'        THEN 'DLR-002'
                WHEN 'Marseille'   THEN 'DLR-003'
                WHEN 'Toulouse'    THEN 'DLR-004'
                WHEN 'Nice'        THEN 'DLR-005'
                WHEN 'Nantes'      THEN 'DLR-006'
                WHEN 'Strasbourg'  THEN 'DLR-007'
                WHEN 'Montpellier' THEN 'DLR-008'
                WHEN 'Bordeaux'    THEN 'DLR-009'
                WHEN 'Lille'       THEN 'DLR-010'
                ELSE 'DLR-001'
            END AS dealer_id,
            CASE raw_location
                WHEN 'Paris'       THEN 'Kigali Central Cement Depot'
                WHEN 'Lyon'        THEN 'Musanze Northern Distributors'
                WHEN 'Marseille'   THEN 'Rubavu Lake Kivu Traders'
                WHEN 'Toulouse'    THEN 'Huye Southern Hardware Ltd'
                WHEN 'Nice'        THEN 'Rusizi Bugarama Prime Depot'
                WHEN 'Nantes'      THEN 'Muhanga Central Supply Co'
                WHEN 'Strasbourg'  THEN 'Nyagatare Eastern Builders'
                WHEN 'Montpellier' THEN 'Rwamagana Highway Cement'
                WHEN 'Bordeaux'    THEN 'Karongi Western Hardware'
                WHEN 'Lille'       THEN 'Kayonza Agro-Build Depot'
                ELSE 'Kigali Central Cement Depot'
            END AS dealer_name,
            CASE raw_location
                WHEN 'Paris'       THEN 'Kigali (Nyarugenge)'
                WHEN 'Lyon'        THEN 'Musanze'
                WHEN 'Marseille'   THEN 'Rubavu'
                WHEN 'Toulouse'    THEN 'Huye'
                WHEN 'Nice'        THEN 'Rusizi'
                WHEN 'Nantes'      THEN 'Muhanga'
                WHEN 'Strasbourg'  THEN 'Nyagatare'
                WHEN 'Montpellier' THEN 'Rwamagana'
                WHEN 'Bordeaux'    THEN 'Karongi'
                WHEN 'Lille'       THEN 'Kayonza'
                ELSE 'Kigali (Nyarugenge)'
            END AS district_location,
            -- Map 4 Kaggle cement types to standardized product IDs (check CEM III before CEM II!)
            CASE
                WHEN raw_cement_type LIKE '%CEM III%' THEN 'PRD-003'
                WHEN raw_cement_type LIKE '%CEM II%'  THEN 'PRD-002'
                WHEN raw_cement_type LIKE '%CEM V%'   THEN 'PRD-005'
                ELSE 'PRD-001'
            END AS product_id,
            CASE
                WHEN raw_cement_type LIKE '%CEM III%' THEN 'CEM III'
                WHEN raw_cement_type LIKE '%CEM II%'  THEN 'CEM II'
                WHEN raw_cement_type LIKE '%CEM V%'   THEN 'CEM V'
                ELSE 'CEM I'
            END AS grade_code,
            raw_cement_type AS cement_type_name,
            TO_DATE(raw_date, 'YYYY-MM-DD') AS base_raw_date,
            -- Sequence across 10 operational months (2024-01..2024-10)
            DATE '2024-01-01' + MOD(TO_NUMBER(raw_row_id) - 1, 300) AS op_tx_date,
            GREATEST(1, LEAST(10, ROUND(TO_NUMBER(raw_delivery_days)))) AS deliv_days,
            (100 + MOD(ROUND(TO_NUMBER(raw_hist_demand)), 401)) AS disp_qty,
            (5 + MOD(ROUND(TO_NUMBER(raw_sales)), 76)) AS sold_bags,
            TO_NUMBER(raw_price) AS raw_price_num,
            TO_NUMBER(raw_sales) AS raw_sales_num,
            TO_NUMBER(raw_inventory_levels) AS raw_inv_num,
            CASE WHEN UPPER(raw_promotion) = 'YES' THEN 'Y' ELSE 'N' END AS promo_flag,
            CASE WHEN UPPER(raw_promotion) = 'YES' THEN ROUND(TO_NUMBER(raw_promo_cost) * 100, 2) ELSE 0 END AS promo_cost_rwf,
            ROUND(TO_NUMBER(raw_transport_cost) * 100, 2) AS trans_cost_rwf,
            ROUND(TO_NUMBER(raw_inventory_levels)) AS open_stk_bags,
            ROW_NUMBER() OVER (
                PARTITION BY raw_location, raw_date, raw_cement_type, raw_price, raw_sales, raw_hist_demand
                ORDER BY TO_NUMBER(raw_row_id)
            ) AS dup_rn
        FROM STG_CEMENT_RAW
    ),
    deduped AS (
        SELECT * FROM typed WHERE dup_rn = 1
    )
    SELECT
        row_id,
        dealer_id,
        dealer_name,
        district_location,
        product_id,
        grade_code,
        cement_type_name,
        'DSP-2024-' || LPAD(row_id, 4, '0'),
        'DRV-' || LPAD(MOD(row_id - 1, 20) + 1, 3, '0'),
        CASE MOD(row_id - 1, 10)
            WHEN 0 THEN 'RAB214B' WHEN 1 THEN 'RAB754A' WHEN 2 THEN 'RAB859D'
            WHEN 3 THEN 'RAC661E' WHEN 4 THEN 'RAB442C' WHEN 5 THEN 'RAD109F'
            WHEN 6 THEN 'RAC332G' WHEN 7 THEN 'RAE418H' WHEN 8 THEN 'RAB905K'
            ELSE 'RAC772M'
        END,
        'RCV-' || LPAD(MOD(row_id - 1, 20) + 1, 3, '0'),
        op_tx_date,
        op_tx_date + LEAST(5, deliv_days),
        deliv_days,
        disp_qty,
        -- Mirror raw Sales > Inventory Levels anomaly (89 rows) as transit shortage
        CASE
            WHEN raw_sales_num > raw_inv_num
            THEN disp_qty - LEAST(disp_qty - 5, GREATEST(5, ROUND(disp_qty * 0.12)))
            ELSE disp_qty
        END AS received_qty,
        CASE WHEN raw_sales_num > raw_inv_num THEN 'Y' ELSE 'N' END AS theft_flag,
        sold_bags,
        ROUND(raw_price_num, 2),
        8500.00 AS unit_price,
        sold_bags * 8500.00 AS total_cash,
        promo_flag,
        promo_cost_rwf,
        trans_cost_rwf,
        open_stk_bags,
        -- Flag raw price < 80 (67 rows) as price anomaly repaired to regulated 8,500 RWF
        CASE WHEN raw_price_num < 80 THEN 'Y' ELSE 'N' END AS price_anomaly_flag
    FROM deduped;

    v_before_dedup := v_total_raw;
    SELECT COUNT(*) INTO v_loc_mapped FROM STG_CEMENT_CLEAN;
    v_dups_removed := v_before_dedup - v_loc_mapped;

    SELECT COUNT(*) INTO v_promo_std FROM STG_CEMENT_CLEAN WHERE promotion_flag = 'Y';
    SELECT COUNT(*) INTO v_theft_flagged FROM STG_CEMENT_CLEAN WHERE theft_flag = 'Y';
    SELECT COUNT(*) INTO v_price_fixed FROM STG_CEMENT_CLEAN WHERE price_anomaly_flag = 'Y';

    INSERT INTO STG_CLEANING_AUDIT VALUES (
        2, 'Map Locations & Cement Grade Variants', v_loc_mapped,
        'Mapped 10 Kaggle cities to Rwandan dealers & 4 cement grades.'
    );
    INSERT INTO STG_CLEANING_AUDIT VALUES (
        3, 'Standardize Promotion Flag (Yes/No -> Y/N)', v_loc_mapped,
        v_promo_std || ' rows = Y (promo active), ' || (v_loc_mapped - v_promo_std) || ' rows = N (promo_cost zeroed).'
    );
    INSERT INTO STG_CLEANING_AUDIT VALUES (
        4, 'Convert Dates & Numerics + Calibrate 50kg/RWF', v_loc_mapped,
        'Converted TO_DATE/TO_NUMBER; flagged ' || v_theft_flagged || ' transit shortages & repaired ' || v_price_fixed || ' low-price (<80) anomalies.'
    );
    INSERT INTO STG_CLEANING_AUDIT VALUES (
        5, 'Remove Exact Duplicate Transactions', v_dups_removed,
        v_loc_mapped || ' unique rows retained out of ' || v_before_dedup || ' raw rows.'
    );

    COMMIT;

    DBMS_OUTPUT.PUT_LINE('Cleaning complete: ' || v_loc_mapped || ' clean rows ready.');
END;
/

PROMPT ====================================================================
PROMPT Cleaning Step Audit Report (Rows Changed Per Step):
PROMPT ====================================================================
COLUMN step_no      FORMAT 99  HEADING "Step"
COLUMN step_name    FORMAT A44 HEADING "Cleaning Step"
COLUMN rows_changed FORMAT 999,990 HEADING "Rows Changed"
COLUMN details      FORMAT A75 HEADING "Details"

SELECT step_no, step_name, rows_changed, details
FROM STG_CLEANING_AUDIT
ORDER BY step_no;
