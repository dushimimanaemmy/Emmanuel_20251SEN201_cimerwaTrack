# Phase V — PL/SQL Development Design & Testing Architecture

**Course:** INSY 8311 — Database Development with PL/SQL  
**Instructor:** Eric Maniraguha (AUCA)  
**Student Name:** DUSHIMIMANA Emmanuel | **Student ID:** 20251SEN201  
**Group:** Monday Grp I (`mon`)  
**Project:** CIMERWA Cement Dealer Stock Reconciliation and Revenue Integrity System (`cimerwaTrack`)  
**Target PDB & Schema:** `MON_20251SEN201_EMMANUEL_CD_DB` / `EMMANUEL_ADMIN`

---

## 1. Design Questions Answered (Before Implementation)

### Q1. Which business problem does each of your procedures and functions solve, and why should that logic live in the database rather than in the application?
* **Functions (`plsql/functions/`):**
  1. `fn_get_official_bag_price`: Looks up a dealership's regulated CIMERWA bag price (`DEALER.official_bag_price_rwf`) and verifies the outlet is `'ACTIVE'`.
  2. `fn_validate_sale_price`: Validates storefront counter selling prices against the official regulated price (`VALID`, `PRICE_TOO_LOW`, `PRICE_TOO_HIGH`), preventing cashiers from under-pricing or skimming.
  3. `fn_calculate_stock_gap`: Calculates month-end physical inventory leakage: `(opening_stock + total_received) - (total_sold + physical_floor_count)`.
  4. `fn_calculate_revenue_gap`: Calculates month-end cash variance against verified bank deposits: `(total_sold * official_price) - bank_deposit_amount`.
* **Procedures (`plsql/procedures/` & `plsql/packages/`):**
  1. `sp_record_dispatch_order`: Logs factory warehouse cement dispatches (`DISPATCH_ORDERS`) and writes a custody audit entry (`AUDIT_LOG`).
  2. `sp_record_stock_receipt`: Records dealership offloading counts (`STOCK_RECEIPTS`), enforces `received_qty <= dispatch_qty`, automatically sets `theft_flag = 'Y'` on transit shortages, and logs a `THEFT_ALERT`.
  3. `sp_record_daily_sale`: Validates retail counter sales (`DAILY_SALES`), blocks tampered off-price sales, and accumulates shift cash via an `IN OUT` running total parameter.
  4. `sp_reconcile_dealer_month` & `pkg_cimerwa_reconciliation.sp_run_monthly_recon_bulk`: Uses an **explicit cursor + `BULK COLLECT` + `FORALL`** to compute monthly stock and revenue gaps across all dealerships in `MONTHLY_RECONCILIATION`.
* **Why in the database?**  
  Centralizing pricing rules, transit theft detection, and reconciliation math inside Oracle PL/SQL ensures that **every** client (Streamlit UI, SQL Developer, or future mobile app) is bound by the exact same rules—nobody can bypass validation or insert phantom stock directly via SQL. It also minimizes network round-trips during 1,000-row monthly reconciliations.

---

### Q2. How will your code keep working if the data type or size of a column changes later?
Every subprogram parameter, local variable, and record buffer is anchored directly to the physical Phase IV tables using **`%TYPE`** and **`%ROWTYPE`** (for example: `DEALER.dealer_id%TYPE`, `DEALER.official_bag_price_rwf%TYPE`, `DISPATCH_ORDERS.dispatch_qty%TYPE`, and `MONTHLY_RECONCILIATION%ROWTYPE`). If `dealer_id` expands from `VARCHAR2(15)` to `VARCHAR2(30)` or `official_bag_price_rwf` increases from `NUMBER(10,2)` to `NUMBER(12,2)`, PL/SQL automatically adapts on recompile with zero code edits.

---

### Q3. Which values in your code might change in the future, and how will you avoid writing them directly into the code?
* **Values that change over time:** Official bag price per district (`8,500 RWF`), bulk cursor batch size (`100`), status labels (`ACTIVE`, `DISCREPANCY`, `BALANCED`), and tolerance thresholds.
* **How hardcoding is avoided:**
  1. District bag prices are always fetched dynamically from `DEALER.official_bag_price_rwf` via `fn_get_official_bag_price`—never hardcoded as `8500` inside sales or reconciliation logic.
  2. Operational constants (batch fetch limit `c_bulk_limit`, default bag weight `c_unit_weight_kg`, status codes `c_status_active`, `c_status_discrepancy`) are centralized as **package constants** in `pkg_cimerwa_reconciliation` specification so changing a threshold requires editing only one constant declaration.

---

### Q4. Which Oracle errors can each subprogram raise, and how will you turn them into messages a user can understand?
* **Predefined Oracle exceptions handled:**
  * `NO_DATA_FOUND` (missing `dealer_id`, `product_id`, or `dispatch_id`) $\rightarrow$ translated into clear business messages (e.g., `"Dealership ID not found in master register."`).
  * `DUP_VAL_ON_INDEX` (`ORA-00001` duplicate waybill or duplicate monthly reconciliation) $\rightarrow$ translated into `"Duplicate record detected for this dealership/month."`.
  * `VALUE_ERROR` / `INVALID_NUMBER` $\rightarrow$ translated into `"Invalid numeric quantity or format supplied."`.
  * `OTHERS` $\rightarrow$ logged/reported with `SQLCODE` and `SQLERRM` for diagnosis without crashing silently.
* **User-defined exceptions (`PRAGMA EXCEPTION_INIT` / `RAISE_APPLICATION_ERROR` `-20001`..`-20099`):**
  * `-20001`: Dealership is `SUSPENDED` or `INACTIVE`.
  * `-20002`: Invalid quantity (`<= 0`, or `received_qty > dispatch_qty`).
  * `-20003`: Price tampering detected (`unit_price` differs from `DEALER.official_bag_price_rwf`).
  * `-20004`: Invalid `YYYY-MM` reconciliation month format.

---

### Q5. Where should each `COMMIT` happen: inside the procedure or in the program that calls it? Why?
**In the calling program (caller-controlled transactions), NOT inside individual procedures.**  
A single business workflow often spans multiple procedures (for example, recording a dispatch via `sp_record_dispatch_order` and then immediately recording its receipt via `sp_record_stock_receipt`). If `sp_record_dispatch_order` issued an internal `COMMIT`, a failure in `sp_record_stock_receipt` could never roll back the first step, leaving partial/orphaned workflow state. Keeping `COMMIT` and `ROLLBACK` in the caller (with `SAVEPOINT` inside compound flows) guarantees **all-or-nothing atomicity**. *(Exception: `PRAGMA AUTONOMOUS_TRANSACTION` is used only when persisting security violation logs like `PRICE_REJECT` even when the main invalid sale is rolled back.)*

---

### Q6. What does each window-function result tell you about your business, and what decision could someone make from it?
1. **Shortage & Leakage Ranking (`RANK()` / `DENSE_RANK()`):** Ranks the 10 dealerships by total transit bag shortages and revenue gaps $\rightarrow$ lets the **Owner** dispatch field auditors immediately to the top 2–3 highest-risk dealerships.
2. **Running Cumulative Revenue & Bags (`SUM() OVER`):** Shows cumulative RWF cash and bag volume across `2024-01`..`2024-10` per dealer $\rightarrow$ helps **CIMERWA Management** identify seasonal demand acceleration and adjust factory stock allocations.
3. **Month-over-Month Variance (`LAG()`):** Compares each dealer's current-month sales and `revenue_gap` against the prior month $\rightarrow$ flags sudden unexplained dips in bank deposits for immediate cashier audit.
4. **Route Cost & Delivery Benchmark (`AVG() OVER` & `PERCENT_RANK()`):** Compares each shipment's `transport_cost` and `delivery_days` against its district average $\rightarrow$ reveals suspiciously slow trucks (`delivery_days` above district mean) that correlate with transit bag siphoning.

---

### Q7. How will you prove that every object you created compiled without errors?
By executing `tests/01_compile_check.sql`, which queries:
1. `user_objects` for all `FUNCTION`, `PROCEDURE`, `PACKAGE`, and `PACKAGE BODY` objects confirming **`STATUS = 'VALID'`** for every single object.
2. `user_errors` confirming **`0` compilation errors**.

---

### Q8. What naming convention will you use for procedures, functions, packages, cursors, exceptions, parameters and variables, and why does a convention matter?
| Object / Identifier | Prefix | Example |
|---|---|---|
| Stored Procedure | `sp_` | `sp_record_dispatch_order` |
| Stored Function | `fn_` | `fn_validate_sale_price` |
| Package | `pkg_` | `pkg_cimerwa_reconciliation` |
| Explicit Cursor | `c_` | `c_dealer_monthly_stats` |
| Constant | `gc_` / `c_` | `c_bulk_limit` |
| User-Defined Exception | `e_` | `e_price_tampering` |
| Parameter (`IN` / `OUT` / `IN OUT`) | `p_` | `p_dealer_id`, `p_total_cash` |
| Local Variable | `v_` | `v_official_price` |
| Record / Table Collection Type | `t_` | `t_recon_tab` |

A consistent naming convention prevents PL/SQL identifier collisions with SQL column names (e.g., `p_dealer_id` vs `dealer_id` in `WHERE dealer_id = p_dealer_id`), makes code immediately readable to teammates/auditors, and prevents subtle scoping bugs.

---

## 2. Testing Questions Answered

1. **Normal inputs that should succeed:** Valid active dealer (`DLR-001`), valid cement grade (`PRD-001`), positive `dispatch_qty` (`200`), `received_qty <= dispatch_qty` (`190` shortage or `200` intact), exact official price (`8500`), and valid `YYYY-MM` (`2024-11`).
2. **Edge cases on business boundaries:**
   * `received_qty = 0` (total truck loss: `0 >= 0` allowed, triggers `theft_flag = 'Y'` for `100%` loss).
   * `received_qty = dispatch_qty` (zero shortage: `theft_flag = 'N'`).
   * `promotion_cost = 0` (`>= 0` boundary allowed).
   * `opening_stock = 0` and `bank_deposit_amount = 0`.
3. **Invalid inputs that must be rejected:**
   * Missing/inactive dealer (`DLR-999` or `SUSPENDED`) $\rightarrow$ `-20001` / `NO_DATA_FOUND`.
   * `received_qty > dispatch_qty` (receiving more bags than dispatched) $\rightarrow$ `-20002`.
   * Tampered counter price (`7,000 RWF` instead of `8,500 RWF`) $\rightarrow$ `-20003`.
   * Non-positive `bags_sold <= 0` or `dispatch_qty <= 0` $\rightarrow$ `-20002`.
4. **How tests are recorded (`tests/02_plsql_unit_tests.sql`):** Every test prints `[PASS]` or `[FAIL]` alongside **`Expected:`** and **`Actual:`** values so any reviewer can verify behavior line-by-line.
5. **Proving partial-failure rollback (`tests/03_transaction_rollback_test.sql`):** Records initial row counts of `DISPATCH_ORDERS` and `STOCK_RECEIPTS`, sets `SAVEPOINT sp_atomic_flow`, executes Step 1 (`sp_record_dispatch_order` succeeds), intentionally fails Step 2 (`sp_record_stock_receipt` with `received_qty > dispatch_qty`), executes `ROLLBACK TO sp_atomic_flow`, and proves final row counts match the initial counts identically.
