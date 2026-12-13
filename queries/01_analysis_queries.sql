/* =============================================================================
   SCRIPT NAME: 01_analysis_queries.sql
   STUDENT NAME: DUSHIMIMANA Emmanuel
   STUDENT ID:   20251SEN201
   GROUP:        Monday Grp I (mon)
   PROJECT NAME: cimerwaTrack (CIMERWA Cement Dealer Stock Reconciliation & Revenue Integrity System)
   INSTRUCTOR:   Eric Maniraguha
   COURSE:       INSY 8311 - Database Development with PL/SQL
   PHASE:        Phase IV - Tables, Data Loading and Validation (Tasks 5, 6 & 10)
   =============================================================================
   PURPOSE:
   Executes analytical SQL queries across the loaded 1,000-row dataset:
     1. Multi-table JOIN: Top transit theft / shortage incidents
     2. GROUP BY: Dealer sales volume, cash collected, and transit loss summary
     3. Subqueries: Dealers exceeding average transit bag shortages & discrepancy months
     4. View queries: Outputs from all 4 Phase IV views
     5. Post-load EXPLAIN PLAN verifying index scan on DAILY_SALES
   ============================================================================= */

SET DEFINE OFF;
SET LINESIZE 180;
SET PAGESIZE 100;

PROMPT ====================================================================
PROMPT Query 1 (Multi-Table JOIN): Top 10 Transit Shortage Incidents
PROMPT ====================================================================
COLUMN dispatch_code FORMAT A16 HEADING "Waybill Code"
COLUMN dealer_name   FORMAT A30 HEADING "Dealership"
COLUMN grade_code    FORMAT A8  HEADING "Grade"
COLUMN driver_id     FORMAT A8  HEADING "Driver"

SELECT d.dispatch_code,
       dl.dealer_name,
       p.grade_code,
       d.driver_id,
       d.dispatch_qty,
       r.received_qty,
       (d.dispatch_qty - r.received_qty) AS shortage_bags,
       r.theft_flag
FROM DISPATCH_ORDERS d
JOIN DEALER dl          ON dl.dealer_id = d.dealer_id
JOIN CEMENT_PRODUCTS p  ON p.product_id = d.product_id
JOIN STOCK_RECEIPTS r   ON r.dispatch_id = d.dispatch_id
WHERE r.theft_flag = 'Y'
ORDER BY (d.dispatch_qty - r.received_qty) DESC, d.dispatch_id
FETCH FIRST 10 ROWS ONLY;

PROMPT ====================================================================
PROMPT Query 2 (GROUP BY): Dealership Revenue & Stock Custody Summary
PROMPT ====================================================================
COLUMN district_location FORMAT A22 HEADING "District"

SELECT dl.dealer_id,
       dl.dealer_name,
       dl.district_location,
       COUNT(s.sale_id)         AS sale_tx_count,
       SUM(s.bags_sold)         AS total_bags_sold,
       SUM(s.total_cash)        AS total_cash_rwf,
       SUM(s.promotion_cost)    AS total_promo_rwf
FROM DEALER dl
JOIN DAILY_SALES s ON s.dealer_id = dl.dealer_id
GROUP BY dl.dealer_id, dl.dealer_name, dl.district_location
ORDER BY total_cash_rwf DESC;

PROMPT ====================================================================
PROMPT Query 3 (Subquery): Dealers With Above-Average Transit Bag Shortages
PROMPT ====================================================================
SELECT dl.dealer_id,
       dl.dealer_name,
       SUM(d.dispatch_qty - r.received_qty) AS dealer_shortage_bags,
       COUNT(CASE WHEN r.theft_flag = 'Y' THEN 1 END) AS theft_incidents
FROM DEALER dl
JOIN DISPATCH_ORDERS d ON d.dealer_id = dl.dealer_id
JOIN STOCK_RECEIPTS r  ON r.dispatch_id = d.dispatch_id
GROUP BY dl.dealer_id, dl.dealer_name
HAVING SUM(d.dispatch_qty - r.received_qty) > (
    SELECT AVG(dealer_tot)
    FROM (
        SELECT SUM(d2.dispatch_qty - r2.received_qty) AS dealer_tot
        FROM DISPATCH_ORDERS d2
        JOIN STOCK_RECEIPTS r2 ON r2.dispatch_id = d2.dispatch_id
        GROUP BY d2.dealer_id
    )
)
ORDER BY dealer_shortage_bags DESC;

PROMPT ====================================================================
PROMPT Query 4 (Views): Testing All Four Phase IV Views
PROMPT ====================================================================
PROMPT === 4a. Reporting View (vw_dispatch_custody_report - first 5 rows) ===
SELECT dispatch_code, dealer_name, grade_code, dispatch_qty, received_qty, transit_shortage_bags, theft_flag
FROM vw_dispatch_custody_report
ORDER BY dispatch_id
FETCH FIRST 5 ROWS ONLY;

PROMPT === 4b. Summary View (vw_dealer_monthly_sales_summary - top 8 rows) ===
SELECT dealer_name, sale_month, grade_code, num_transactions, total_bags_sold, total_cash_rwf
FROM vw_dealer_monthly_sales_summary
ORDER BY sale_month, dealer_name, grade_code
FETCH FIRST 8 ROWS ONLY;

PROMPT === 4c. Read-Only Audit View (vw_audit_security_readonly - by action_type) ===
SELECT action_type, operation, COUNT(*) AS log_count
FROM vw_audit_security_readonly
GROUP BY action_type, operation
ORDER BY log_count DESC;

PROMPT === 4d. Check-Option View (vw_active_dealers_entry - active dealers) ===
SELECT dealer_id, dealer_name, district_location, official_bag_price_rwf, status
FROM vw_active_dealers_entry
ORDER BY dealer_id;

PROMPT ====================================================================
PROMPT Query 5: Post-Load Optimizer Execution Plan on DAILY_SALES Index
PROMPT ====================================================================
EXPLAIN PLAN SET STATEMENT_ID = 'POST_LOAD_IDX' FOR
SELECT dealer_id, sale_date, bags_sold, total_cash
FROM DAILY_SALES
WHERE dealer_id = 'DLR-001'
  AND sale_date BETWEEN DATE '2024-06-01' AND DATE '2024-06-30'
ORDER BY sale_date;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY('PLAN_TABLE', 'POST_LOAD_IDX', 'BASIC +COST'));
