/* =============================================================================
   SCRIPT NAME: 01_window_analytics.sql
   STUDENT NAME: DUSHIMIMANA Emmanuel
   STUDENT ID:   20251SEN201
   GROUP:        Monday Grp I (mon)
   PROJECT NAME: cimerwaTrack (CIMERWA Cement Dealer Stock Reconciliation & Revenue Integrity System)
   INSTRUCTOR:   Eric Maniraguha
   COURSE:       INSY 8311 - Database Development with PL/SQL
   PHASE:        Phase V - PL/SQL Development (Window Function Analytics)
   =============================================================================
   PURPOSE:
   Four window-function analyses answering strategic cimerwaTrack questions:
     1. RANK() & DENSE_RANK(): Prioritize high-risk dealers by transit theft
     2. SUM() OVER (PARTITION BY ... ORDER BY ...): Running cumulative cash & bags
     3. LAG(): Month-over-month sales & revenue-gap spike detection
     4. AVG() OVER & PERCENT_RANK(): Route cost & delivery-delay outlier detection
   ============================================================================= */

SET DEFINE OFF;
SET LINESIZE 180;
SET PAGESIZE 100;

PROMPT ====================================================================
PROMPT Analysis 1 (RANK / DENSE_RANK): High-Risk Dealership Transit Theft Ranking
PROMPT Business Question: Which dealers lose the most cement bags in transit,
PROMPT and where should management deploy field auditors first?
PROMPT ====================================================================
SELECT dl.dealer_id,
       dl.dealer_name,
       dl.district_location,
       COUNT(CASE WHEN r.theft_flag = 'Y' THEN 1 END) AS theft_incidents,
       SUM(d.dispatch_qty - r.received_qty)          AS total_shortage_bags,
       RANK() OVER (ORDER BY SUM(d.dispatch_qty - r.received_qty) DESC)       AS shortage_rank,
       DENSE_RANK() OVER (ORDER BY SUM(d.dispatch_qty - r.received_qty) DESC) AS dense_risk_tier
FROM DEALER dl
JOIN DISPATCH_ORDERS d ON d.dealer_id = dl.dealer_id
JOIN STOCK_RECEIPTS r  ON r.dispatch_id = d.dispatch_id
GROUP BY dl.dealer_id, dl.dealer_name, dl.district_location
ORDER BY shortage_rank;

PROMPT ====================================================================
PROMPT Analysis 2 (SUM OVER): Cumulative Running Revenue & Bags Per Dealer
PROMPT Business Question: How does each dealership's cumulative RWF cash
PROMPT revenue grow month-by-month across 2024?
PROMPT ====================================================================
SELECT m.dealer_id,
       dl.dealer_name,
       m.recon_month,
       m.total_sold,
       m.bank_deposit_amount,
       SUM(m.total_sold) OVER (
           PARTITION BY m.dealer_id
           ORDER BY m.recon_month
           ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
       ) AS running_bags_sold,
       SUM(m.bank_deposit_amount) OVER (
           PARTITION BY m.dealer_id
           ORDER BY m.recon_month
           ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
       ) AS running_banked_rwf
FROM MONTHLY_RECONCILIATION m
JOIN DEALER dl ON dl.dealer_id = m.dealer_id
WHERE m.dealer_id IN ('DLR-001', 'DLR-003', 'DLR-005')
ORDER BY m.dealer_id, m.recon_month;

PROMPT ====================================================================
PROMPT Analysis 3 (LAG): Month-over-Month Sales & Revenue Gap Variance
PROMPT Business Question: Which dealers experienced sudden drops in banked
PROMPT sales or spikes in revenue_gap compared to the previous month?
PROMPT ====================================================================
SELECT dealer_id,
       recon_month,
       total_sold,
       LAG(total_sold, 1, 0) OVER (PARTITION BY dealer_id ORDER BY recon_month) AS prev_month_sold,
       (total_sold - LAG(total_sold, 1, 0) OVER (PARTITION BY dealer_id ORDER BY recon_month)) AS mom_bag_change,
       revenue_gap,
       LAG(revenue_gap, 1, 0) OVER (PARTITION BY dealer_id ORDER BY recon_month) AS prev_rev_gap
FROM MONTHLY_RECONCILIATION
WHERE dealer_id IN ('DLR-001', 'DLR-002')
ORDER BY dealer_id, recon_month;

PROMPT ====================================================================
PROMPT Analysis 4 (AVG OVER & PERCENT_RANK): Delivery Delay & Freight Outliers
PROMPT Business Question: Which flagged theft shipments took longer than
PROMPT their district average delivery time (possible road diversion)?
PROMPT ====================================================================
WITH route_metrics AS (
    SELECT d.dispatch_code,
           dl.district_location,
           d.driver_id,
           r.delivery_days,
           d.transport_cost,
           r.theft_flag,
           ROUND(AVG(r.delivery_days) OVER (PARTITION BY dl.district_location), 2) AS avg_district_days,
           ROUND(PERCENT_RANK() OVER (PARTITION BY dl.district_location ORDER BY d.transport_cost), 2) AS cost_pct_rank
    FROM DISPATCH_ORDERS d
    JOIN DEALER dl        ON dl.dealer_id = d.dealer_id
    JOIN STOCK_RECEIPTS r ON r.dispatch_id = d.dispatch_id
)
SELECT dispatch_code,
       district_location,
       driver_id,
       delivery_days,
       avg_district_days,
       transport_cost,
       cost_pct_rank,
       theft_flag
FROM route_metrics
WHERE theft_flag = 'Y'
  AND delivery_days > avg_district_days
ORDER BY delivery_days DESC, cost_pct_rank DESC
FETCH FIRST 12 ROWS ONLY;
