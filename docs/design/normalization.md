# Phase II — Data Sourcing, Normalization and Logical Design

**Course:** INSY 8311 — Database Development with PL/SQL  
**Instructor:** Eric Maniraguha  
**Student Name:** DUSHIMIMANA Emmanuel | **Student ID:** 20251SEN201  
**Email:** `dushimimanaemmanuel92@gmail.com`  
**Group:** Monday Grp I  
**Project:** CIMERWA Cement Dealer Stock Reconciliation and Revenue Integrity System (`cimerwaTrack`)  
**Raw Dataset:** [data/raw/kaggle\_cement\_demand\_forecasting\_raw.csv](../../data/raw/kaggle_cement_demand_forecasting_raw.csv) (1,000 records, 14 columns — **untouched raw data**)  
**Dataset Source:** [Kaggle Cement Demand Forecasting Dataset](https://www.kaggle.com/datasets/saritanandal/cement-demand-forecasting-dataset)  
**Logical ERD:** [docs/design/erd.png](erd.png)

\---

## Task 3: Identification of Entities (3NF)

Analyzing our raw 14-column Kaggle dataset alongside the CIMERWA dealer stock-and-revenue business process, the flat dataset is decomposed into **seven (7) related entities in Third Normal Form (3NF)** matching our logical ERD:

1. **`DEALER`**: Master entity storing dealership branches (`dealer\_id`, `delear\_name`, `district\_location`, `ofiicial\_bag\_price\_rwf`, `Status`).
2. **`CEMENT\_PRODUCTS`**: Normalized product grade lookup catalog (`product\_id`, `grade\_code`, `cement\_type\_name`, `unit\_weight\_kg`).
3. **`DISPATCH\_ORDERS`**: Factory warehouse shipments released to delivery trucks (`dispatch\_id`, `product\_id`, `dealer\_id`, `driver\_id`, `dispatch\_code`, `truck\_plate`, `transport\_cost`, `disparch\_qty`, `dispatch\_date`).
4. **`STOCK\_RECEIPTS`**: Dealership arrival verification and transit theft flagging (`receipt\_id`, `dispatch\_id`, `received\_qty`, `delivery\_days`, `received\_date`, `receiver\_id`, `theft\_flag`).
5. **`DAILY\_SALES`**: Point-of-sale customer checkout transactions (`sale\_id`, `dealer\_id`, `product\_id`, `sale\_date`, `bags\_sold`, `unit\_price`, `total\_cash`, `promotion\_cost`).
6. **`MONTHLY\_RECONCILIATION`**: Month-end inventory and cash audit ledger (`recon\_id`, `dealer\_id`, `recon\_month`, `opening\_stock`, `total\_received`, `total\_sold`, `physical\_floor\_count`, `bank\_deposit\_amount`, `revenue\_gap`, `stock\_gap`, `recon\_status`).
7. **`AUDIT\_LOG`**: Tamper-proof database audit trail tracking users, operations, affected tables, and old/new values (`audit\_id`, `username`, `action\_type`, `old\_value`, `new\_value`, `operation`, `table\_name`, `record\_id`).

> \*\*Raw-Data Fidelity Note:\*\* Per Phase II instructions (\*"Do not fix anything yet; you will clean the data in Phase IV"\*), the normalization tables below use the \*\*exact raw values\*\* from Rows 1–4 of `data/raw/kaggle\_cement\_demand\_forecasting\_raw.csv`. Columns required by our ERD business workflow that are not present in the raw Kaggle CSV (such as surrogate PKs, truck/driver IDs, trigger-computed theft flags, and Phase V/VI reconciliation/audit logs) are clearly marked as \*\*System/Operational Columns\*\* to be populated in Phases IV–VI.

\---

## Task 4: Normalisation Step-by-Step (UNF → 1NF → 2NF → 3NF)

### Stage 0: Unnormalised Form (UNF)

The raw dataset arrives as a flat, unkeyed wide CSV file of 14 columns combining location macro-indicators, warehouse inventory levels, delivery logistics, cement grades, and sales figures in every row without primary keys or entity separation.

**Real Sample Rows (UNF — `kaggle\_cement\_demand\_forecasting\_raw.csv`, Rows 1–4):**

|Location|GDP Growth (%)|Population|Historical Demand (tons)|Inventory Levels (tons)|Transportation Distance (km)|Transportation Costs|Time Taken for Delivery (days)|Date|Price|Sales|Promotion|Promotion Cost|Type of Cements|
|-|-:|-:|-:|-:|-:|-:|-:|-|-:|-:|-|-:|-|
|Nice|-1.06|9049719|62001|16826|466.75|78.67|7|2023-06-19|348.66|2752|No|2792|Composite cements CEM V/A or B|
|Nantes|5.48|9248513|94949|11125|86.17|405.55|9|2023-06-19|431.18|7315|No|3417.17|Composite Portland Cements CEM II/A or B|
|Paris|8.61|377321|52614|8136|378.71|749.46|9|2023-06-19|227.8|2619|No|1398.22|Blast furnace cements CEM III/A or B|
|Lyon|6.09|8794833|61258|45883|295.38|97.44|7|2023-06-19|208.7|7899|No|1150.05|Portland Cements CEM I|

\---

### Stage 1: First Normal Form (1NF)

* **Dependency Removed (1 sentence):** Removed the unkeyed flat-file repeating group structure by ensuring every cell holds a single atomic value, removing redundant flag/macro columns (`GDP Growth (%)`, `Population`, `Transportation Distance (km)`, `Promotion`), and assigning a unique primary identifier (`record\_id`) to each row.

**Real Sample Rows (1NF — Exact Raw Values Keyed by `record\_id`):**

|record\_id (PK)|Location|Type of Cements|Historical Demand (tons)|Inventory Levels (tons)|Transportation Costs|Time Taken for Delivery (days)|Date|Price|Sales|Promotion Cost|
|-:|-|-|-:|-:|-:|-:|-|-:|-:|-:|
|**1**|Nice|Composite cements CEM V/A or B|62001|16826|78.67|7|2023-06-19|348.66|2752|2792|
|**2**|Nantes|Composite Portland Cements CEM II/A or B|94949|11125|405.55|9|2023-06-19|431.18|7315|3417.17|
|**3**|Paris|Blast furnace cements CEM III/A or B|52614|8136|749.46|9|2023-06-19|227.8|2619|1398.22|
|**4**|Lyon|Portland Cements CEM I|61258|45883|97.44|7|2023-06-19|208.7|7899|1150.05|

\---

### Stage 2: Second Normal Form (2NF)

* **Split 1 — `DEALER` (1 sentence):** Removed partial dependency because location-level dealer attributes (`district\_location`, `delear\_name`, `ofiicial\_bag\_price\_rwf`, `Status`) depend only on `dealer\_id` rather than individual shipment or sales transactions.
* **Split 2 — `CEMENT\_PRODUCTS` (1 sentence):** Removed partial dependency because product description attributes (`cement\_type\_name`, `grade\_code`, `unit\_weight\_kg`) depend solely on `product\_id` and repeated verbatim across all 1,000 raw records.

**Real Sample Rows (2NF — `DEALER` Split from `Location`):**

|dealer\_id (PK)|delear\_name *(derived in Phase IV)*|district\_location *(raw `Location`)*|ofiicial\_bag\_price\_rwf *(Phase IV std)*|Status|
|-|-|-|-:|-|
|**DLR-005**|Dealer - Nice|Nice|*(raw `Price` / 8500 in Ph IV)*|ACTIVE|
|**DLR-006**|Dealer - Nantes|Nantes|*(raw `Price` / 8500 in Ph IV)*|ACTIVE|
|**DLR-001**|Dealer - Paris|Paris|*(raw `Price` / 8500 in Ph IV)*|ACTIVE|
|**DLR-002**|Dealer - Lyon|Lyon|*(raw `Price` / 8500 in Ph IV)*|ACTIVE|

**Real Sample Rows (2NF — `CEMENT\_PRODUCTS` Split from `Type of Cements`):**

|product\_id (PK)|grade\_code|cement\_type\_name *(raw `Type of Cements`)*|unit\_weight\_kg|
|-|-|-|-:|
|**PRD-005**|CEM V|Composite cements CEM V/A or B|50|
|**PRD-002**|CEM II|Composite Portland Cements CEM II/A or B|50|
|**PRD-003**|CEM III|Blast furnace cements CEM III/A or B|50|
|**PRD-001**|CEM I|Portland Cements CEM I|50|

**Real Sample Rows (2NF — Remaining Operational Transactions Linked by FKs):**

|record\_id (PK)|dealer\_id (FK)|product\_id (FK)|Historical Demand|Inventory Levels|Transportation Costs|Delivery Days|Date|Price|Sales|Promotion Cost|
|-:|-|-|-:|-:|-:|-:|-|-:|-:|-:|
|**1**|DLR-005|PRD-005|62001|16826|78.67|7|2023-06-19|348.66|2752|2792|
|**2**|DLR-006|PRD-002|94949|11125|405.55|9|2023-06-19|431.18|7315|3417.17|
|**3**|DLR-001|PRD-003|52614|8136|749.46|9|2023-06-19|227.8|2619|1398.22|
|**4**|DLR-002|PRD-001|61258|45883|97.44|7|2023-06-19|208.7|7899|1150.05|

\---

### Stage 3: Third Normal Form (3NF)

* **Split 1 — `DISPATCH\_ORDERS` \& `STOCK\_RECEIPTS` (1 sentence):** Removed transitive dependency by separating factory warehouse shipment details into `DISPATCH\_ORDERS` (`dispatch\_id`) and physical delivery arrival verification into `STOCK\_RECEIPTS` (`receipt\_id`), while removing redundant `dealer\_id` and derived `shortage\_qty` from `STOCK\_RECEIPTS` so every attribute depends solely on its table's primary key.
* **Split 2 — `DAILY\_SALES` (1 sentence):** Removed transitive dependency by isolating point-of-sale transaction metrics (`sale\_date`, `bags\_sold`, `unit\_price`, `total\_cash`, `promotion\_cost`) under `sale\_id` because customer purchases are independent events from factory truck dispatches.
* **Split 3 — `MONTHLY\_RECONCILIATION` \& `AUDIT\_LOG` (1 sentence):** Removed transitive dependency by isolating monthly dealer stock/cash balance summaries (`opening\_stock` from raw `Inventory Levels`, plus Phase V/VI audit totals) under `recon\_id`, and system security/trigger logs under `audit\_id`.

#### Table 1: `DEALER`

|dealer\_id (PK)|delear\_name|district\_location *(raw `Location`)*|ofiicial\_bag\_price\_rwf|Status|
|-|-|-|-|-|
|**DLR-005**|Dealer - Nice *(Phase IV: Rusizi)*|Nice|*(Phase IV: 8500)*|ACTIVE|
|**DLR-006**|Dealer - Nantes *(Phase IV: Muhanga)*|Nantes|*(Phase IV: 8500)*|ACTIVE|
|**DLR-001**|Dealer - Paris *(Phase IV: Kigali)*|Paris|*(Phase IV: 8500)*|ACTIVE|
|**DLR-002**|Dealer - Lyon *(Phase IV: Musanze)*|Lyon|*(Phase IV: 8500)*|ACTIVE|

#### Table 2: `CEMENT\_PRODUCTS`

|product\_id (PK)|grade\_code|cement\_type\_name *(raw `Type of Cements`)*|unit\_weight\_kg|
|-|-|-|-:|
|**PRD-005**|CEM V|Composite cements CEM V/A or B|50|
|**PRD-002**|CEM II|Composite Portland Cements CEM II/A or B|50|
|**PRD-003**|CEM III|Blast furnace cements CEM III/A or B|50|
|**PRD-001**|CEM I|Portland Cements CEM I|50|

#### Table 3: `DISPATCH\_ORDERS` *(Raw `Historical Demand`, `Transportation Costs`, `Date` + Operational IDs)*

|dispatch\_id (PK)|product\_id (FK)|dealer\_id (FK)|driver\_id *(op.)*|dispatch\_code *(op.)*|truck\_plate *(op.)*|transport\_cost *(raw)*|disparch\_qty *(raw Demand)*|dispatch\_date *(raw `Date`)*|
|-:|-|-|-|-|-|-:|-:|-|
|**1**|PRD-005|DLR-005|*Phase IV*|*Phase IV*|*Phase IV*|78.67|62001|2023-06-19|
|**2**|PRD-002|DLR-006|*Phase IV*|*Phase IV*|*Phase IV*|405.55|94949|2023-06-19|
|**3**|PRD-003|DLR-001|*Phase IV*|*Phase IV*|*Phase IV*|749.46|52614|2023-06-19|
|**4**|PRD-001|DLR-002|*Phase IV*|*Phase IV*|*Phase IV*|97.44|61258|2023-06-19|

#### Table 4: `STOCK\_RECEIPTS` *(Raw `Time Taken for Delivery`, `Date` + Receipt Verification Fields)*

|receipt\_id (PK)|dispatch\_id (FK)|received\_qty *(Phase IV/VI)*|delivery\_days *(raw)*|received\_date *(raw `Date`)*|receiver\_id *(op.)*|theft\_flag *(Phase VI trigger)*|
|-:|-:|-|-:|-|-|-|
|**1**|1|*Counted at arrival (Ph IV)*|7|2023-06-19|*Phase IV*|*Trigger: Y/N*|
|**2**|2|*Counted at arrival (Ph IV)*|9|2023-06-19|*Phase IV*|*Trigger: Y/N*|
|**3**|3|*Counted at arrival (Ph IV)*|9|2023-06-19|*Phase IV*|*Trigger: Y/N*|
|**4**|4|*Counted at arrival (Ph IV)*|7|2023-06-19|*Phase IV*|*Trigger: Y/N*|

#### Table 5: `DAILY\_SALES` *(Raw `Date`, `Sales`, `Price`, `Promotion Cost` + Derived `total\_cash = Sales \* Price`)*

|sale\_id (PK)|dealer\_id (FK)|product\_id (FK)|sale\_date *(raw `Date`)*|bags\_sold *(raw `Sales`)*|unit\_price *(raw `Price`)*|total\_cash *(Sales × Price)*|promotion\_cost *(raw)*|
|-:|-|-|-|-:|-:|-:|-:|
|**1**|DLR-005|PRD-005|2023-06-19|2752|348.66|959512.32|2792|
|**2**|DLR-006|PRD-002|2023-06-19|7315|431.18|3154081.70|3417.17|
|**3**|DLR-001|PRD-003|2023-06-19|2619|227.8|596608.20|1398.22|
|**4**|DLR-002|PRD-001|2023-06-19|7899|208.7|1648521.30|1150.05|

#### Table 6: `MONTHLY\_RECONCILIATION` *(Raw `Inventory Levels` as `opening\_stock` + Phase V/VI Reconciliation Calculations)*

|recon\_id (PK)|dealer\_id (FK)|recon\_month|opening\_stock *(raw Inventory)*|total\_received|total\_sold|physical\_floor\_count|bank\_deposit\_amount|revenue\_gap|stock\_gap|recon\_status|
|-:|-|-|-:|-|-|-|-|-|-|-|
|**1**|DLR-005|2023-06|16826|*Phase V*|*Phase V*|*Phase IV*|*Phase IV*|*Phase V*|*Phase V*|*PENDING*|
|**2**|DLR-006|2023-06|11125|*Phase V*|*Phase V*|*Phase IV*|*Phase IV*|*Phase V*|*Phase V*|*PENDING*|
|**3**|DLR-001|2023-06|8136|*Phase V*|*Phase V*|*Phase IV*|*Phase IV*|*Phase V*|*Phase V*|*PENDING*|
|**4**|DLR-002|2023-06|45883|*Phase V*|*Phase V*|*Phase IV*|*Phase IV*|*Phase V*|*Phase V*|*PENDING*|

#### Table 7: `AUDIT\_LOG` *(System Security \& Trigger Table — Populated Automatically in Phase VI)*

|audit\_id (PK)|username (FK)|action\_type|old\_value|new\_value|operation|table\_name|record\_id|
|-|-|-|-|-|-|-|-|
|*Auto-generated by PL/SQL trigger in Phase VI*|*Oracle session `USER`*|*e.g., `THEFT\_ALERT` / `PRICE\_REJECT`*|*Prior state*|*New / rejected state*|*`INSERT`/`UPDATE`/`DELETE`*|*Source table*|*Target row PK*|

\---

## Task 5: Raw Field Mapping \& Phase IV Cleaning Checklist

### 5A. All 14 Raw CSV Fields Mapped to Target Tables or Dropped

|#|Raw CSV Column|Target Table \& Column|Decision|Phase IV Cleaning \& Type Conversion Checklist|
|-:|-|-|-|-|
|**1**|`Location`|`DEALER.district\_location`|**Mapped**|Trim whitespace, standardize case, and map the 10 distinct raw cities (`Nice`, `Nantes`, `Paris`, `Lyon`, etc.) to 10 dealer branches (`DEALER.dealer\_id`, `delear\_name`); store as text.|
|**2**|`GDP Growth (%)`|*None*|**Dropped**|Regional macroeconomic indicator irrelevant to dealer cement inventory and cash reconciliation; discarded before Phase IV load.|
|**3**|`Population`|*None*|**Dropped**|City population figure irrelevant to cement bag custody and sales accounting; discarded.|
|**4**|`Historical Demand (tons)`|`DISPATCH\_ORDERS.disparch\_qty`|**Mapped**|Convert text/numeric tons to integer number (`NUMBER`) and calibrate to standard 50 kg bag truckloads (`100–500` bags) in Phase IV.|
|**5**|`Inventory Levels (tons)`|`MONTHLY\_RECONCILIATION.opening\_stock`|**Mapped**|Convert text/numeric tonnage (`1,075–49,873`) to integer number (`NUMBER`) representing opening bag inventory.|
|**6**|`Transportation Distance (km)`|*None*|**Dropped**|Replaced in core tables by delivery transit duration (`STOCK\_RECEIPTS.delivery\_days`) and freight fee (`DISPATCH\_ORDERS.transport\_cost`); used only as an ETL risk criterion (> 415 km) before dropping.|
|**7**|`Transportation Costs`|`DISPATCH\_ORDERS.transport\_cost`|**Mapped**|Convert text decimal (`78.67–999+`) to numeric currency (`NUMBER`) and calibrate to RWF in Phase IV.|
|**8**|`Time Taken for Delivery (days)`|`STOCK\_RECEIPTS.delivery\_days`|**Mapped**|Convert raw string value (`1–10`) to integer number (`NUMBER`) of transit days.|
|**9**|`Date`|`DISPATCH\_ORDERS.dispatch\_date`, `STOCK\_RECEIPTS.received\_date`, `DAILY\_SALES.sale\_date`|**Mapped**|Convert unparsed constant text `'2023-06-19'` using `TO\_DATE(col, 'YYYY-MM-DD')` to Oracle `DATE`, and distribute chronologically across monthly cycles in Phase IV.|
|**10**|`Price`|`DAILY\_SALES.unit\_price` \& `DEALER.ofiicial\_bag\_price\_rwf`|**Mapped**|Convert text decimal (`50.25–499.32`) to numeric (`NUMBER`); standardize official bag rate to `8,500 RWF` while keeping the 67 low-price outliers (`< 80`) as test anomalies for price trigger rejection.|
|**11**|`Sales`|`DAILY\_SALES.bags\_sold`|**Mapped**|Convert raw integer (`101–9,998`) to numeric (`NUMBER`) and scale to realistic counter bag transactions (`5–80` bags) in Phase IV.|
|**12**|`Promotion`|*None (Consolidated)*|**Dropped**|Redundant `'Yes'`/`'No'` text (`508` `'No'`, `492` `'Yes'`) superseded by numeric `DAILY\_SALES.promotion\_cost`.|
|**13**|`Promotion Cost`|`DAILY\_SALES.promotion\_cost`|**Mapped**|Convert text decimal to numeric (`NUMBER`) and normalize `'No'` promotion rows to `0` if required by business rules in Phase IV.|
|**14**|`Type of Cements`|`CEMENT\_PRODUCTS.cement\_type\_name`|**Mapped**|Deduplicate the 4 repeating text strings into 4 lookup rows in `CEMENT\_PRODUCTS` and extract `grade\_code` (`CEM I`, `CEM II`, `CEM III`, `CEM V`).|

### 5B. Source Transparency of ERD Columns Not Present in Raw CSV

To bridge the raw Kaggle market dataset with the full CIMERWA custody-and-audit database process, the remaining ERD attributes originate as follows:

* **Normalization Keys:** `dealer\_id`, `product\_id`, `dispatch\_id`, `receipt\_id`, `sale\_id`, `recon\_id`, `audit\_id` (generated surrogate PKs/FKs).
* **Business-Process Operational Columns (Populated in Phase IV):** `DEALER.delear\_name`, `DEALER.Status`, `CEMENT\_PRODUCTS.unit\_weight\_kg` (`50`), `DISPATCH\_ORDERS.driver\_id`, `dispatch\_code`, `truck\_plate`, `STOCK\_RECEIPTS.received\_qty`, `receiver\_id`, `MONTHLY\_RECONCILIATION.physical\_floor\_count`, `bank\_deposit\_amount`.
* **PL/SQL Automated / Derived Columns (Populated in Phases V–VI):** `DAILY\_SALES.total\_cash` (`bags\_sold \* unit\_price`), `STOCK\_RECEIPTS.theft\_flag`, `MONTHLY\_RECONCILIATION.total\_received`, `total\_sold`, `revenue\_gap`, `stock\_gap`, `recon\_status`, and all `AUDIT\_LOG` columns.

\---

## 5-Minute In-Class Defense Walkthrough (Tracing Raw Row 1)

* **Raw File Entry (`data/raw/kaggle\_cement\_demand\_forecasting\_raw.csv`, Row 1 / line 2):**  
`Nice, -1.06, 9049719, 62001, 16826, 466.75, 78.67, 7, 2023-06-19, 348.66, 2752, No, 2792, Composite cements CEM V/A or B`
* **Exact Mapping of Every Value into Our 3NF Tables:**

  1. `Nice` $\\rightarrow$ **`DEALER`** (`dealer\_id = 'DLR-005'`, `district\_location = 'Nice'`)
  2. `Composite cements CEM V/A or B` $\\rightarrow$ **`CEMENT\_PRODUCTS`** (`product\_id = 'PRD-005'`, `grade\_code = 'CEM V'`, `cement\_type\_name = 'Composite cements CEM V/A or B'`)
  3. `62001`, `78.67`, `2023-06-19` $\\rightarrow$ **`DISPATCH\_ORDERS`** (`dispatch\_id = 1`, `product\_id = 'PRD-005'`, `dealer\_id = 'DLR-005'`, `disparch\_qty = 62001`, `transport\_cost = 78.67`, `dispatch\_date = '2023-06-19'`)
  4. `7`, `2023-06-19` $\\rightarrow$ **`STOCK\_RECEIPTS`** (`receipt\_id = 1`, `dispatch\_id = 1`, `delivery\_days = 7`, `received\_date = '2023-06-19'`)
  5. `2752`, `348.66`, `2792`, `2023-06-19` $\\rightarrow$ **`DAILY\_SALES`** (`sale\_id = 1`, `dealer\_id = 'DLR-005'`, `product\_id = 'PRD-005'`, `bags\_sold = 2752`, `unit\_price = 348.66`, `total\_cash = 959512.32`, `promotion\_cost = 2792`, `sale\_date = '2023-06-19'`)
  6. `16826` $\\rightarrow$ **`MONTHLY\_RECONCILIATION`** (`recon\_id = 1`, `dealer\_id = 'DLR-005'`, `opening\_stock = 16826`)
  7. `-1.06`, `9049719`, `466.75`, `No` $\\rightarrow$ **Dropped** per Task 5 mapping checklist.

