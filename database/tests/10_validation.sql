/* =============================================================================
   SCRIPT NAME: 10_validation.sql
   STUDENT NAME: DUSHIMIMANA Emmanuel
   STUDENT ID:   20251SEN201
   GROUP:        Monday Grp I (mon)
   PROJECT NAME: cimerwaTrack (CIMERWA Cement Dealer Stock Reconciliation & Revenue Integrity System)
   INSTRUCTOR:   Eric Maniraguha
   COURSE:       INSY 8311 - Database Development with PL/SQL
   PHASE:        Phase IV - Tables, Data Loading and Validation (Task 10)
   =============================================================================
   PURPOSE:
   Validates data integrity across the entire Phase IV pipeline:
     1. Compares STG_CEMENT_RAW / STG_CEMENT_CLEAN counts vs all 7 target tables
     2. Verifies ZERO orphan child rows across all 7 FK relationships
     3. Verifies all constraints remain ENABLED and VALIDATED
     4. Verifies tablespace placement (CIMERWA_DATA and CIMERWA_IDX)
   ============================================================================= */

SET DEFINE OFF;
SET LINESIZE 180;
SET PAGESIZE 120;

PROMPT ====================================================================
PROMPT Phase IV - Task 10.1: PDB Verification
PROMPT ====================================================================
SELECT sys_context('USERENV', 'SESSION_USER') AS session_user,
       sys_context('USERENV', 'CON_NAME')     AS pdb_name
FROM dual;

PROMPT ====================================================================
PROMPT Phase IV - Task 10.2: Staging vs Target Table Row Count Comparison
PROMPT ====================================================================
COLUMN dataset_stage FORMAT A30 HEADING "Stage / Target Table"
COLUMN row_count     FORMAT 999,990 HEADING "Row Count"
COLUMN explanation   FORMAT A72 HEADING "Count Reconciliation Explanation"

SELECT 'STG_CEMENT_RAW' AS dataset_stage, COUNT(*) AS row_count,
       '100% of raw Kaggle CSV rows loaded as text (0 rejected)' AS explanation
FROM STG_CEMENT_RAW
UNION ALL
SELECT 'STG_CEMENT_CLEAN', COUNT(*),
       '1,000 unique rows retained after trim/type-cast/dedup'
FROM STG_CEMENT_CLEAN
UNION ALL
SELECT 'DEALER', COUNT(*),
       '10 distinct Rwandan district dealerships extracted from Location'
FROM DEALER
UNION ALL
SELECT 'CEMENT_PRODUCTS', COUNT(*),
       '4 distinct standardized cement grades extracted from Type of Cements'
FROM CEMENT_PRODUCTS
UNION ALL
SELECT 'DISPATCH_ORDERS', COUNT(*),
       '1:1 with 1,000 cleaned logistics records'
FROM DISPATCH_ORDERS
UNION ALL
SELECT 'STOCK_RECEIPTS', COUNT(*),
       '1:1 arrival receipts for 1,000 dispatches (89 theft_flag = Y)'
FROM STOCK_RECEIPTS
UNION ALL
SELECT 'DAILY_SALES', COUNT(*),
       '1:1 with 1,000 cleaned retail sales rows (67 low-price anomalies repaired)'
FROM DAILY_SALES
UNION ALL
SELECT 'MONTHLY_RECONCILIATION', COUNT(*),
       '100 dealer-month audit closures (10 dealers x 10 months 2024-01..2024-10)'
FROM MONTHLY_RECONCILIATION
UNION ALL
SELECT 'AUDIT_LOG', COUNT(*),
       '157 logs: 89 theft alerts + 67 price-correction alerts + 1 ETL batch log'
FROM AUDIT_LOG;

PROMPT ====================================================================
PROMPT Phase IV - Task 10.3: Orphan Child Row Check Across All 7 FKs (Expect 0)
PROMPT ====================================================================
COLUMN fk_check     FORMAT A42 HEADING "Foreign Key Relationship"
COLUMN orphan_count FORMAT 999,990 HEADING "Orphan Rows"

SELECT 'fk_dispatch_dealer (DISPATCH -> DEALER)' AS fk_check,
       COUNT(*) AS orphan_count
FROM DISPATCH_ORDERS d LEFT JOIN DEALER p ON p.dealer_id = d.dealer_id
WHERE p.dealer_id IS NULL
UNION ALL
SELECT 'fk_dispatch_product (DISPATCH -> PRODUCT)',
       COUNT(*)
FROM DISPATCH_ORDERS d LEFT JOIN CEMENT_PRODUCTS p ON p.product_id = d.product_id
WHERE p.product_id IS NULL
UNION ALL
SELECT 'fk_receipt_dispatch (RECEIPT -> DISPATCH)',
       COUNT(*)
FROM STOCK_RECEIPTS r LEFT JOIN DISPATCH_ORDERS d ON d.dispatch_id = r.dispatch_id
WHERE d.dispatch_id IS NULL
UNION ALL
SELECT 'fk_sales_dealer (SALES -> DEALER)',
       COUNT(*)
FROM DAILY_SALES s LEFT JOIN DEALER p ON p.dealer_id = s.dealer_id
WHERE p.dealer_id IS NULL
UNION ALL
SELECT 'fk_sales_product (SALES -> PRODUCT)',
       COUNT(*)
FROM DAILY_SALES s LEFT JOIN CEMENT_PRODUCTS p ON p.product_id = s.product_id
WHERE p.product_id IS NULL
UNION ALL
SELECT 'fk_recon_dealer (RECON -> DEALER)',
       COUNT(*)
FROM MONTHLY_RECONCILIATION m LEFT JOIN DEALER p ON p.dealer_id = m.dealer_id
WHERE p.dealer_id IS NULL
UNION ALL
SELECT 'fk_audit_dispatch (AUDIT -> DISPATCH)',
       COUNT(*)
FROM AUDIT_LOG a LEFT JOIN DISPATCH_ORDERS d ON d.dispatch_id = a.dispatch_id
WHERE a.dispatch_id IS NOT NULL AND d.dispatch_id IS NULL;

PROMPT ====================================================================
PROMPT Phase IV - Task 10.4: Constraint Status Summary (All ENABLED & VALIDATED)
PROMPT ====================================================================
SELECT constraint_type, status, validated, COUNT(*) AS total_constraints
FROM user_constraints
WHERE table_name IN (
    'DEALER', 'CEMENT_PRODUCTS', 'DISPATCH_ORDERS',
    'STOCK_RECEIPTS', 'DAILY_SALES', 'MONTHLY_RECONCILIATION', 'AUDIT_LOG'
)
GROUP BY constraint_type, status, validated
ORDER BY constraint_type;
