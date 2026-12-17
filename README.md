# CIMERWA Cement Dealer Stock Reconciliation and Revenue Integrity System

**Student Name:** DUSHIMIMANA Emmanuel  
**Student ID:** 20251SEN201  
**Email:** dushimimanaemmanuel92@gmail.com  
**Course Code & Name:** INSY 8311 & Database Development with PL/SQL  
**Instructor:** Eric Maniraguha (AUCA)  
**Academic Year:** 2026–2027 (Semester I)  
**Group:** Monday Grp I  
**Repository:** [https://github.com/dushimimanaemmy/Emmanuel_20251SEN201_cimerwaTrack](https://github.com/dushimimanaemmy/Emmanuel_20251SEN201_cimerwaTrack)  

---

## 1. Project Overview & Problem Statement
CIMERWA cement dealers across Rwanda experience persistent financial losses from stock theft and revenue leakage. Unmonitored delivery drivers secretly siphon bags during transit from factory depots to retail points, while storefront employees exploit manual paper ledgers to underreport daily cash sales, manipulate selling prices, and retain cash payments. Because dealership owners cannot be physically present at all unloading bays and sales counters, these discrepancies remain undetected until delayed month-end physical stock counts.

This system provides an Oracle PL/SQL database solution that enforces an unbroken digital chain of custody from warehouse dispatch to retail checkout. Built-in database triggers detect delivery mismatches in real time, block unauthorized pricing, and log all table modifications into a tamper-proof audit trail. At the end of each billing cycle, an automated reconciliation engine compares dispatched stocks against remaining inventory and verified bank deposit slips, providing business owners with mathematically verified revenue statements and pinpointing leakage sources.

## 2. Project Objectives
- Establish an automated digital tracking pipeline for cement bags from warehouse dispatch to customer checkout.
- Deploy database triggers to catch transit delivery theft, price manipulation, and unrecorded cash sales upon entry.
- Build an automated PL/SQL monthly reconciliation package calculating exact stock gaps and missing revenues.
- Enforce non-repudiation using database-level audit shadow tables.
- Deliver an interactive User Interface (Python Streamlit / Oracle APEX) connecting live to Oracle Database.

## 3. Data Source
- **Primary Raw Source (1,000 Records):** Kaggle Cement Demand Forecasting Dataset (`https://www.kaggle.com/datasets/saritanandal/cement-demand-forecasting-dataset`), stored at [data/raw/Cement_dealer_raw.csv](data/raw/Cement_dealer_raw.csv).
- **Macroeconomic Benchmark Reference (156 Monthly Records):** Kaggle Cement Sales & Demand Dataset (`https://www.kaggle.com/datasets/kishorkhengare/cement-sales-demand`) by Kishor Khengare.
- **Normalized Relational Load (3,010 Linked Records):** Transformed directly from all 1,000 rows of the raw Kaggle CSV via `data/normalize_kaggle_to_cimerwa.py` into 3NF operational CSVs (`cimerwa_dealers.csv` [10], `cimerwa_dispatch_orders.csv` [1,000], `cimerwa_stock_receipts.csv` [1,000], `cimerwa_daily_sales.csv` [1,000]) with full `kaggle_row_ref` traceability, surrogate PK/FK IDs, and Rwandan pricing calibration (8,500 RWF per 50 kg bag).

## 4. Logical Schema (7-Table Relational Schema in 3NF)
- **`DEALERS`**: Master dealer profiles and official price per bag.
- **`CEMENT_PRODUCTS`**: Lookup entity for distinct CIMERWA cement grades (CEM I, CEM II, CEM III, CEM V).
- **`DISPATCH_ORDERS`**: Factory/depot dispatch logs with truck plate, driver ID, product grade, and bag counts.
- **`STOCK_RECEIPTS`**: Arrival receipts with trigger-generated shortage calculations and theft flags.
- **`DAILY_SALES`**: Point-of-sale transaction logs tracking sales volume, price, and cashier.
- **`MONTHLY_RECONCILIATION`**: Monthly audit records computing stock gaps and revenue gaps against bank receipts.
- **`AUDIT_LOG`**: Shadow table recording all DML modifications, timestamps, and session users.

## 5. Planned PL/SQL Features
- **Triggers:** `trg_check_transit_theft`, `trg_enforce_price_sales`, `trg_audit_sales`.
- **Packages:** `pkg_cimerwa_reconciliation` (containing `sp_run_monthly_recon`).
- **Functions:** `fn_calculate_stock_gap`, `fn_calculate_revenue_gap`.
- **Jobs:** Scheduled nightly audits using `DBMS_SCHEDULER`.

## 6. Innovation Component
- **User Interface:** Interactive Python Streamlit / Oracle APEX web application connecting live to Oracle Database, allowing dealer owners to review reconciliation reports, delivery shortages, and theft alerts in real time.

## 7. Phase 0 Deliverable Links
- [Research Log](docs/research/research_log.pdf)
- [Project Proposal (2-Page)](docs/proposal/project_proposal.pdf)
- [Presentation Slides (10 Slides)](docs/presentation/presentation_of_cimerwaTrack)
---

---

---

## 8. Phase I — Business Process Modeling
- **Selected Business Process:** CIMERWA Cement Delivery, Receipt, Sales Recording, and Monthly Reconciliation Process.
- **Core Pillars:** Cement distribution | Stock reconciliation | Revenue leakage detection
- **Process Scope:** 6 Swimlanes (`warehouse`, `Driver`, `Dealer Clerk`, `Sales/ Cashier`, `system`, `OWNER business`) modeling factory dispatch, transit custody, arrival verification, point-of-sale retail transactions, price integrity enforcement, and month-end dual stock/revenue reconciliation.
- **Modeling Tool Used:** diagrams.net (draw.io)
- **Published Diagram Link:** [View Draw.io BPMN Diagram]([https://viewer.diagrams.net/?tags=%7B%7D&lightbox=1&highlight=0000ff&edit=_blank&layers=1&title=BPMN%20PROJECT%20CAPSTONE%20edit.png&dark=auto#R%3Cmxfile%20pages%3D%224%22%3E%3Cdiagram%20name%3D%22Page-1%22%20id%3D%22kgdIzSXt2xeewz6bmwtf%22%3E7R3rc6K6%2Fq%2FpzL0f2uEtfmytu6dz%2Bjrau4%2FzZYdCVLZIPIC1nr%2F%2BJpCghBQwJq12t7szQgwBfu9nPDEH85fPibeY3cAARCeGFrycmJcnhmE4poE%2B8Mi6GNFdnYxMkzAgY5uBcfgvIIMaGV2GAUgrEzMIoyxcVAd9GMfAzypjXpLAVXXaBEbkrmT9hTcFlRl4YOx7UX30axhkMzKqa1vX%2FwHC6Yzc2rXJF4%2Be%2FzRN4DIm94vwnNPAS57%2Bc2KYk%2FzvxBic4AcxdQP%2F%2B29x5dyjtyFLpTMvgKutIXN4Yg4SCLPiaP4yABGGe1h5t0%2BvfFu%2BUgLirMsF06%2Bz0fTz3HKvlgvr8TnS0zvt1KmvQhZOszWFXroK55EXo7OLWTaP0KCODv1ZGAXX3hou8YVphiBFzy4SkCIauKer6szQjYdJS8PrwST8F8aZF5EBtE6SEQIyqjPG%2BBZk2moWZmC88Hw8b4WoFo0Vz%2F3sRUvy3CeGE%2BGnmaDLK2%2Fk%2FLOE9IvTNL%2FZOZqgO4uXfB36PTqa4s%2FB1c1w9BVPGQxvhrcP6OByeH49HKGD8cPd4E%2F0ORoO7m4HV9fnD1d3t%2Bj8%2FPYyH%2F0yvP3fEB1d3T4MR59HVw%2Ff8UXfxw%2FDG%2Fp8CGfFIxZ3I%2B8Bkgy8bKGEYPUzgHOQJWs0ZbZFsbreI3S22iJwxyWDZCGTMiRhZNMk5x5hsGm5%2BoaS0AEhph0Iq1cnrCYCbKW2bbpwuJSzN%2FrR0%2FLRv0IvMYPLFEhFGBdfThVfhir0GGaxMAhqgrMFYQSxKVwmPmiYp9s1zOKbjckpTLIZnMLYi4ab0Ytc0oKAYHQz5xrCBSGEnyDL1oQQvGUGq2QSgIm3jLJr7xFEF6XsHsAIJmhGoSYuIvztvRcEYTzNb2VoVolGRGdT0AQAw%2BBQGg%2FbCYi8LHyuwlc6JimcOyNui9OyBD6VCtFgGG7mLfC8%2BcsUGwVnkwiu%2FBliwrOcFX8Yr0jhBUhC9GYAwxs9PtLw4H4zxONSAeax67xjVznHrQo6WxkjOaoZiYLo4zGSdVCMROEswEhVaPO4Ygui](https://viewer.diagrams.net/?tags=%7B%7D%5C&lightbox=1%5C&viewer-ui=classic%5C&highlight=0000ff%5C&edit=%5C_blank%5C&layers=1%5C&title=BPMN%20PROJECT%20CAPSTONE.drawio%5C&dark=auto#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#%7B%22pageId%22%3A%22kgdIzSXt2xeewz6bmwtf%22%7D))
- **Supporting Documentation:** [docs/business_process/business_process_diagram/BPMN-PROJECT-CAPSTONE.pdf](docs/business_process/business_process_diagram/BPMN-PROJECT-CAPSTONE.pdf)
- [**Detailed Explanation & CRUD Matrix:**](docs/business_process/business_process_explanation/business_process_explanation.pdf)
---

## 9. Phase II — Data Sourcing, Normalization and Logical Design
- **Objective:** Turn raw data into normalised relational tables in Third Normal Form (3NF).
- **Raw Dataset (1,000 Records):** [data/raw/Cement_dealer_raw.csv](data/raw/Cement_dealer_raw.csv) — Downloaded from [Kaggle Cement Demand Forecasting](https://www.kaggle.com/datasets/saritanandal/cement-demand-forecasting-dataset), 14 columns, stored untouched.
- **Dataset Card:** [data/dataset_card.md](data/dataset_card.md) — Source link, licence, format, size, what one record represents, and data quality audit (13 issues reported with counts).
- **Normalization Document:** [docs/design/normalization.md](docs/design/normalization.md) — Step-by-step UNF → 1NF → 2NF → 3NF with real sample rows from Kaggle data, raw-to-target field mapping for all 14 columns, and in-class 5-minute defense walkthrough tracing Row 1.
- **Logical ERD (Crow's-Foot Notation):** [docs/design/ERD1.png](docs/design/ERD1.png)— 7 entities: `DEALER`, `CEMENT_PRODUCTS`, `DISPATCH_ORDERS`, `STOCK_RECEIPTS`, `DAILY_SALES`, `MONTHLY_RECONCILIATION`, `AUDIT_LOG`.
- **Data Dictionary:** [docs/design/data_dictionary.md](docs/design/data_dictionary.md) — Full attribute specification for all 7 entities (column name, data type, nullability, constraints, purpose/why) plus relationship table with crow's-foot cardinality & optionality.
- **ETL Script:** [data/normalize_kaggle_to_cimerwa.py](data/normalize_kaggle_to_cimerwa.py) — Transforms all 1,000 raw Kaggle rows into 3NF CSVs (3,010 linked operational records across tables) with full `kaggle_row_ref` traceability.

---

## 10. Phase III — Database (PDB) Creation
- **Objective:** Create and configure the Oracle Pluggable Database (PDB) for the capstone project.
- **Pluggable Database Name:** `MON_20251SEN201_EMMANUEL_CD_DB` *(active local PDB; setup templates also reference `mon_20251_emmanuel_cimerwa_db`)*.
- **PDB Admin User:** `emmanuel_admin` (DBA role, default tablespace `cimerwa_data`, temporary tablespace `cimerwa_temp`, unlimited quotas on `cimerwa_data` & `cimerwa_idx`).
- **Configured Tablespaces:**
  - `cimerwa_data`: 100M initial, AUTOEXTEND ON NEXT 10M MAXSIZE 1G (Data storage).
  - `cimerwa_idx`: 50M initial, AUTOEXTEND ON NEXT 10M MAXSIZE 500M (B-Tree indexes).
  - `cimerwa_temp`: 50M initial, AUTOEXTEND ON NEXT 10M MAXSIZE 500M (Temporary sort/hash segments).
- **Archive Logging Scope:** Verified `ARCHIVELOG` mode at CDB container level (`CDB$ROOT`), with documented architectural explanation on why archive logging operates at the multitenant container level rather than individual PDB level.
- **Enterprise Manager Express HTTPS Port:** `5501` (derived from student ID `20251SEN201` $\rightarrow$ `01`), reachable at `https://localhost:5501/em`.
- **Numbered SQL Scripts:**
  - [database/setup/01_create_pdb.sql](database/setup/01_create_pdb.sql): Creates and opens PDB, persists state with `SAVE STATE`.
  - [database/setup/02_create_user.sql](database/setup/02_create_user.sql): Creates `emmanuel_admin`, grants `DBA` role and connects.
  - [database/setup/03_tablespaces.sql](database/setup/03_tablespaces.sql): Creates `cimerwa_data`, `cimerwa_idx`, `cimerwa_temp`, assigns defaults and quotas.
  - [database/setup/04_archive_log.sql](database/setup/04_archive_log.sql): Checks archive log mode, includes CDB vs. PDB explanation and local enablement steps.
  - [database/setup/05_verify.sql](database/setup/05_verify.sql): Comprehensive verification query suite confirming all 6 tasks.
 
- **Screenshots & Evidence (`screenshots/`):**
  - [screenshots/verification_spool.txt](screenshots/verification_spool.txt): Complete SQL*Plus execution log with verified outputs.
    
  - Phase III Visual Captures (`01_*` to `06_*` in [screenshots/](screenshots/)): PDB creation & `READ WRITE` open state, `emmanuel_admin` DBA user creation, `CIMERWA_DATA`/`CIMERWA_IDX`/`CIMERWA_TEMP` tablespaces, `ARCHIVELOG` mode verification, and EM Express port status.

---

## 11. Phase IV — Tables, Data Loading and Validation
- **Target PDB & Schema:** `MON_20251SEN201_EMMANUEL_CD_DB` / `EMMANUEL_ADMIN`
- **Final Physical ERD & Data Dictionary:**
  - [docs/design/erd.png](docs/design/ERD1.png) — 7-table 3NF crow's-foot ERD showing all PK, FK, UQ, CK attributes, cardinality/optionality, and delete rules (`CASCADE`, `SET NULL`, `NO ACTION`).
  - [docs/design/data_dictionary.md](docs/design/data_dictionary.md) — Complete 3NF table justifications, Oracle column specs, referential actions table in own words, key-update explanation, FK decision table, and index justifications.
- **DDL Scripts (`database/ddl/`):**
  - [database/ddl/01_create_tables.sql](database/ddl/01_create_tables.sql) — Creates all 7 tables in `CIMERWA_DATA` (parents before children) with named `nn_*` constraints.
  - [database/ddl/02_constraints.sql](database/ddl/02_constraints.sql) — Named `pk_*`, `fk_*`, `uq_*`, `ck_*` constraints (`CIMERWA_IDX`), delete rules, and `ENABLED` / `VALIDATED` verification (91 constraints, `0` `SYS_C%`).
  - [database/ddl/03_indexes.sql](database/ddl/03_indexes.sql) — All 7 FK indexes, 3 composite indexes, and 1 function-based index (`23` total indexes in `CIMERWA_IDX`) with `EXPLAIN PLAN` BEFORE/AFTER comparison.
  - [database/ddl/04_views.sql](database/ddl/04_views.sql) — 4 views (`vw_dispatch_custody_report`, `vw_dealer_monthly_sales_summary`, `vw_audit_security_readonly` `WITH READ ONLY`, `vw_active_dealers_entry` `WITH CHECK OPTION`).
- **DML & ETL Pipeline (`database/dml/`):**
  - [database/dml/05_staging_load.sql](database/dml/05_staging_load.sql), [database/dml/05b_load_raw_data.sql](database/dml/05b_load_raw_data.sql), & [database/dml/stg_cement_raw.ctl](database/dml/stg_cement_raw.ctl) — Loads all 1,000 verbatim raw Kaggle rows as text into `STG_CEMENT_RAW` (`0` rejected).
  - [database/dml/06_clean.sql](database/dml/06_clean.sql) — Trims spaces, maps 10 locations & 4 cement grades, standardizes `Promotion`, converts text dates/numbers, flags 89 transit shortages & 67 low-price anomalies, and logs rows changed per step in `STG_CLEANING_AUDIT`.
  - [database/dml/07_load_tables.sql](database/dml/07_load_tables.sql) — Loads parent tables (`DEALER`: 10, `CEMENT_PRODUCTS`: 4) then child tables (`DISPATCH_ORDERS`: 1,000, `STOCK_RECEIPTS`: 1,000, `DAILY_SALES`: 1,000, `MONTHLY_RECONCILIATION`: 100, `AUDIT_LOG`: 157).
- **Tests & Analytical Queries (`database/tests/`, `queries/`):**
  - [database/tests/08_constraint_tests.sql](database/tests/08_constraint_tests.sql) — Violation proofs for PK, UQ, FK, NN, CHECK, and protected views.
  - [database/tests/09_cascade_tests.sql](database/tests/09_cascade_tests.sql) — Live proofs of `NO ACTION`, `ON DELETE CASCADE`, and `ON DELETE SET NULL`.
  - [database/tests/10_validation.sql](database/tests/10_validation.sql) — Staging-vs-target counts, zero-orphan FK verification (`0` orphans across all 7 FKs), and constraint validation.
  - [queries/01_analysis_queries.sql](queries/01_analysis_queries.sql) — Multi-table `JOIN`, `GROUP BY`, subqueries, view queries, and post-load `EXPLAIN PLAN`.
  - [database/run_phase4_all.sql](database/run_phase4_all.sql) — End-to-end Phase IV SQL*Plus runner spooling to `screenshots/phase4_verification_spool.txt`.
    
- **Phase IV Verification Evidence (`screenshots/`):**
  - Full Execution Spool: [screenshots/phase4_verification_spool.txt](screenshots/phase4_verification_spool.txt)

| Screenshot File | Evidence Verified |
|---|---|
[View Create Tables Screenshot](screenshots/07_create_tables.png)
| [screenshots/07_constraints_created.png](screenshot/8_constraints_created.png) | 7 tables in `CIMERWA_DATA`, 91 named constraints `ENABLED` & `VALIDATED`, `0` `SYS_C%` names |
| [screenshots/08_indexes_created.png](screenshots/09_indexes_created.png) | 23 indexes in `CIMERWA_IDX` + `EXPLAIN PLAN` BEFORE (`TABLE ACCESS FULL`) vs AFTER (`INDEX RANGE SCAN`) |
| [screenshots/09_views_created.png](screenshots/10_views_created.png) | 4 created views (`USER_VIEWS`) + query outputs from reporting, summary, read-only & check-option views |
| [screenshots/10_staging_loading.png](screenshots/11_staging_loading.png) | `STG_CEMENT_RAW` loaded with all 1,000 raw text rows (`0` rejected) |
| [screenshots/11_data_cleaned.png](screenshots/12_data_cleaned.png) | `STG_CLEANING_AUDIT` rows changed per step + `STG_CEMENT_CLEAN` (`1,000` rows) |
| [screenshots/12_tables_loaded.png](screenshots/13_tables_loaded.png) | Target counts: `DEALER` (10), `CEMENT_PRODUCTS` (4), `DISPATCH_ORDERS` (1,000), `STOCK_RECEIPTS` (1,000), `DAILY_SALES` (1,000), `MONTHLY_RECONCILIATION` (100), `AUDIT_LOG` (157) |
| [screenshots/13_constraint_test.png](screenshots/14_constraint_test.png) | Rejected PK, UNIQUE, FK, NOT NULL, CHECK, `WITH READ ONLY`, & `WITH CHECK OPTION` proofs |
| [screenshots/14_cascade_test1.png](screenshots/15_cascade_test.png) | `NO ACTION` proof rejecting parent `DEALER` delete (`ORA-02292`) |
| [screenshots/14_cascade_test2.png](screenshots/14_cascade_test2.png) | `ON DELETE CASCADE` (`STOCK_RECEIPTS` deleted) & `ON DELETE SET NULL` (`AUDIT_LOG.dispatch_id` nulled) |
| [screenshots/15_validation_1.png](screenshots/15_validation_1.png) | `0` orphan rows across all 7 FKs + `JOIN`, `GROUP BY`, and subquery results |

---

## 12. Phase V — PL/SQL Development
- **Design & Testing Answers:** [plsql/README.md](plsql/README.md) (answers all 8 Design Questions and 5 Testing Questions for `cimerwaTrack`).
- **Stored Functions (`plsql/functions/`):**
  - [01_fn_get_official_bag_price.sql](plsql/functions/01_fn_get_official_bag_price.sql) — Lookup function (`%TYPE`) validating `ACTIVE` dealer status.
  - [02_fn_validate_sale_price.sql](plsql/functions/02_fn_validate_sale_price.sql) — Validation function comparing counter price vs official bag price (`VALID` / `PRICE_TOO_LOW` / `PRICE_TOO_HIGH`).
  - [03_fn_calculate_stock_gap.sql](plsql/functions/03_fn_calculate_stock_gap.sql) — Calculation function for monthly physical bag leakage.
  - [04_fn_calculate_revenue_gap.sql](plsql/functions/04_fn_calculate_revenue_gap.sql) — Calculation function for monthly unbanked cash variance.
- **Stored Procedures (`plsql/procedures/`):**
  - [05_sp_record_dispatch_order.sql](plsql/procedures/05_sp_record_dispatch_order.sql) — Records factory shipment (`IN`/`OUT`) + custody audit log.
  - [06_sp_record_stock_receipt.sql](plsql/procedures/06_sp_record_stock_receipt.sql) — Enforces `received_qty <= dispatch_qty`, auto-flags `theft_flag = 'Y'`, logs `THEFT_ALERT`.
  - [07_sp_record_daily_sale.sql](plsql/procedures/07_sp_record_daily_sale.sql) — Validates counter price (`IN OUT` shift cash total) + autonomous `PRICE_REJECT` security logging.
  - [08_sp_reconcile_dealer_month.sql](plsql/procedures/08_sp_reconcile_dealer_month.sql) — Explicit cursor + `BULK COLLECT LIMIT 100` + `FORALL` batch reconciliation.
- **Package (`plsql/packages/`):**
  - [09_pkg_cimerwa_reconciliation.sql](plsql/packages/09_pkg_cimerwa_reconciliation.sql) — Public constants & 4 cohesive subprograms + **2 private hidden helpers** (`fn_derive_recon_status`, `p_write_private_audit`).
- **Window Function Analytics (`plsql/analytics/`):**
  - [01_window_analytics.sql](plsql/analytics/01_window_analytics.sql) — `RANK()`/`DENSE_RANK()`, `SUM() OVER`, `LAG()`, and `AVG() OVER`/`PERCENT_RANK()` analyses.
- **Tests & Runner (`tests/`, `plsql/`):**
  - [tests/01_compile_check.sql](tests/01_compile_check.sql) — Confirms all objects `VALID` and `0` rows in `USER_ERRORS`.
  - [tests/02_plsql_unit_tests.sql](tests/02_plsql_unit_tests.sql) — Normal, edge-case, and invalid input tests (`Expected` vs `Actual`) for every subprogram.
  - [tests/03_transaction_rollback_test.sql](tests/03_transaction_rollback_test.sql) — Atomic `SAVEPOINT` + partial-failure `ROLLBACK` proof.
  - [plsql/run_phase5_all.sql](plsql/run_phase5_all.sql) — Complete runner spooling to `screenshots/phase5_verification_spool.txt`.

---

## 13. Phase VI — Advanced Programming and Auditing
- **Phase VI Report:** [docs/phase6_report.pdf](docs/phase6_report.pdf) — Answers all 8 Phase VI questions (Holidays & year/month-end rollover, Simple & Compound Triggers avoiding `ORA-04091`, Autonomous Auditing, TKPROF Performance Comparison, Least-Privilege Access Control, SQL Injection Prevention, Deterministic Date Testing, and Lessons Learned).
- **Triggers, Auditing, Trace & Security (`plsql/triggers/`):**
  - [01_holidays_and_audit_tables.sql](plsql/triggers/01_holidays_and_audit_tables.sql) — `HOLIDAYS` table (Rwanda public holidays including upcoming month), `SECURITY_AUDIT_LOG`, and `pkg_security_ctx` session test-date override.
  - [02_fn_check_dml_restriction.sql](plsql/triggers/02_fn_check_dml_restriction.sql) — `sp_log_security_audit` (`PRAGMA AUTONOMOUS_TRANSACTION`) and `fn_check_dml_restriction` (`ADD_MONTHS`/`LAST_DAY` upcoming-month rollover + weekday `MON`–`FRI` rule).
  - [03_simple_triggers.sql](plsql/triggers/03_simple_triggers.sql) — 3 simple statement triggers (`trg_restrict_dispatch_dml`, `trg_restrict_receipts_dml`, `trg_restrict_dealer_dml`) raising `ORA-20101`.
  - [04_compound_trigger_sales.sql](plsql/triggers/04_compound_trigger_sales.sql) — `trg_compound_daily_sales_guard` on `DAILY_SALES` (`BEFORE STATEMENT`, `AFTER EACH ROW`, `AFTER STATEMENT`) preventing `ORA-04091` mutating-table errors.
  - [05_trace_transactions.sql](plsql/triggers/05_trace_transactions.sql) — `SQL_TRACE` comparison (`CIMERWA_TX1_SINGLE` row-by-row vs `CIMERWA_TX2_BULK` indexed `BULK COLLECT` + `FORALL`).
  - [06_security_and_sqli.sql](plsql/triggers/06_security_and_sqli.sql) — Least-privilege user `cimerwa_clerk` (`SELECT` only on `vw_dispatch_custody_report`) + vulnerable vs hardened bind-variable/`DBMS_ASSERT` SQLi procedures.
- **Audit Queries, Trace & Tests (`queries/`, `trace/`, `tests/`):**
  - [queries/02_audit_log_queries.sql](queries/02_audit_log_queries.sql) — `ALLOWED` vs `DENIED` summary, recent trail, and violations report.
  - [trace/README.md](trace/README.md) — Exact `tkprof` commands for generating `trace/tkprof_tx1_single.txt` and `trace/tkprof_tx2_bulk.txt`.
  - [tests/04_phase6_tests.sql](tests/04_phase6_tests.sql) & [tests/04b_privilege_block_test.sql](tests/04b_privilege_block_test.sql) — All 8 required verification tests.
  - [plsql/run_phase6_all.sql](plsql/run_phase6_all.sql) — Complete Phase VI runner spooling to `screenshots/phase6_verification_spool.txt`.

---

## 14. Phase VII — Documentation, Innovation and Final Presentation
- **Active Oracle PDB:** `MON_20251SEN201_EMMANUEL_CD_DB` (`EMMANUEL_ADMIN`)
- **Project Registration Keywords:** `Cement distribution`, `Stock reconciliation`, `Revenue leakage detection`
- **Dataset Licence & Size:** Kaggle *Cement Demand Forecasting Dataset* (Educational / Open Data, 1,000 raw rows, 14 columns; macro reference 156 rows) — see [data/dataset_card.md](data/dataset_card.md).

### 14.1 Interactive Innovation (`innovation/` — PHP User Interface Track)
- **Tool & Track (Matches Project Registration Choice):** Interactive **User Interface** built with **PHP 8** + **Oracle `OCI8`** (`oci_connect`, `oci_bind_by_name`), documented in [innovation/README.md](innovation/README.md).
- **Source Code:** [innovation/index.php](innovation/index.php) | [innovation/db_config.php](innovation/db_config.php) | [innovation/.env.example](innovation/.env.example)
- **Why PHP vs. Earlier Python Prototype Note:** During project registration (`User interface: APEX, Streamlit, Flask, Java, PHP, .NET`), **PHP** was chosen as the target web UI language; `innovation/index.php` implements the full portal natively in PHP connected to the live Oracle PDB.
- **Security Guarantees:** Passwords are never committed (supplied via `CIMERWA_DB_PASSWORD=<your_password>` or runtime session login bar), all PL/SQL and SQL filters use Oracle bind variables (`oci_bind_by_name`), and Phase VI weekday/holiday triggers (`ORA-20101`) remain strictly enforced even from the PHP UI.

### 14.2 End-to-End Execution Order (PDB Setup → Live PHP Innovation)
Run all scripts from the repository root (`Emmanuel_20251SEN201_cimerwaTrack/`), replacing `<your_password>` with your Oracle password:
```powershell
# 1. Phase III — Create PDB, tablespaces & emmanuel_admin (run once as SYSDBA)
sqlplus / as sysdba @database/setup/run_all_setup.sql

# 2. Phase IV — Create tables, constraints, indexes, views, clean & load 3,271 rows, run tests
sqlplus /nolog @database/run_phase4_all.sql

# 3. Phase V — Compile functions, procedures, package, run unit & rollback tests + analytics
sqlplus /nolog @plsql/run_phase5_all.sql

# 4. Phase VI — Create HOLIDAYS, SECURITY_AUDIT_LOG, simple/compound triggers, trace, least-privilege & SQLi tests
sqlplus /nolog @plsql/run_phase6_all.sql

# 5. Phase VII — Launch Interactive PHP Innovation Portal connected live to PDB (requires PHP OCI8 enabled)
$env:CIMERWA_DB_PASSWORD = "<your_password>"
php -S localhost:8080 -t innovation
```

### 14.3 End-to-End Data Pipeline (`docs/pipeline/data_pipeline.png`)
![cimerwaTrack 8-Stage Data & Security Pipeline](docs/pipeline/Pipeline.png)

1. **Stage 1 (Phases 0, II) — Data Source:** Raw Kaggle CSV (`1,000` rows, `14` columns) archived in `data/raw/` and documented in [data/dataset_card.md](data/dataset_card.md).
2. **Stage 2 (Phase II) — Quality Check & Design:** Audited 13 quality issues; normalized UNF → 1NF → 2NF → 3NF into a 7-table ERD ([docs/design/erd.png](docs/design/ERD1.png)).
3. **Stage 3 (Phase III) — Database Setup:** Provisioned Oracle PDB `MON_20251SEN201_EMMANUEL_CD_DB`, `EMMANUEL_ADMIN`, and `CIMERWA_DATA`/`CIMERWA_IDX`/`CIMERWA_TEMP`.
4. **Stage 4 (Phase IV) — Cleaning & Loading:** Loaded raw text into `STG_CEMENT_RAW`, cleaned via `06_clean.sql`, and populated `3,271` 3NF rows with `0` orphans.
5. **Stage 5 (Phase V) — Business Logic:** Implemented 4 functions, 4 procedures (`BULK COLLECT`/`FORALL`), `pkg_cimerwa_reconciliation`, and 4 window-function queries.
6. **Stage 6 (Phase VI) — Rules, Security & Auditing:** Added `HOLIDAYS`, 3 simple + 1 compound trigger (preventing `ORA-04091`), autonomous `SECURITY_AUDIT_LOG`, `cimerwa_clerk`, bind-variable SQLi defense, and SQL Trace/TKPROF.
7. **Stage 7 (Phase VII) — Innovation:** Connected PHP 8 (`innovation/index.php`) live to the PDB via Oracle `OCI8` (`oci_bind_by_name`).
8. **Stage 8 (Phase VII) — Final Results:** Delivers real-time Cement distribution KPIs, 89 transit shortage alerts, 67 price-violation logs, Stock/Revenue Gaps, and non-repudiated audit logs.

### 14.4 Challenges & Future Work
- **Challenges & Resolutions:**
  - *Non-OMF PDB datafile paths & SQL*Plus `&` prompts:* Queried `dba_data_files` dynamically for tablespace file paths and added `SET DEFINE OFF` across all scripts.
  - *Mutating table error (`ORA-04091`) on `DAILY_SALES`:* Solved by upgrading the `DAILY_SALES` rule to a 3-section compound trigger (`trg_compound_daily_sales_guard`).
  - *Testing weekday/holiday triggers on any calendar day:* Solved deterministically with `pkg_security_ctx.set_test_date`.
  - *Index suppression in TKPROF:* TX1 (`TO_CHAR(sale_date, ...)`) forced a full table scan (`90` single updates, `0.58s` recursive elapsed); TX2 switched to `idx_daily_sales_dealer_date` + `BULK COLLECT`/`FORALL`.
- **Future Work:**
  - Direct integration with MTN MoMo / commercial bank deposit APIs for automated slip reconciliation.
  - IoT weighbridge and barcode truck-seal sensors to log unloading weights automatically at dealer bays.

### 14.5 Final Presentation
- **Slide Deck (10 Slides):** [docs/presentation/presentation_of_cimerwaTrack.pptx](docs/presentation/presentation_of_cimerwaTrack.pptx)

  -[**login page**](innovation/screenshots/login_page.png)
    - [Dashboard page](innovation/screenshots/dashboard_page.png)
     - [Cement Distribution](innovation/screenshots/cement_distribution.png)
        - [counter sales](innovation/screenshots/count_sale.png)
         - [Dealer and prices](innovation/screenshots/dealer_prices.png)
         - [Stock reconcilation](innovation/screenshots/stock_reconcilation.png)
         - [Security and Audity](innovation/screenshots/security_and_audit_log.png)
**[View Pipeline Diagram](https://viewer.diagrams.net/?tags=%7B%7D&lightbox=1&viewer-ui=classic&highlight=0000ff&edit=_blank&layers=1&nav=1&title=pipeline.drawio&dark=auto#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)**

           ---

## 15. References (APA Format)
- Khengare, K. (2022). *Cement Sales & Demand Dataset (2010–2022)*. Kaggle. https://www.kaggle.com/datasets/kishorkhengare/cement-sales-demand
- Nandal, S. (2023). *Cement Demand Forecasting Dataset*. Kaggle. https://www.kaggle.com/datasets/saritanandal/cement-demand-forecasting-dataset
- National Institute of Statistics of Rwanda [NISR]. (2021). *Establishment Census 2020: Report on Wholesale, Retail Trade, and Distribution Enterprises*. https://www.statistics.gov.rw/publication/establishment-census-2020
- Odoo Community Association. (2023). *Odoo Inventory and Point of Sale (POS) Architectural Documentation (Release 17)*. https://www.odoo.com/documentation/17.0/applications/inventory_and_mrp/inventory.html
- Oracle Corporation. (2025). *Oracle Database PL/SQL Language Reference & Database Security Guide*. Oracle Help Center. https://docs.oracle.com/en/database/oracle/oracle-database/
- Rekik, Y., Sahin, E., & Dallery, Y. (2009). Inventory inaccuracy in retail stores due to theft: An analysis of the benefits of RFID. *International Journal of Production Economics*, 118(1), 189–198. https://doi.org/10.1016/j.ijpe.2008.08.048
- Soto-DelaVega, M., Vásquez, J., & Fuquene-Retamoso, C. E. (2024). Inventory Management System for the case study of a Cement Distributor. *Proceedings of the 22nd LACCEI International Multi-Conference*, Paper 1817, 1–10. https://doi.org/10.18687/LACCEI2024.1.1.1817


