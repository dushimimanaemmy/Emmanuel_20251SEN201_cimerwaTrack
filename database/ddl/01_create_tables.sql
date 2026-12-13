/* =============================================================================
   SCRIPT NAME: 01_create_tables.sql
   STUDENT NAME: DUSHIMIMANA Emmanuel
   STUDENT ID:   20251SEN201
   GROUP:        Monday Grp I (mon)
   PROJECT NAME: cimerwaTrack (CIMERWA Cement Dealer Stock Reconciliation & Revenue Integrity System)
   INSTRUCTOR:   Eric Maniraguha
   COURSE:       INSY 8311 - Database Development with PL/SQL
   PHASE:        Phase IV - Tables, Data Loading and Validation (Task 3)
   =============================================================================
   PURPOSE:
   Creates all 7 normalized (3NF) core operational tables inside PDB
   mon_20251_emmanuel_cimerwa_db under tablespace CIMERWA_DATA, parent tables
   before child tables. Every NOT NULL constraint is explicitly named (nn_*)
   so zero system-generated SYS_C* names exist.
   ============================================================================= */

SET DEFINE OFF;
SET SERVEROUTPUT ON;
SET LINESIZE 180;
SET PAGESIZE 100;


COLUMN current_user FORMAT A22 HEADING "Session User"
COLUMN current_pdb  FORMAT A32 HEADING "Pluggable Database (PDB)"

SELECT sys_context('USERENV', 'SESSION_USER') AS current_user,
       sys_context('USERENV', 'CON_NAME')     AS current_pdb
FROM dual;

//PROMPT Cleaning up prior tables/views if re-running (child-to-parent order)

DECLARE
    PROCEDURE drop_obj(p_type VARCHAR2, p_name VARCHAR2) IS
    BEGIN
        EXECUTE IMMEDIATE 'DROP ' || p_type || ' ' || p_name ||
            CASE WHEN p_type = 'TABLE' THEN ' CASCADE CONSTRAINTS PURGE' ELSE '' END;
        DBMS_OUTPUT.PUT_LINE('Dropped existing ' || p_type || ': ' || p_name);
    EXCEPTION
        WHEN OTHERS THEN
            IF SQLCODE NOT IN (-942, -2443, -4043) THEN
                RAISE;
            END IF;
    END;
BEGIN
    drop_obj('VIEW',  'vw_dispatch_custody_report');
    drop_obj('VIEW',  'vw_dealer_monthly_sales_summary');
    drop_obj('VIEW',  'vw_audit_security_readonly');
    drop_obj('VIEW',  'vw_active_dealers_entry');
    drop_obj('TABLE', 'AUDIT_LOG');
    drop_obj('TABLE', 'MONTHLY_RECONCILIATION');
    drop_obj('TABLE', 'DAILY_SALES');
    drop_obj('TABLE', 'STOCK_RECEIPTS');
    drop_obj('TABLE', 'DISPATCH_ORDERS');
    drop_obj('TABLE', 'CEMENT_PRODUCTS');
    drop_obj('TABLE', 'DEALER');
END;
/


//PROMPT Creating PARENT Tables First (DEALER, CEMENT_PRODUCTS)


-- 1. DEALER (Parent entity - Authorized CIMERWA retail dealerships)
CREATE TABLE DEALER (
    dealer_id              VARCHAR2(15)   CONSTRAINT nn_dealer_id           NOT NULL,
    dealer_name            VARCHAR2(100)  CONSTRAINT nn_dealer_name         NOT NULL,
    district_location      VARCHAR2(60)   CONSTRAINT nn_dealer_district     NOT NULL,
    official_bag_price_rwf NUMBER(10,2)   DEFAULT 8500     CONSTRAINT nn_dealer_price  NOT NULL,
    status                 VARCHAR2(20)   DEFAULT 'ACTIVE' CONSTRAINT nn_dealer_status NOT NULL
) TABLESPACE cimerwa_data;

-- 2. CEMENT_PRODUCTS (Parent entity - Standardized CIMERWA cement grades)
CREATE TABLE CEMENT_PRODUCTS (
    product_id             VARCHAR2(15)   CONSTRAINT nn_prod_id             NOT NULL,
    grade_code             VARCHAR2(20)   CONSTRAINT nn_prod_grade_code     NOT NULL,
    cement_type_name       VARCHAR2(100)  CONSTRAINT nn_prod_type_name      NOT NULL,
    unit_weight_kg         NUMBER(5,2)    DEFAULT 50       CONSTRAINT nn_prod_weight   NOT NULL
) TABLESPACE cimerwa_data;

//PROMPT Creating CHILD Tables (Transactions, Reconciliation & Audit Trail)


-- 3. DISPATCH_ORDERS (Child of DEALER & CEMENT_PRODUCTS; Parent of STOCK_RECEIPTS & AUDIT_LOG)
CREATE TABLE DISPATCH_ORDERS (
    dispatch_id            NUMBER(10)     CONSTRAINT nn_disp_id             NOT NULL,
    product_id             VARCHAR2(15)   CONSTRAINT nn_disp_product_id     NOT NULL,
    dealer_id              VARCHAR2(15)   CONSTRAINT nn_disp_dealer_id      NOT NULL,
    driver_id              VARCHAR2(20)   CONSTRAINT nn_disp_driver_id      NOT NULL,
    dispatch_code          VARCHAR2(30)   CONSTRAINT nn_disp_code           NOT NULL,
    truck_plate            VARCHAR2(20)   CONSTRAINT nn_disp_truck_plate    NOT NULL,
    transport_cost         NUMBER(12,2)   CONSTRAINT nn_disp_transport_cost NOT NULL,
    dispatch_qty           NUMBER(10)     CONSTRAINT nn_disp_qty            NOT NULL,
    dispatch_date          DATE           CONSTRAINT nn_disp_date           NOT NULL
) TABLESPACE cimerwa_data;

-- 4. STOCK_RECEIPTS (Child of DISPATCH_ORDERS via ON DELETE CASCADE)
CREATE TABLE STOCK_RECEIPTS (
    receipt_id             NUMBER(10)     CONSTRAINT nn_rec_id              NOT NULL,
    dispatch_id            NUMBER(10)     CONSTRAINT nn_rec_dispatch_id     NOT NULL,
    received_qty           NUMBER(10)     CONSTRAINT nn_rec_qty             NOT NULL,
    delivery_days          NUMBER(3)      CONSTRAINT nn_rec_delivery_days   NOT NULL,
    received_date          DATE           CONSTRAINT nn_rec_date            NOT NULL,
    receiver_id            VARCHAR2(20)   CONSTRAINT nn_rec_receiver_id     NOT NULL,
    theft_flag             CHAR(1)        DEFAULT 'N'      CONSTRAINT nn_rec_theft_flag NOT NULL
) TABLESPACE cimerwa_data;

-- 5. DAILY_SALES (Child of DEALER & CEMENT_PRODUCTS)
CREATE TABLE DAILY_SALES (
    sale_id                NUMBER(10)     CONSTRAINT nn_sale_id             NOT NULL,
    dealer_id              VARCHAR2(15)   CONSTRAINT nn_sale_dealer_id      NOT NULL,
    product_id             VARCHAR2(15)   CONSTRAINT nn_sale_product_id     NOT NULL,
    sale_date              DATE           CONSTRAINT nn_sale_date           NOT NULL,
    bags_sold              NUMBER(10)     CONSTRAINT nn_sale_bags_sold      NOT NULL,
    unit_price             NUMBER(10,2)   CONSTRAINT nn_sale_unit_price     NOT NULL,
    total_cash             NUMBER(14,2)   CONSTRAINT nn_sale_total_cash     NOT NULL,
    promotion_cost         NUMBER(12,2)   DEFAULT 0        CONSTRAINT nn_sale_promo_cost NOT NULL
) TABLESPACE cimerwa_data;

-- 6. MONTHLY_RECONCILIATION (Child of DEALER)
CREATE TABLE MONTHLY_RECONCILIATION (
    recon_id               NUMBER(10)     CONSTRAINT nn_recon_id            NOT NULL,
    dealer_id              VARCHAR2(15)   CONSTRAINT nn_recon_dealer_id     NOT NULL,
    recon_month            VARCHAR2(7)    CONSTRAINT nn_recon_month         NOT NULL,
    opening_stock          NUMBER(12)     DEFAULT 0        CONSTRAINT nn_recon_open_stock NOT NULL,
    total_received         NUMBER(12)     DEFAULT 0        CONSTRAINT nn_recon_tot_rec    NOT NULL,
    total_sold             NUMBER(12)     DEFAULT 0        CONSTRAINT nn_recon_tot_sold   NOT NULL,
    physical_floor_count   NUMBER(12)     DEFAULT 0        CONSTRAINT nn_recon_phys_cnt   NOT NULL,
    bank_deposit_amount    NUMBER(14,2)   DEFAULT 0        CONSTRAINT nn_recon_bank_dep   NOT NULL,
    revenue_gap            NUMBER(14,2)   DEFAULT 0        CONSTRAINT nn_recon_rev_gap    NOT NULL,
    stock_gap              NUMBER(12)     DEFAULT 0        CONSTRAINT nn_recon_stock_gap  NOT NULL,
    recon_status           VARCHAR2(20)   DEFAULT 'PENDING' CONSTRAINT nn_recon_status   NOT NULL
) TABLESPACE cimerwa_data;

-- 7. AUDIT_LOG (Child of DISPATCH_ORDERS via nullable FK with ON DELETE SET NULL)
CREATE TABLE AUDIT_LOG (
    audit_id               NUMBER(10)     CONSTRAINT nn_audit_id            NOT NULL,
    dispatch_id            NUMBER(10)     NULL,
    username               VARCHAR2(50)   DEFAULT USER         CONSTRAINT nn_audit_username NOT NULL,
    action_type            VARCHAR2(30)   CONSTRAINT nn_audit_action_type   NOT NULL,
    old_value              VARCHAR2(200)  NULL,
    new_value              VARCHAR2(200)  CONSTRAINT nn_audit_new_value     NOT NULL,
    operation              VARCHAR2(15)   CONSTRAINT nn_audit_operation     NOT NULL,
    table_name             VARCHAR2(50)   CONSTRAINT nn_audit_table_name    NOT NULL,
    record_id              VARCHAR2(30)   CONSTRAINT nn_audit_record_id     NOT NULL,
    log_timestamp          TIMESTAMP      DEFAULT SYSTIMESTAMP CONSTRAINT nn_audit_timestamp NOT NULL
) TABLESPACE cimerwa_data;


//PROMPT Verifying Created Tables & Tablespace Assignment

COLUMN table_name      FORMAT A26 HEADING "Table Name"
COLUMN tablespace_name FORMAT A18 HEADING "Tablespace"

SELECT table_name, tablespace_name
FROM user_tables
WHERE table_name IN (
    'DEALER', 'CEMENT_PRODUCTS', 'DISPATCH_ORDERS',
    'STOCK_RECEIPTS', 'DAILY_SALES', 'MONTHLY_RECONCILIATION', 'AUDIT_LOG'
)
ORDER BY table_name;
