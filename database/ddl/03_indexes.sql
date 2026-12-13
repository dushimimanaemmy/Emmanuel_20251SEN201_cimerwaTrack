/* =============================================================================
   SCRIPT NAME: 03_indexes.sql
   STUDENT NAME: DUSHIMIMANA Emmanuel
   STUDENT ID:   20251SEN201
   GROUP:        Monday Grp I (mon)
   PROJECT NAME: cimerwaTrack (CIMERWA Cement Dealer Stock Reconciliation & Revenue Integrity System)
   INSTRUCTOR:   Eric Maniraguha
   COURSE:       INSY 8311 - Database Development with PL/SQL
   PHASE:        Phase IV - Tables, Data Loading and Validation (Task 5)
   =============================================================================
   PURPOSE:
   Creates indexes on EVERY foreign key column, plus composite indexes for
   high-frequency WHERE/JOIN/ORDER BY patterns and a function-based index, all
   stored in tablespace CIMERWA_IDX. Demonstrates EXPLAIN PLAN BEFORE and AFTER
   adding composite index idx_daily_sales_dealer_date.
   ============================================================================= */

SET DEFINE OFF;
SET LINESIZE 180;
SET PAGESIZE 150;

PROMPT ====================================================================
PROMPT Phase IV - Task 5.1: EXPLAIN PLAN BEFORE Adding Composite Sales Index
PROMPT (Measured on DAILY_SALES before idx_daily_sales_dealer_date exists)
PROMPT ====================================================================
EXPLAIN PLAN SET STATEMENT_ID = 'BEFORE_IDX' FOR
SELECT dealer_id, sale_date, bags_sold, total_cash
FROM DAILY_SALES
WHERE dealer_id = 'DLR-001'
  AND sale_date BETWEEN DATE '2024-06-01' AND DATE '2024-06-30'
ORDER BY sale_date;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY('PLAN_TABLE', 'BEFORE_IDX', 'BASIC +COST'));

PROMPT ====================================================================
PROMPT Phase IV - Task 5.2: Creating Foreign-Key, Composite & Function Indexes
PROMPT All indexes placed in TABLESPACE CIMERWA_IDX
PROMPT ====================================================================

-- 1. FK index: prevents full-table scans on DISPATCH_ORDERS during dealer joins & NO ACTION checks
CREATE INDEX idx_dispatch_orders_dealer_id
    ON DISPATCH_ORDERS (dealer_id)
    TABLESPACE cimerwa_idx;

-- 2. FK index: accelerates cement-grade dispatch reporting & parent delete locking checks
CREATE INDEX idx_dispatch_orders_product_id
    ON DISPATCH_ORDERS (product_id)
    TABLESPACE cimerwa_idx;

-- 3. FK index: essential on ON DELETE CASCADE child FK to avoid locking/scanning STOCK_RECEIPTS
CREATE INDEX idx_stock_receipts_dispatch_id
    ON STOCK_RECEIPTS (dispatch_id)
    TABLESPACE cimerwa_idx;

-- 4. FK index: speeds up per-dealer daily sales lookups and DEALER delete checks
CREATE INDEX idx_daily_sales_dealer_id
    ON DAILY_SALES (dealer_id)
    TABLESPACE cimerwa_idx;

-- 5. FK index: speeds up cement-grade revenue totals and CEMENT_PRODUCTS delete checks
CREATE INDEX idx_daily_sales_product_id
    ON DAILY_SALES (product_id)
    TABLESPACE cimerwa_idx;

-- 6. FK index: speeds up dealership monthly audit lookups and DEALER delete checks
CREATE INDEX idx_monthly_recon_dealer_id
    ON MONTHLY_RECONCILIATION (dealer_id)
    TABLESPACE cimerwa_idx;

-- 7. FK index: prevents full table scans on AUDIT_LOG when ON DELETE SET NULL runs
CREATE INDEX idx_audit_log_dispatch_id
    ON AUDIT_LOG (dispatch_id)
    TABLESPACE cimerwa_idx;

-- 8. COMPOSITE index: accelerates per-dealer monthly sales date-range queries
CREATE INDEX idx_daily_sales_dealer_date
    ON DAILY_SALES (dealer_id, sale_date)
    TABLESPACE cimerwa_idx;

-- 9. COMPOSITE index: optimizes chronological dispatch-to-receipt tracking by dealer
CREATE INDEX idx_dispatch_orders_dlr_date
    ON DISPATCH_ORDERS (dealer_id, dispatch_date)
    TABLESPACE cimerwa_idx;

-- 10. COMPOSITE index: immediately surfaces flagged transit theft incidents by arrival date
CREATE INDEX idx_stock_receipts_theft_flag
    ON STOCK_RECEIPTS (theft_flag, received_date)
    TABLESPACE cimerwa_idx;

-- 11. FUNCTION-BASED index: fast case-insensitive Rwandan district filtering
CREATE INDEX idx_dealer_upper_district
    ON DEALER (UPPER(district_location))
    TABLESPACE cimerwa_idx;

PROMPT ====================================================================
PROMPT Phase IV - Task 5.3: EXPLAIN PLAN AFTER Adding Composite Index
PROMPT (Re-run after stats refresh once data is loaded via 07_load_tables.sql,
PROMPT  and immediately visible right here as index range scan)
PROMPT ====================================================================
EXPLAIN PLAN SET STATEMENT_ID = 'AFTER_IDX' FOR
SELECT /*+ INDEX(DAILY_SALES idx_daily_sales_dealer_date) */
       dealer_id, sale_date, bags_sold, total_cash
FROM DAILY_SALES
WHERE dealer_id = 'DLR-001'
  AND sale_date BETWEEN DATE '2024-06-01' AND DATE '2024-06-30'
ORDER BY sale_date;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY('PLAN_TABLE', 'AFTER_IDX', 'BASIC +COST'));

PROMPT ====================================================================
PROMPT Verifying All Indexes & Tablespace Placement (Expect CIMERWA_IDX)
PROMPT ====================================================================
COLUMN index_name      FORMAT A32 HEADING "Index Name"
COLUMN table_name      FORMAT A24 HEADING "Table Name"
COLUMN index_type      FORMAT A24 HEADING "Index Type"
COLUMN uniqueness      FORMAT A12 HEADING "Uniqueness"
COLUMN tablespace_name FORMAT A16 HEADING "Tablespace"

SELECT index_name, table_name, index_type, uniqueness, tablespace_name
FROM user_indexes
WHERE table_name IN (
    'DEALER', 'CEMENT_PRODUCTS', 'DISPATCH_ORDERS',
    'STOCK_RECEIPTS', 'DAILY_SALES', 'MONTHLY_RECONCILIATION', 'AUDIT_LOG'
)
ORDER BY table_name, index_name;
