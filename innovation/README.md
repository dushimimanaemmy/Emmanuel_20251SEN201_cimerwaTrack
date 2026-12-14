# Phase VII Innovation — Interactive PHP Portal (`cimerwaTrack`)

**Student:** DUSHIMIMANA Emmanuel (`20251SEN201`)  
**Group:** Monday Grp I (`mon`)  
**Project Keywords:** `Cement distribution`, `Stock reconciliation`, `Revenue leakage detection`  
**Selected Registration Track:** **User Interface (PHP)** connected live to Oracle Database (`MON_20251SEN201_EMMANUEL_CD_DB`).

---

## 1. What It Does
`innovation/index.php` and `innovation/db_config.php` deliver an interactive PHP web interface beyond SQL Developer while keeping **all business rules and security inside Oracle PL/SQL**:
1. **Cement Distribution Custody Monitor:** Reads live trips, bags dispatched, received shortages, and transit theft flags (`theft_flag = 'Y'`) from `DISPATCH_ORDERS`, `STOCK_RECEIPTS`, and `VW_DISPATCH_CUSTODY_REPORT` with a parameterized (`oci_bind_by_name`) dealer filter.
2. **Stock Reconciliation & Clerk PL/SQL Execution:** Invokes `sp_record_daily_sale`, `fn_get_official_bag_price`, and `sp_safe_dealer_lookup` directly on the live PDB using bind variables. Phase VI weekday/holiday triggers (`ORA-20101`) remain strictly enforced even from the PHP UI.
3. **Revenue Leakage Detection & Live Security Audit Log:** Displays net `Stock Gap` and `Revenue Gap` from `MONTHLY_RECONCILIATION` alongside real-time `ALLOWED` / `DENIED` entries in `SECURITY_AUDIT_LOG`.

---

## 2. Tool & Version
- **Language:** PHP 8.x (with Oracle `OCI8` extension: `oci_connect`, `oci_parse`, `oci_bind_by_name`, `oci_execute`)
- **Database Target:** Oracle AI Database 26ai Free — PDB `MON_20251SEN201_EMMANUEL_CD_DB`
- **Built-in Web Server:** `php -S localhost:8080 -t innovation` (or Apache/XAMPP pointing at `innovation/`)

---

## 3. How to Connect to Your PDB & Run
> **Security Notice:** Never commit passwords or `.env` files to GitHub. Supply your password via environment variable or the runtime login bar.

1. Ensure Oracle `OCI8` (`extension=oci8_19` or `php_oci8`) is enabled in `php.ini` and your Oracle 26ai `bin` directory (`C:\APP\DUSHI\PRODUCT\26AI\...`) is on Windows `PATH`.
2. In PowerShell (from the repository root):
   ```powershell
   $env:CIMERWA_DB_HOST = "localhost"
   $env:CIMERWA_DB_PORT = "1521"
   $env:CIMERWA_DB_SERVICE = "MON_20251SEN201_EMMANUEL_CD_DB"
   $env:CIMERWA_DB_USER = "emmanuel_admin"
   $env:CIMERWA_DB_PASSWORD = "<your_password>"

   php -S localhost:8080 -t innovation
   ```
3. Open `http://localhost:8080` in your browser.

---

## 4. Innovation Security Notes
- **Bind Variables Everywhere:** Every SQL/PLSQL call in `innovation/index.php` uses `oci_bind_by_name()`, preventing SQL injection alongside Oracle's regex-checked `sp_safe_dealer_lookup`.
- **No Rule Bypass:** DML still executes through PL/SQL triggers (`trg_restrict_*`, `trg_compound_daily_sales_guard`), so Monday/holiday inserts from the PHP form are blocked with `ORA-20101` and logged autonomously.
- **No Hardcoded Secrets:** Credentials use environment variables or session input with `<your_password>` placeholders in documentation.

---

## 5. Innovation Screenshots (`innovation/screenshots/`)
Save live browser captures showing `MON_20251SEN201_EMMANUEL_CD_DB`:
1. `innovation/screenshots/01_php_kpi_dashboard.png` — Live KPI cards, custody table & reconciliation ledger.
2. `innovation/screenshots/02_php_weekday_trigger_block.png` — Live weekday `sp_record_daily_sale` blocked (`ORA-20101`) + SQLi payload blocked (`-20102`).
3. `innovation/screenshots/03_php_audit_log.png` — Live `SECURITY_AUDIT_LOG` table showing the `DENIED` row generated from the PHP form.
