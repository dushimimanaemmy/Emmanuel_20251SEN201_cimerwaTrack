# Phase IV — Physical Data Dictionary, Table Justifications & Referential Integrity Rules

**Course:** INSY 8311 — Database Development with PL/SQL  
**Instructor:** Eric Maniraguha  
**Student Name:** DUSHIMIMANA Emmanuel | **Student ID:** 20251SEN201  
**Email:** `dushimimanaemmanuel92@gmail.com`  
**Group:** Monday Grp I (`mon`)  
**Project:** CIMERWA Cement Dealer Stock Reconciliation and Revenue Integrity System (`cimerwaTrack`)  
**PDB:** `mon_20251_emmanuel_cimerwa_db` | **Data Tablespace:** `cimerwa_data` | **Index Tablespace:** `cimerwa_idx`  
**ERD:** [docs/design/erd.png](erd.png) | **Editable Source:** [docs/design/erd.drawio](erd.drawio)

---

## 1. Table Definitions & Architectural Justifications (Task 2)

Every table below resides in the `cimerwa_data` tablespace, satisfies **Third Normal Form (3NF)**, and uses standardized Oracle naming conventions (`pk_<table>`, `fk_<child>_<parent>`, `uq_<table>_<col>`, `ck_<table>_<col>`).

---

### Table 1: `DEALER`
* **Purpose:** Stores authorized CIMERWA cement retail dealership branches operating across Rwandan districts, along with their regulated official selling price per 50 kg bag and operational status.
* **Normalization (3NF):** Isolated from the raw flat Kaggle dataset (`Location` repeated across all 1,000 rows) to eliminate partial dependencies in 2NF; every non-key attribute depends solely on `dealer_id`.
* **Keys:** Surrogate string primary key `dealer_id` (`'DLR-001'`–`'DLR-010'`) chosen because dealership names and district assignments can change without breaking historical dispatch/sales foreign keys; `dealer_name` is enforced `UNIQUE` (`uq_dealer_name`) to avoid duplicate branch onboarding.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| `dealer_id` | `VARCHAR2(15)` | No | `pk_dealer` (PK) | Surrogate identifier (`DLR-001`..`DLR-010`) uniquely identifying each branch independently of editable text names. |
| `dealer_name` | `VARCHAR2(100)` | No | `NOT NULL`, `uq_dealer_name` (UQ) | Official commercial dealership name; unique constraint prevents registering the same retail outlet twice. |
| `district_location` | `VARCHAR2(60)` | No | `NOT NULL` | Operating Rwandan district mapped from raw Kaggle `Location`; indexed via function-based index for district filtering. |
| `official_bag_price_rwf` | `NUMBER(10,2)` | No | `DEFAULT 8500`, `ck_dealer_official_price` (`> 0`) | Regulated CIMERWA retail price per 50 kg bag in RWF (`8,500`); `CHECK > 0` stops zero or negative pricing errors. |
| `status` | `VARCHAR2(20)` | No | `DEFAULT 'ACTIVE'`, `ck_dealer_status` (`IN ('ACTIVE','SUSPENDED','INACTIVE')`) | Tracks dealer eligibility so suspended outlets can be blocked from receiving dispatches or posting counter sales. |

---

### Table 2: `CEMENT_PRODUCTS`
* **Purpose:** Lookup catalog of standardized CIMERWA cement grades (`CEM I`, `CEM II`, `CEM III`, `CEM V`) sold across all dealer outlets.
* **Normalization (3NF):** Extracted from the repeating verbose `Type of Cements` column in the raw CSV (`1,000` occurrences across `4` unique grades) to eliminate update anomalies and transitive dependencies.
* **Keys:** Surrogate key `product_id` (`PRD-001`, `PRD-002`, `PRD-003`, `PRD-005`) keeps transactional foreign keys compact; both `grade_code` and `cement_type_name` carry `UNIQUE` constraints so duplicate product grades cannot be inserted.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| `product_id` | `VARCHAR2(15)` | No | `pk_cement_products` (PK) | Compact surrogate primary key referencing each standardized cement product grade. |
| `grade_code` | `VARCHAR2(20)` | No | `NOT NULL`, `uq_cement_products_grade` (UQ) | Short industry classification code (`CEM I`..`CEM V`) used in reports; unique per product. |
| `cement_type_name` | `VARCHAR2(100)` | No | `NOT NULL`, `uq_cement_products_name` (UQ) | Full official cement specification mapped from raw Kaggle `Type of Cements`; unique constraint prevents label duplication. |
| `unit_weight_kg` | `NUMBER(5,2)` | No | `DEFAULT 50`, `ck_cement_products_weight` (`> 0`) | Packaged weight per standard cement bag (`50 kg`); check rule guarantees positive physical weight. |

---

### Table 3: `DISPATCH_ORDERS`
* **Purpose:** Records every truckload cement shipment released from the CIMERWA factory warehouse to a delivery driver bound for a specific dealership (BPMN Swimlanes 1 & 2).
* **Normalization (3NF):** Separates warehouse outbound logistics from destination arrival verification (`STOCK_RECEIPTS`) and customer counter sales (`DAILY_SALES`), ensuring dispatch quantities and freight costs depend strictly on `dispatch_id`.
* **Keys:** Surrogate numeric `dispatch_id` (`1..1000`) provides fast numeric joins and indexing, while `dispatch_code` (`DSP-2024-0001`) carries a `UNIQUE` constraint (`uq_dispatch_orders_code`) matching physical warehouse waybills.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| `dispatch_id` | `NUMBER(10)` | No | `pk_dispatch_orders` (PK) | Numeric primary key uniquely identifying each factory shipment waybill. |
| `product_id` | `VARCHAR2(15)` | No | `NOT NULL`, `fk_dispatch_product` (FK → `CEMENT_PRODUCTS`) | Identifies the exact cement grade loaded on the truck (`NO ACTION` protects catalog integrity). |
| `dealer_id` | `VARCHAR2(15)` | No | `NOT NULL`, `fk_dispatch_dealer` (FK → `DEALER`) | Identifies the destination dealership (`NO ACTION` preserves dispatch history). |
| `driver_id` | `VARCHAR2(20)` | No | `NOT NULL` | Anonymised driver code (`DRV-001`..`DRV-020`) tracking custody during road transport while complying with PII anonymisation. |
| `dispatch_code` | `VARCHAR2(30)` | No | `NOT NULL`, `uq_dispatch_orders_code` (UQ) | Human-readable factory waybill code (`DSP-2024-0001`); unique constraint prevents duplicate waybill entry. |
| `truck_plate` | `VARCHAR2(20)` | No | `NOT NULL` | Commercial truck registration number verifying physical vehicle custody. |
| `transport_cost` | `NUMBER(12,2)` | No | `NOT NULL`, `ck_dispatch_transport_cost` (`>= 0`) | Freight haulage cost in RWF derived from Kaggle `Transportation Costs`; check constraint blocks negative costs. |
| `dispatch_qty` | `NUMBER(10)` | No | `NOT NULL`, `ck_dispatch_qty` (`> 0`) | Total 50 kg bags released at the factory depot; check constraint ensures zero-bag ghost dispatches cannot exist. |
| `dispatch_date` | `DATE` | No | `NOT NULL` | Calendar date the shipment left the CIMERWA warehouse, cleaned from raw text dates. |

---

### Table 4: `STOCK_RECEIPTS`
* **Purpose:** Records storefront unloading counts, transit delivery duration, and automated theft/shortage flags when a dispatched truck reaches the dealer warehouse (BPMN Swimlanes 3 & 5).
* **Normalization (3NF):** Isolated from `DISPATCH_ORDERS` to remove transitive dependencies on arrival timestamps and receiving clerks; `dealer_id` and computed `shortage_qty` (`dispatch_qty - received_qty`) are excluded from storage to avoid transitive/derived redundancy and can always be retrieved via join or view.
* **Keys:** Surrogate numeric `receipt_id` (`1..1000`) serves as PK; `dispatch_id` is `NOT NULL` and links with `ON DELETE CASCADE` (`fk_receipt_dispatch`) because an arrival receipt cannot exist without a parent dispatch order.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| `receipt_id` | `NUMBER(10)` | No | `pk_stock_receipts` (PK) | Numeric surrogate PK uniquely identifying each arrival inspection event. |
| `dispatch_id` | `NUMBER(10)` | No | `NOT NULL`, `fk_receipt_dispatch` (FK → `DISPATCH_ORDERS`, `ON DELETE CASCADE`) | Links receipt directly to its outbound shipment; cascades delete if a cancelled dispatch is removed. |
| `received_qty` | `NUMBER(10)` | No | `NOT NULL`, `ck_receipts_received_qty` (`>= 0`) | Actual bags physically counted by the receiving clerk; `>= 0` allows `0` in total-loss cases without negative numbers. |
| `delivery_days` | `NUMBER(3)` | No | `NOT NULL`, `ck_receipts_delivery_days` (`>= 0`) | Road transit duration in days mapped from Kaggle `Time Taken for Delivery (days)`. |
| `received_date` | `DATE` | No | `NOT NULL` | Date the cement truck arrived and was unloaded at the dealer store. |
| `receiver_id` | `VARCHAR2(20)` | No | `NOT NULL` | Anonymised receiving officer ID (`RCV-001`..`RCV-020`) enforcing staff accountability at offloading. |
| `theft_flag` | `CHAR(1)` | No | `DEFAULT 'N'`, `ck_receipts_theft_flag` (`IN ('Y','N')`) | Alerts management (`'Y'` = transit shortage detected, `'N'` = full delivery); restricts to valid binary flags. |

---

### Table 5: `DAILY_SALES`
* **Purpose:** Stores daily retail point-of-sale checkout transactions executed by storefront cashiers (BPMN Swimlane 4).
* **Normalization (3NF):** Separates retail counter cash outflows from wholesale incoming deliveries (`DISPATCH_ORDERS`) and aggregates (`MONTHLY_RECONCILIATION`); every column depends solely on `sale_id`.
* **Keys:** Surrogate numeric `sale_id` (`1..1000`) handles high-frequency retail sales efficiently without natural-key collisions when multiple customers purchase the same grade on the same day.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| `sale_id` | `NUMBER(10)` | No | `pk_daily_sales` (PK) | Surrogate primary key uniquely identifying every retail sales receipt. |
| `dealer_id` | `VARCHAR2(15)` | No | `NOT NULL`, `fk_sales_dealer` (FK → `DEALER`) | Dealership outlet processing the sale (`NO ACTION` preserves financial sales audit trail). |
| `product_id` | `VARCHAR2(15)` | No | `NOT NULL`, `fk_sales_product` (FK → `CEMENT_PRODUCTS`) | Cement grade sold (`NO ACTION` keeps historical product breakdown intact). |
| `sale_date` | `DATE` | No | `NOT NULL` | Calendar date of retail checkout, used in composite index `(dealer_id, sale_date)` for monthly billing. |
| `bags_sold` | `NUMBER(10)` | No | `NOT NULL`, `ck_sales_bags_sold` (`> 0`) | Count of 50 kg bags sold; check constraint prevents zero or negative dummy sales entries. |
| `unit_price` | `NUMBER(10,2)` | No | `NOT NULL`, `ck_sales_unit_price` (`> 0`) | Selling price per bag charged at counter; validated against `DEALER.official_bag_price_rwf`. |
| `total_cash` | `NUMBER(14,2)` | No | `NOT NULL`, `ck_sales_total_cash` (`>= 0`) | Total cash collected (`bags_sold * unit_price`); non-negative rule prevents negative cash corruption. |
| `promotion_cost` | `NUMBER(12,2)` | No | `DEFAULT 0`, `ck_sales_promo_cost` (`>= 0`) | Promotional expense mapped from Kaggle `Promotion Cost` (`0` when `Promotion = 'No'`). |

---

### Table 6: `MONTHLY_RECONCILIATION`
* **Purpose:** Month-end management audit ledger reconciling opening floor inventory, verified received stock, counter sales, physical warehouse floor counts, and verified bank deposits (BPMN Swimlane 6 — Owner Business).
* **Normalization (3NF):** Isolated from `DAILY_SALES` and `DISPATCH_ORDERS` so derived monthly summaries do not create repeating aggregates inside daily transactional tables.
* **Keys:** Surrogate numeric `recon_id` serves as PK, combined with composite `UNIQUE` constraint `uq_recon_dealer_month` on `(dealer_id, recon_month)` ensuring a dealership can never generate two conflicting audit closures for the same month.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| `recon_id` | `NUMBER(10)` | No | `pk_monthly_reconciliation` (PK) | Numeric PK uniquely identifying each monthly reconciliation statement. |
| `dealer_id` | `VARCHAR2(15)` | No | `NOT NULL`, `fk_recon_dealer` (FK → `DEALER`), `uq_recon_dealer_month` | Identifies the dealer audited (`NO ACTION` forbids deleting dealers with financial audit records). |
| `recon_month` | `VARCHAR2(7)` | No | `NOT NULL`, `uq_recon_dealer_month`, `ck_recon_month_fmt` | Billing period in `YYYY-MM` format; regex check enforces clean period formatting and composite UQ stops duplicate monthly audits. |
| `opening_stock` | `NUMBER(12)` | No | `DEFAULT 0`, `ck_recon_opening_stock` (`>= 0`) | Bags carried over at month start (mapped from Kaggle `Inventory Levels`); non-negative constraint enforced. |
| `total_received` | `NUMBER(12)` | No | `DEFAULT 0`, `ck_recon_total_received` (`>= 0`) | Total bags received during the billing month across `STOCK_RECEIPTS`. |
| `total_sold` | `NUMBER(12)` | No | `DEFAULT 0`, `ck_recon_total_sold` (`>= 0`) | Total bags sold during the billing month across `DAILY_SALES`. |
| `physical_floor_count` | `NUMBER(12)` | No | `DEFAULT 0`, `ck_recon_physical_count` (`>= 0`) | Actual bags counted physically in the dealer store at month-end close. |
| `bank_deposit_amount` | `NUMBER(14,2)` | No | `DEFAULT 0`, `ck_recon_bank_deposit` (`>= 0`) | Verified RWF cash deposited to commercial bank account on deposit slips. |
| `revenue_gap` | `NUMBER(14,2)` | No | `DEFAULT 0` | Calculated cash deficit/surplus: `(total_sold * official_price) - bank_deposit_amount` (can be negative if over-deposited). |
| `stock_gap` | `NUMBER(12)` | No | `DEFAULT 0` | Calculated physical bag variance: `(opening_stock + total_received) - (total_sold + physical_floor_count)`. |
| `recon_status` | `VARCHAR2(20)` | No | `DEFAULT 'PENDING'`, `ck_recon_status` | Audit conclusion (`PENDING`, `BALANCED`, `DISCREPANCY`, `AUDITED`). |

---

### Table 7: `AUDIT_LOG`
* **Purpose:** Tamper-proof system shadow ledger recording security alerts, transit theft alerts, rejected off-price sales, and table DML operations (`INSERT`, `UPDATE`, `DELETE`, `SYSTEM`).
* **Normalization (3NF):** Isolated from operational tables so audit history remains immutable and independent of row updates or deletions in operational entities.
* **Keys:** Surrogate `audit_id` (`NUMBER(10)`) is PK; optional FK `dispatch_id` references `DISPATCH_ORDERS(dispatch_id)` using **`ON DELETE SET NULL`** so audit history survives even if a parent dispatch record is removed.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| `audit_id` | `NUMBER(10)` | No | `pk_audit_log` (PK) | Unique sequential audit log ID ensuring chronological traceability. |
| `dispatch_id` | `NUMBER(10)` | Yes | `fk_audit_dispatch` (FK → `DISPATCH_ORDERS`, `ON DELETE SET NULL`) | Optional link to a related shipment; nullable so non-dispatch logs (sales/recon) succeed and deleted dispatches null only this FK. |
| `username` | `VARCHAR2(50)` | No | `DEFAULT USER`, `NOT NULL` | Oracle database session username (`EMMANUEL_ADMIN`, clerk, etc.) establishing non-repudiation. |
| `action_type` | `VARCHAR2(30)` | No | `NOT NULL` | Business alert category (`THEFT_ALERT`, `PRICE_REJECT`, `RECON_AUDIT`, `SYSTEM_CLEAN`). |
| `old_value` | `VARCHAR2(200)` | Yes | `NULL` allowed | Previous attribute state before change (null on fresh `INSERT` logs). |
| `new_value` | `VARCHAR2(200)` | No | `NOT NULL` | Captured discrepancy detail, rejected price input, or post-change state. |
| `operation` | `VARCHAR2(15)` | No | `NOT NULL`, `ck_audit_operation` (`IN ('INSERT','UPDATE','DELETE','SYSTEM')`) | Captures exact DML operation type enforced by `CHECK` rule. |
| `table_name` | `VARCHAR2(50)` | No | `NOT NULL` | Audited source table name (`DISPATCH_ORDERS`, `STOCK_RECEIPTS`, `DAILY_SALES`, etc.). |
| `record_id` | `VARCHAR2(30)` | No | `NOT NULL` | String representation of the target row PK affected by the event. |
| `log_timestamp` | `TIMESTAMP` | No | `DEFAULT SYSTIMESTAMP`, `NOT NULL` | High-precision server timestamp automatically stamped when the event is logged. |

---

## 2. Referential Actions Explanation & Foreign-Key Decision Table (Task 4)

### 2A. Oracle Referential Integrity Rules Explained

| Rule | Oracle support | What happens when the parent changes | When and why to apply it |
|---|---|---|---|
| **ON DELETE CASCADE** | Supported | Deleting a parent row automatically deletes every matching child row that references its primary key in the same transaction. | Apply when child rows are strictly dependent components that have zero independent meaning without the parent (e.g., deleting a cancelled `DISPATCH_ORDERS` header should wipe its dependent `STOCK_RECEIPTS` inspection row). |
| **ON DELETE SET NULL** | Supported *(FK column must be nullable)* | Deleting a parent row succeeds, and Oracle automatically updates the child table's foreign key column to `NULL` rather than deleting the child row. | Apply when the child record holds historical or compliance value that must outlive the parent (e.g., `AUDIT_LOG` entries must remain permanently on record even if a parent `DISPATCH_ORDERS` row is archived/deleted). |
| **NO ACTION / RESTRICT** | `NO ACTION` is Oracle's default *(no clause written)*. `RESTRICT` is not supported in Oracle (used in MySQL/PostgreSQL). | Oracle rejects the `DELETE` on the parent row with error `ORA-02292: integrity constraint violated - child record found` whenever any matching child row exists. | Apply on master lookup and financial custody parents (`DEALER`, `CEMENT_PRODUCTS`) so an active dealership branch or cement grade cannot be deleted while historical dispatches, sales, or reconciliations reference it. |
| **ON UPDATE CASCADE** | Not supported in Oracle *(available in MySQL, PostgreSQL, SQL Server)* | Oracle refuses to update a parent primary key if referenced child rows exist (`ORA-02292`), because Oracle does not propagate primary key edits down to child foreign keys natively. | Because `ON UPDATE CASCADE` is unsupported, design immutable surrogate keys so parent primary keys rarely change, or coordinate multi-table key migrations in one atomic transaction. |

**Handling Key Updates in Oracle Without `ON UPDATE CASCADE`:**  
Because Oracle does not support `ON UPDATE CASCADE`, we prevent cascading key edits by assigning immutable surrogate primary keys (`dealer_id`, `product_id`, `dispatch_id`) so editable attributes like `dealer_name` or `cement_type_name` can be updated freely without modifying keys. In an exceptional administrative case where a primary key value must be reassigned, we handle it atomically in PL/SQL by declaring child foreign keys `DEFERRABLE INITIALLY DEFERRED` inside a single transaction—or by inserting the new parent row, updating all child FK columns to the new ID, and deleting the old parent row before issuing `COMMIT`.

### 2B. Project Foreign-Key Decision Table

| Foreign key name | Child table | Parent table | Rule chosen | Why this rule |
|---|---|---|---|---|
| `fk_dispatch_dealer` | `DISPATCH_ORDERS` | `DEALER` | `NO ACTION` | Historical factory dispatch orders must never lose their destination dealership link; dealers with shipments cannot be deleted. |
| `fk_dispatch_product` | `DISPATCH_ORDERS` | `CEMENT_PRODUCTS` | `NO ACTION` | Historical shipment records must retain which cement grade was transported; active product grades cannot be deleted. |
| `fk_receipt_dispatch` | `STOCK_RECEIPTS` | `DISPATCH_ORDERS` | `ON DELETE CASCADE` | A storefront delivery receipt cannot exist in isolation if its parent factory dispatch order is voided/deleted. |
| `fk_sales_dealer` | `DAILY_SALES` | `DEALER` | `NO ACTION` | Retail sales and cash collection history must never be lost if someone tries to remove a dealership branch. |
| `fk_sales_product` | `DAILY_SALES` | `CEMENT_PRODUCTS` | `NO ACTION` | Daily cash sales revenue logs must always identify the cement product grade sold. |
| `fk_recon_dealer` | `MONTHLY_RECONCILIATION` | `DEALER` | `NO ACTION` | Audited financial reconciliation records and gap reports must never be orphaned or deleted while a dealer has history. |
| `fk_audit_dispatch` | `AUDIT_LOG` | `DISPATCH_ORDERS` | `ON DELETE SET NULL` | Audit trails must never be deleted for non-repudiation; if a parent dispatch order is removed, only the optional `dispatch_id` reference becomes `NULL`. |

---

## 3. Index Design & Justification Summary (Task 5)

All indexes are stored in the dedicated **`cimerwa_idx`** tablespace (`50M` autoextend from Phase III).

| Index Name | Table & Column(s) | Type | One-Line Justification |
|---|---|---|---|
| `idx_dispatch_orders_dealer_id` | `DISPATCH_ORDERS(dealer_id)` | B-Tree (FK) | Prevents full-table scans on `DISPATCH_ORDERS` during dealer joins and `NO ACTION` delete checks. |
| `idx_dispatch_orders_product_id` | `DISPATCH_ORDERS(product_id)` | B-Tree (FK) | Indexes FK column to speed up product-grade dispatch reports and parent delete locking checks. |
| `idx_stock_receipts_dispatch_id` | `STOCK_RECEIPTS(dispatch_id)` | B-Tree (FK) | Essential on `ON DELETE CASCADE` child FK to avoid full table lock/scan when deleting a parent dispatch. |
| `idx_daily_sales_dealer_id` | `DAILY_SALES(dealer_id)` | B-Tree (FK) | Indexes FK column to accelerate per-dealer sales lookups and `DEALER` delete integrity verification. |
| `idx_daily_sales_product_id` | `DAILY_SALES(product_id)` | B-Tree (FK) | Indexes FK column for fast cement-grade revenue aggregation and catalog delete verification. |
| `idx_monthly_recon_dealer_id` | `MONTHLY_RECONCILIATION(dealer_id)` | B-Tree (FK) | Speeds up dealership monthly audit retrieval and `DEALER` referential checks. |
| `idx_audit_log_dispatch_id` | `AUDIT_LOG(dispatch_id)` | B-Tree (FK) | Prevents full scan on `AUDIT_LOG` when `ON DELETE SET NULL` executes on `DISPATCH_ORDERS`. |
| `idx_daily_sales_dealer_date` | `DAILY_SALES(dealer_id, sale_date)` | **Composite** | Accelerates monthly per-dealer date-range queries used in `MONTHLY_RECONCILIATION` and reporting views. |
| `idx_dispatch_orders_dlr_date` | `DISPATCH_ORDERS(dealer_id, dispatch_date)` | **Composite** | Optimizes chronological dispatch-to-receipt tracking filtered by dealership and month. |
| `idx_dealer_upper_district` | `DEALER(UPPER(district_location))` | **Function-Based** | Enables fast case-insensitive district lookups (`WHERE UPPER(district_location) = 'RUSIZI'`). |
| `idx_stock_receipts_theft_flag` | `STOCK_RECEIPTS(theft_flag, received_date)` | **Composite** | Immediately surfaces flagged `'Y'` transit shortage alerts sorted by arrival date. |
