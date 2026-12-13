/* =============================================================================
   SCRIPT NAME: 04_views.sql
   STUDENT NAME: DUSHIMIMANA Emmanuel
   STUDENT ID:   20251SEN201
   GROUP:        Monday Grp I (mon)
   PROJECT NAME: cimerwaTrack (CIMERWA Cement Dealer Stock Reconciliation & Revenue Integrity System)
   INSTRUCTOR:   Eric Maniraguha
   COURSE:       INSY 8311 - Database Development with PL/SQL
   PHASE:        Phase IV - Tables, Data Loading and Validation (Task 6)
   =============================================================================
   PURPOSE:
   Creates four project views (exceeding the minimum of three):
   1. vw_dispatch_custody_report      (Reporting view joining 4 tables)
   2. vw_dealer_monthly_sales_summary (GROUP BY aggregation summary view)
   3. vw_audit_security_readonly      (Protected WITH READ ONLY view)
   4. vw_active_dealers_entry         (Protected WITH CHECK OPTION view)
   Note: View queries execute after data load in queries/01_analysis_queries.sql
   and a quick structure check runs below.
   ============================================================================= */

SET DEFINE OFF;
SET LINESIZE 180;
SET PAGESIZE 100;

PROMPT ====================================================================
PROMPT Phase IV - Task 6: Creating Views
PROMPT ====================================================================

-- 1. REPORTING VIEW: End-to-end dispatch-to-receipt custody & transit variance report
CREATE OR REPLACE VIEW vw_dispatch_custody_report AS
SELECT d.dispatch_id,
       d.dispatch_code,
       d.dispatch_date,
       dl.dealer_id,
       dl.dealer_name,
       dl.district_location,
       p.grade_code,
       d.driver_id,
       d.truck_plate,
       d.dispatch_qty,
       r.received_qty,
       (d.dispatch_qty - r.received_qty) AS transit_shortage_bags,
       r.delivery_days,
       r.received_date,
       r.receiver_id,
       r.theft_flag
FROM DISPATCH_ORDERS d
JOIN DEALER dl
  ON dl.dealer_id = d.dealer_id
JOIN CEMENT_PRODUCTS p
  ON p.product_id = d.product_id
JOIN STOCK_RECEIPTS r
  ON r.dispatch_id = d.dispatch_id;

-- 2. SUMMARY VIEW: Monthly sales bags, cash collected & promotion expense per dealer and grade
CREATE OR REPLACE VIEW vw_dealer_monthly_sales_summary AS
SELECT dl.dealer_id,
       dl.dealer_name,
       dl.district_location,
       TO_CHAR(s.sale_date, 'YYYY-MM') AS sale_month,
       p.grade_code,
       COUNT(s.sale_id)                AS num_transactions,
       SUM(s.bags_sold)                AS total_bags_sold,
       ROUND(AVG(s.unit_price), 2)     AS avg_selling_price_rwf,
       SUM(s.total_cash)               AS total_cash_rwf,
       SUM(s.promotion_cost)           AS total_promo_cost_rwf
FROM DAILY_SALES s
JOIN DEALER dl
  ON dl.dealer_id = s.dealer_id
JOIN CEMENT_PRODUCTS p
  ON p.product_id = s.product_id
GROUP BY dl.dealer_id,
         dl.dealer_name,
         dl.district_location,
         TO_CHAR(s.sale_date, 'YYYY-MM'),
         p.grade_code;

-- 3. PROTECTED VIEW (WITH READ ONLY): Protects audit integrity so clerks/auditors
--    can inspect security alerts without ever updating, inserting, or deleting logs.
CREATE OR REPLACE VIEW vw_audit_security_readonly AS
SELECT audit_id,
       dispatch_id,
       username,
       action_type,
       old_value,
       new_value,
       operation,
       table_name,
       record_id,
       log_timestamp
FROM AUDIT_LOG
WITH READ ONLY CONSTRAINT ck_vw_audit_readonly;

-- 4. PROTECTED VIEW (WITH CHECK OPTION): Restricts dealer storefront data entry to
--    ACTIVE dealers only, blocking any insert/update that changes status away from ACTIVE.
CREATE OR REPLACE VIEW vw_active_dealers_entry AS
SELECT dealer_id,
       dealer_name,
       district_location,
       official_bag_price_rwf,
       status
FROM DEALER
WHERE status = 'ACTIVE'
WITH CHECK OPTION CONSTRAINT ck_vw_active_dealers_chk;

PROMPT ====================================================================
PROMPT Verifying Created Views in USER_VIEWS
PROMPT ====================================================================
COLUMN view_name FORMAT A34 HEADING "View Name"
COLUMN read_only FORMAT A10 HEADING "Read Only"

SELECT view_name, read_only
FROM user_views
WHERE view_name IN (
    'VW_DISPATCH_CUSTODY_REPORT',
    'VW_DEALER_MONTHLY_SALES_SUMMARY',
    'VW_AUDIT_SECURITY_READONLY',
    'VW_ACTIVE_DEALERS_ENTRY'
)
ORDER BY view_name;
