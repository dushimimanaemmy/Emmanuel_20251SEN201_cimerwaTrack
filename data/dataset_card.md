# Dataset Card — CIMERWA Cement Dealer Stock Reconciliation \& Revenue Integrity System

## 1\. Raw Dataset Overview (Phase II — Task 1)

|Attribute|Description|
|-|-|
|**Raw File Name (Untouched)**|`data/raw/kaggle\_cement\_demand\_forecasting\_raw.csv`|
|**Source Name**|Kaggle: *Cement Demand Forecasting Dataset*|
|**Source Link**|[https://www.kaggle.com/datasets/saritanandal/cement-demand-forecasting-dataset](https://www.kaggle.com/datasets/saritanandal/cement-demand-forecasting-dataset)|
|**Secondary Reference (Phase 0)**|Kaggle: *Cement Sales \& Demand* by Kishor Khengare ([https://www.kaggle.com/datasets/kishorkhengare/cement-sales-demand](https://www.kaggle.com/datasets/kishorkhengare/cement-sales-demand))|
|**Licence**|CC0: Public Domain / Open educational \& research use|
|**Format**|CSV (UTF-8, comma-separated, 14 columns)|
|**File Size**|**115,342 bytes** (112.6 KB)|
|**Total Records**|**1,000 records** (exceeds the $\\ge 500$ minimum requirement)|
|**Date Collected / Snapshot Date**|`2023-06-19` (Kaggle dataset release snapshot; downloaded into repo 2026-11-24)|
|**Anonymisation Status**| **Anonymous.** Contains aggregate regional market locations, demand tonnage, logistics distance/cost, and product grades. Zero personal names, phone numbers, emails, or national ID numbers appear in the raw file.|
|**What One Record Represents**|One cement demand, inventory, transportation logistics, and sales observation for a given regional location (`Location`), cement product grade (`Type of Cements`), and delivery profile (`Transportation Distance (km)`, `Time Taken for Delivery (days)`, `Price`, `Sales`).|

> \*\*Raw Data Integrity Rule:\*\* The file `data/raw/kaggle\_cement\_demand\_forecasting\_raw.csv` is stored \*\*exactly as downloaded\*\* and has \*\*not been modified\*\*.

\---

## 2\. Data Quality Audit \& Reported Counts (Phase II — Task 2)

A programmatic audit (`1,000` rows $\\times$ `14` columns) was performed on `data/raw/kaggle\_cement\_demand\_forecasting\_raw.csv`. **No issues have been fixed yet**; all cleaning, unit conversion, and type casting are deferred to **Phase IV**.

|#|Quality Dimension / Issue Checked|Observed Count|Details \& Impact on Database Design|
|-:|-|-:|-|
|**1**|**Missing Primary / Foreign Keys (IDs)**|**1,000 rows (100%)**|Zero unique identifier columns (`dispatch\_id`, `dealer\_id`, `receipt\_id`, `sale\_id`) exist in the raw CSV; surrogate PK/FK IDs must be assigned during normalization.|
|**2**|**Identical Constant Date**|**1,000 rows (100%)**|Every row carries the exact same text date `'2023-06-19'` stored as string; lacks multi-month spread required for monthly reconciliation testing.|
|**3**|**Dates Stored as Raw Text**|**1,000 values**|`Date` (`'2023-06-19'`) is unparsed text rather than Oracle `DATE` format.|
|**4**|**Boolean / Flag Stored as Text**|**1,000 values**|`Promotion` contains text strings `'No'` (**508 rows**) and `'Yes'` (**492 rows**) instead of standard `'N'` / `'Y'` single-character flags.|
|**5**|**Repeated Regional Locations (0NF/2NF)**|**1,000 rows across 10 cities**|`Location` repeats across 10 cities (`Marseille`: 128, `Lille`: 106, `Lyon`: 105, `Paris`: 104, `Nice`: 99, `Nantes`: 99, `Bordeaux`: 93, `Strasbourg`: 93, `Toulouse`: 87, `Montpellier`: 86), causing severe data redundancy (`Population` and `GDP Growth (%)` depend on location).|
|**6**|**Repeated Long Cement Grade Strings (3NF)**|**1,000 rows across 4 grades**|`Type of Cements` repeats 4 verbose strings (`Composite Portland Cements CEM II/A or B`: 266, `Portland Cements CEM I`: 254, `Composite cements CEM V/A or B`: 247, `Blast furnace cements CEM III/A or B`: 233).|
|**7**|**Sales Exceeding Inventory Levels**|**89 rows (8.9%)**|Rows where raw `Sales` (`101–9,998`) exceeds available `Inventory Levels` (`1,075–49,873`), violating stock integrity without proper receipt sequencing.|
|**8**|**Sales Exceeding Historical Demand**|**46 rows (4.6%)**|Rows where `Sales` exceeds `Historical Demand`.|
|**9**|**Negative Macroeconomic GDP Values**|**344 rows (34.4%)**|`GDP Growth (%)` ranges from `-5.0%` to `+9.99%`; negative values are valid macro indicators but irrelevant to dealership retail sales ledgers.|
|**10**|**Low Price Outliers (< 80 currency units)**|**67 rows (6.7%)**|Raw `Price` spans `50.25` to `499.32`; the 67 low-price outliers map cleanly to unauthorized price discounting anomalies (`< 8,500 RWF`) in our business process.|
|**11**|**Unit \& Currency Mismatch**|**1,000 rows (100%)**|Quantities are measured in metric **tons** and generic currency rather than Rwandan CIMERWA **50 kg bags** and **RWF (8,500 RWF/bag)**; cities are French (`Paris`, `Nice`, etc.) and must be mapped to Rwandan dealer districts (`Kigali`, `Musanze`, `Rusizi`, etc.).|
|**12**|**Missing / Null / Blank Cells**|**0 cells (0%)**|All 14,000 cells across 1,000 rows are non-empty (`0` nulls/NAs).|
|**13**|**Exact Duplicate Full Rows**|**0 rows (0%)**|All 1,000 combinations of attributes are distinct.|

\---

## 3\. Summary Readiness for Phase II Normalization

* **Threshold Verification:** **1,000 raw records** $\\ge$ 500 required records.
* **Privacy Verification:** Zero PII .
* **Preservation:** Raw CSV remains untouched in `data/raw/kaggle\_cement\_demand\_forecasting\_raw.csv`; all transformations documented in [docs/design/normalization.md](../docs/design/normalization.md).

