# Phase II — Logical Data Dictionary \& Relationship Specification

**Course:** INSY 8311 — Database Development with PL/SQL  
**Instructor:** Eric Maniraguha  
**Student Name:** DUSHIMIMANA Emmanuel | **Student ID:** 20251SEN201  
**Email:** `dushimimanaemmanuel92@gmail.com`  
**Group:** Monday Grp I  
**Project:** CIMERWA Cement Dealer Stock Reconciliation and Revenue Integrity System (`cimerwaTrack`)  
**Official Logical ERD:** [docs/design/erd.png](erd.png)

> \*\*Phase II Logical Design Rule:\*\* Per Phase II instructions, physical Oracle SQL data types and sizes (`VARCHAR2`, `NUMBER(10,2)`, etc.) are intentionally excluded here and will be added during \*\*Phase IV\*\* physical implementation.

\---

## 1\. Logical Entity Data Dictionary (7 Entities Matching ERD)

### Entity 1: `DEALER`

Master table representing authorized retail cement dealership outlets selling CIMERWA products across Rwanda.

|Column Name|Key|Meaning|Required?|Unique?|
|-|-|-|-|-|
|`dealer\_id`|**PK**|Unique identifier for each dealership branch (e.g., `DLR-001`).|Yes|Yes|
|`delear\_name`|-|Registered commercial name of the dealership branch.|Yes|Yes|
|`district\_location`|-|Operating Rwandan district (mapped from Kaggle `Location`).|Yes|No|
|`ofiicial\_bag\_price\_rwf`|-|Official CIMERWA retail selling price per 50 kg bag (`8,500 RWF`).|Yes|No|
|`Status`|-|Operational status of the dealership (`ACTIVE` or `SUSPENDED`).|Yes|No|

\---

### Entity 2: `CEMENT\_PRODUCTS`

Lookup catalog entity storing standardized CIMERWA cement grades normalized from `Type of Cements`.

|Column Name|Key|Meaning|Required?|Unique?|
|-|-|-|-|-|
|`product\_id`|**PK**|Unique surrogate identifier for each cement grade (e.g., `PRD-001`).|Yes|Yes|
|`grade\_code`|-|Short standard classification code (`CEM I`, `CEM II`, `CEM III`, `CEM V`).|Yes|Yes|
|`cement\_type\_name`|-|Full product description normalized from the raw dataset.|Yes|Yes|
|`unit\_weight\_kg`|-|Standard packaged weight per cement bag (`50 kg`).|Yes|No|

\---

### Entity 3: `DISPATCH\_ORDERS`

Captures factory warehouse shipments released to commercial trucks for delivery to a dealer outlet.

|Column Name|Key|Meaning|Required?|Unique?|
|-|-|-|-|-|
|`dispatch\_id`|**PK**|Unique identifier for each factory warehouse dispatch order.|Yes|Yes|
|`product\_id`|**FK**|References `CEMENT\_PRODUCTS.product\_id` (grade dispatched).|Yes|No|
|`dealer\_id`|**FK**|References `DEALER.dealer\_id` (destination dealership branch).|Yes|No|
|`driver\_id`|-|Anonymised identifier of the delivery truck driver (`DRV-xxx`).|Yes|No|
|`dispatch\_code`|-|Unique warehouse waybill reference number (e.g., `DSP-2024-0001`).|Yes|Yes|
|`truck\_plate`|-|Registration plate number of the delivery truck.|Yes|No|
|`transport\_cost`|-|Freight transportation cost for the shipment in RWF.|Yes|No|
|`disparch\_qty`|-|Number of 50 kg cement bags loaded and dispatched at the factory.|Yes|No|
|`dispatch\_date`|-|Calendar date the truck departed the CIMERWA warehouse.|Yes|No|

\---

### Entity 4: `STOCK\_RECEIPTS`

Captures physical arrival inspection, count verification, and transit theft detection at the dealership store.

|Column Name|Key|Meaning|Required?|Unique?|
|-|-|-|-|-|
|`receipt\_id`|**PK**|Unique identifier for each delivery receipt verification record.|Yes|Yes|
|`dispatch\_id`|**FK**|References `DISPATCH\_ORDERS.dispatch\_id` (the shipment being received).|Yes|Yes|
|`received\_qty`|-|Actual count of 50 kg bags unloaded and verified at the dealership.|Yes|No|
|`delivery\_days`|-|Number of days taken for road transit from factory to dealership.|Yes|No|
|`received\_date`|-|Calendar date the shipment arrived and was physically counted.|Yes|No|
|`receiver\_id`|-|Anonymised identifier of the receiving store clerk (`RCV-xxx`).|Yes|No|
|`theft\_flag`|-|Trigger-computed transit loss indicator (`'Y'` if `received\_qty < disparch\_qty`, else `'N'`).|Yes|No|

\---

### Entity 5: `DAILY\_SALES`

Records point-of-sale counter cement purchases by retail customers at a dealership branch.

|Column Name|Key|Meaning|Required?|Unique?|
|-|-|-|-|-|
|`sale\_id`|**PK**|Unique identifier for each daily point-of-sale retail transaction.|Yes|Yes|
|`dealer\_id`|**FK**|References `DEALER.dealer\_id` (dealership branch making the sale).|Yes|No|
|`product\_id`|**FK**|References `CEMENT\_PRODUCTS.product\_id` (cement grade sold).|Yes|No|
|`sale\_date`|-|Calendar date of the retail sale transaction.|Yes|No|
|`bags\_sold`|-|Quantity of 50 kg cement bags sold to the customer.|Yes|No|
|`unit\_price`|-|Selling price per bag charged at checkout (validated against `DEALER.ofiicial\_bag\_price\_rwf`).|Yes|No|
|`total\_cash`|-|Total cash collected for the sale (`bags\_sold \* unit\_price`).|Yes|No|
|`promotion\_cost`|-|Promotional or marketing expense associated with the sale (0 if none).|No|No|

\---

### Entity 6: `MONTHLY\_RECONCILIATION`

Month-end dual audit ledger balancing opening stock, verified receipts, counter sales, physical counts, and bank deposits.

|Column Name|Key|Meaning|Required?|Unique?|
|-|-|-|-|-|
|`recon\_id`|**PK**|Unique identifier for each monthly dealership reconciliation record.|Yes|Yes|
|`dealer\_id`|**FK**|References `DEALER.dealer\_id` (dealership branch under audit).|Yes|No|
|`recon\_month`|-|Monthly billing period being audited (e.g., `2024-01`).|Yes|No|
|`opening\_stock`|-|Cement bags carried forward on the floor at the start of the month.|Yes|No|
|`total\_received`|-|Total bags verified in `STOCK\_RECEIPTS` for the dealer during the month.|Yes|No|
|`total\_sold`|-|Total bags sold in `DAILY\_SALES` during the month.|Yes|No|
|`physical\_floor\_count`|-|Actual bags counted physically in the dealer store at month-end.|Yes|No|
|`bank\_deposit\_amount`|-|Verified cash amount deposited to the dealership's commercial bank account.|Yes|No|
|`revenue\_gap`|-|Cash variance (`(total\_sold \* ofiicial\_bag\_price\_rwf) - bank\_deposit\_amount`).|Yes|No|
|`stock\_gap`|-|Physical bag variance (`(opening\_stock + total\_received) - (total\_sold + physical\_floor\_count)`).|Yes|No|
|`recon\_status`|-|Audit outcome status (`'BALANCED'` when both gaps equal 0, `'DISCREPANCY'` otherwise).|Yes|No|

\---

### Entity 7: `AUDIT\_LOG`

Immutable system shadow log capturing database user actions, DML operations, affected table/record IDs, and before/after values.

|Column Name|Key|Meaning|Required?|Unique?|
|-|-|-|-|-|
|`audit\_id`|**PK**|Unique sequential identifier for each audit log entry.|Yes|Yes|
|`username`|**FK**|Database user / session actor who executed or attempted the transaction.|Yes|No|
|`action\_type`|-|Security or business event classification (`THEFT\_ALERT`, `PRICE\_REJECT`, `RECON\_AUDIT`).|Yes|No|
|`old\_value`|-|Previous field value or expected baseline value prior to the event.|No|No|
|`new\_value`|-|New value, shortage figure, or rejected unauthorized input captured by trigger.|Yes|No|
|`operation`|-|Database DML operation that fired the trigger (`INSERT`, `UPDATE`, or `DELETE`).|Yes|No|
|`table\_name`|-|Name of the audited source table (e.g., `DISPATCH\_ORDERS`, `STOCK\_RECEIPTS`, `DAILY\_SALES`).|Yes|No|
|`record\_id`|-|Primary key value of the specific row modified or flagged in `table\_name`.|Yes|No|

\---

## 2\. Logical Relationships, Cardinality \& Optionality (Crow's-Foot Notation)

|Parent Entity|Child Entity|Linking Key|Cardinality \& Optionality|Crow's-Foot Notation|Business Rule Explanation|
|-|-|-|-|-|-|
|**`DEALER`**|**`DISPATCH\_ORDERS`**|`dealer\_id`|**1** (Mandatory) to **0..N** (Optional many)|`\|\|--o{`|Each dispatch order goes to one registered dealer; a dealer may receive zero or many dispatch orders.|
|**`CEMENT\_PRODUCTS`**|**`DISPATCH\_ORDERS`**|`product\_id`|**1** (Mandatory) to **0..N** (Optional many)|`\|\|--o{`|Each dispatch order carries one cement product grade; a cement grade appears in zero or many dispatches.|
|**`DISPATCH\_ORDERS`**|**`STOCK\_RECEIPTS`**|`dispatch\_id`|**1** (Mandatory) to **0..1** (Optional one)|`\|\|--o\|`|A dispatch order generates at most one stock receipt once delivered (zero while still in transit).|
|**`DEALER`**|**`STOCK\_RECEIPTS`**|*via `DISPATCH\_ORDERS.dealer\_id`*|**1** (Mandatory) to **0..N** (Optional many)|`\|\|--o{`|Each dealer accumulates zero or many verified stock receipts corresponding to its incoming dispatches.|
|**`DEALER`**|**`DAILY\_SALES`**|`dealer\_id`|**1** (Mandatory) to **0..N** (Optional many)|`\|\|--o{`|Every daily sale occurs at one dealership branch; a dealership records zero or many sales transactions.|
|**`CEMENT\_PRODUCTS`**|**`DAILY\_SALES`**|`product\_id`|**1** (Mandatory) to **0..N** (Optional many)|`\|\|--o{`|Each daily sale involves one cement product grade; a cement grade can be sold in zero or many sales.|
|**`DEALER`**|**`MONTHLY\_RECONCILIATION`**|`dealer\_id`|**1** (Mandatory) to **0..N** (Optional many)|`\|\|--o{`|Each monthly reconciliation statement audits one dealer; a dealer has zero or many monthly audits over time.|
|**`DISPATCH\_ORDERS`** *(and audited tables)*|**`AUDIT\_LOG`**|`table\_name`, `record\_id`|**0..1** (Optional) to **0..N** (Optional many)|`o\|--o{`|An operational record generates zero audit entries if unchanged/clean, or many audit entries when modified or flagged by PL/SQL triggers.|



