<?php
/* =============================================================================
 * SCRIPT NAME: innovation/index.php
 * STUDENT NAME: DUSHIMIMANA Emmanuel
 * STUDENT ID:   20251SEN201
 * GROUP:        Monday Grp I (mon)
 * PROJECT NAME: cimerwaTrack (CIMERWA Cement Dealer Stock Reconciliation & Revenue Integrity System)
 * KEYWORDS:     Cement distribution, Stock reconciliation, Revenue leakage detection
 * INSTRUCTOR:   Eric Maniraguha
 * COURSE:       INSY 8311 - Database Development with PL/SQL
 * PHASE:        Phase VII - Documentation, Innovation and Final Presentation
 * =============================================================================
 * PURPOSE:
 * Full interactive PHP 8 dashboard connected LIVE to Oracle 26ai PDB
 * MON_20251SEN201_EMMANUEL_CD_DB via OCI8 bind variables (oci_bind_by_name).
 * Supports real Insert / Update / Delete / Reconcile / Audit / Security actions
 * so users & admins operate the entire system without opening SQL Developer,
 * while all PL/SQL triggers and validation rules stay enforced at database tier.
 * ============================================================================= */

require_once __DIR__ . '/db_config.php';

$cfg = get_db_config();
$conn_error = null;
$conn = get_oracle_connection($conn_error);

$page = $_GET['page'] ?? 'overview';
$allowed_pages = ['overview', 'distribution', 'sales', 'dealers', 'reconciliation', 'security'];
if (!in_array($page, $allowed_pages, true)) {
    $page = 'overview';
}

$flash_msg = null;
$flash_type = 'ok'; // ok | err
$pdb_name = 'Not Connected';
$db_user = strtoupper($cfg['user']);
$is_clerk = (strtoupper($cfg['user']) === 'CIMERWA_CLERK');

function fetch_rows($conn, string $sql, array $binds = []): array {
    $rows = [];
    $stmt = @oci_parse($conn, $sql);
    if (!$stmt) {
        return $rows;
    }
    foreach ($binds as $k => $v) {
        oci_bind_by_name($stmt, $k, $binds[$k]);
    }
    if (@oci_execute($stmt)) {
        while ($r = oci_fetch_assoc($stmt)) {
            $rows[] = $r;
        }
    }
    oci_free_statement($stmt);
    return $rows;
}

function set_session_sim_date($conn, string $sim_date): void {
    if ($sim_date !== '') {
        $st = oci_parse($conn, "BEGIN pkg_security_ctx.set_test_date(TO_DATE(:dt, 'YYYY-MM-DD')); END;");
        oci_bind_by_name($st, ':dt', $sim_date);
        @oci_execute($st);
        oci_free_statement($st);
    }
}

function clear_session_sim_date($conn): void {
    $st = @oci_parse($conn, "BEGIN pkg_security_ctx.clear_test_date; END;");
    if ($st) {
        @oci_execute($st);
        oci_free_statement($st);
    }
}

if ($conn) {
    $ctx = fetch_rows($conn, "SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS CON_NAME, USER AS DB_USER FROM DUAL");
    if (!empty($ctx)) {
        $pdb_name = $ctx[0]['CON_NAME'];
        $db_user  = $ctx[0]['DB_USER'];
        $is_clerk = ($db_user === 'CIMERWA_CLERK');
    }

    // Optional controlled date simulation toggle (default: REAL SYSDATE)
    $sim_date = trim($_POST['sim_date'] ?? '');

    if ($_SERVER['REQUEST_METHOD'] === 'POST' && isset($_POST['action'])) {
        $act = $_POST['action'];

        if ($act === 'record_dispatch') {
            $prod   = trim($_POST['product_id'] ?? 'PRD-001');
            $dealer = trim($_POST['dealer_id'] ?? 'DLR-001');
            $driver = trim($_POST['driver_id'] ?? 'DRV-101');
            $plate  = strtoupper(trim($_POST['truck_plate'] ?? 'RAD-500C'));
            $tcost  = (float)($_POST['transport_cost'] ?? 45000);
            $qty    = (int)($_POST['dispatch_qty'] ?? 200);
            $ddate  = trim($_POST['dispatch_date'] ?? date('Y-m-d'));
            $out_id = 0; $out_code = ''; $out_msg = '';

            set_session_sim_date($conn, $sim_date);
            $stmt = oci_parse($conn, "BEGIN sp_record_dispatch_order(:p1, :p2, :p3, :p4, :p5, :p6, TO_DATE(:p7,'YYYY-MM-DD'), :p8, :p9, :p10); END;");
            oci_bind_by_name($stmt, ':p1',  $prod, 15);
            oci_bind_by_name($stmt, ':p2',  $dealer, 15);
            oci_bind_by_name($stmt, ':p3',  $driver, 20);
            oci_bind_by_name($stmt, ':p4',  $plate, 20);
            oci_bind_by_name($stmt, ':p5',  $tcost);
            oci_bind_by_name($stmt, ':p6',  $qty);
            oci_bind_by_name($stmt, ':p7',  $ddate, 12);
            oci_bind_by_name($stmt, ':p8',  $out_id, 32);
            oci_bind_by_name($stmt, ':p9',  $out_code, 40);
            oci_bind_by_name($stmt, ':p10', $out_msg, 300);

            if (@oci_execute($stmt, OCI_NO_AUTO_COMMIT)) {
                oci_commit($conn);
                $flash_msg = "Dispatch Created! ID={$out_id} ({$out_code}) — {$out_msg}";
            } else {
                $e = oci_error($stmt);
                oci_rollback($conn);
                $flash_type = 'err';
                $flash_msg = 'Action Denied / Error: ' . ($e['message'] ?? 'Unknown Oracle error');
            }
            oci_free_statement($stmt);
            clear_session_sim_date($conn);
        }

        elseif ($act === 'record_receipt') {
            $did    = (int)($_POST['dispatch_id'] ?? 0);
            $rqty   = (int)($_POST['received_qty'] ?? 0);
            $days   = (int)($_POST['delivery_days'] ?? 1);
            $rdate  = trim($_POST['received_date'] ?? date('Y-m-d'));
            $rec_id = trim($_POST['receiver_id'] ?? 'CLK-01');
            $out_rid = 0; $out_short = 0; $out_flag = '';

            set_session_sim_date($conn, $sim_date);
            $stmt = oci_parse($conn, "BEGIN sp_record_stock_receipt(:p1, :p2, :p3, TO_DATE(:p4,'YYYY-MM-DD'), :p5, :p6, :p7, :p8); END;");
            oci_bind_by_name($stmt, ':p1', $did);
            oci_bind_by_name($stmt, ':p2', $rqty);
            oci_bind_by_name($stmt, ':p3', $days);
            oci_bind_by_name($stmt, ':p4', $rdate, 12);
            oci_bind_by_name($stmt, ':p5', $rec_id, 20);
            oci_bind_by_name($stmt, ':p6', $out_rid, 32);
            oci_bind_by_name($stmt, ':p7', $out_short, 32);
            oci_bind_by_name($stmt, ':p8', $out_flag, 5);

            if (@oci_execute($stmt, OCI_NO_AUTO_COMMIT)) {
                oci_commit($conn);
                $flash_msg = "Receipt Saved! RECEIPT_ID={$out_rid}, Shortage={$out_short} bags, Theft Flag={$out_flag}";
            } else {
                $e = oci_error($stmt);
                oci_rollback($conn);
                $flash_type = 'err';
                $flash_msg = 'Action Denied / Error: ' . ($e['message'] ?? 'Unknown Oracle error');
            }
            oci_free_statement($stmt);
            clear_session_sim_date($conn);
        }

        elseif ($act === 'update_dispatch') {
            $did  = (int)($_POST['dispatch_id'] ?? 0);
            $cost = (float)($_POST['transport_cost'] ?? 0);
            set_session_sim_date($conn, $sim_date);
            $stmt = oci_parse($conn, "UPDATE DISPATCH_ORDERS SET transport_cost = :c WHERE dispatch_id = :id");
            oci_bind_by_name($stmt, ':c', $cost);
            oci_bind_by_name($stmt, ':id', $did);
            if (@oci_execute($stmt, OCI_NO_AUTO_COMMIT)) {
                oci_commit($conn);
                $flash_msg = "Updated transport cost on Dispatch #{$did} to " . number_format($cost) . " RWF.";
            } else {
                $e = oci_error($stmt);
                oci_rollback($conn);
                $flash_type = 'err';
                $flash_msg = 'Update Blocked by Database Rule: ' . ($e['message'] ?? 'Unknown error');
            }
            oci_free_statement($stmt);
            clear_session_sim_date($conn);
        }

        elseif ($act === 'delete_dispatch') {
            $did = (int)($_POST['dispatch_id'] ?? 0);
            set_session_sim_date($conn, $sim_date);
            $stmt = oci_parse($conn, "DELETE FROM DISPATCH_ORDERS WHERE dispatch_id = :id");
            oci_bind_by_name($stmt, ':id', $did);
            if (@oci_execute($stmt, OCI_NO_AUTO_COMMIT)) {
                oci_commit($conn);
                $flash_msg = "Deleted Dispatch #{$did} (child STOCK_RECEIPTS cascaded cleanly).";
            } else {
                $e = oci_error($stmt);
                oci_rollback($conn);
                $flash_type = 'err';
                $flash_msg = 'Delete Blocked by Database Rule: ' . ($e['message'] ?? 'Unknown error');
            }
            oci_free_statement($stmt);
            clear_session_sim_date($conn);
        }

        elseif ($act === 'record_sale') {
            $dealer = trim($_POST['dealer_id'] ?? 'DLR-001');
            $prod   = trim($_POST['product_id'] ?? 'PRD-001');
            $sdate  = trim($_POST['sale_date'] ?? date('Y-m-d'));
            $bags   = (int)($_POST['bags_sold'] ?? 10);
            $price  = (float)($_POST['unit_price'] ?? 8500);
            $promo  = (float)($_POST['promo_cost'] ?? 0);
            $shift_cash = (float)($_SESSION['shift_cash'] ?? 0);
            $out_sale_id = 0;
            $out_total   = 0.0;

            set_session_sim_date($conn, $sim_date);
            $plsql = "BEGIN sp_record_daily_sale(:p1, :p2, TO_DATE(:p3,'YYYY-MM-DD'), :p4, :p5, :p6, :p7, :p8, :p9); END;";
            $stmt = oci_parse($conn, $plsql);
            oci_bind_by_name($stmt, ':p1', $dealer, 15);
            oci_bind_by_name($stmt, ':p2', $prod, 15);
            oci_bind_by_name($stmt, ':p3', $sdate, 12);
            oci_bind_by_name($stmt, ':p4', $bags);
            oci_bind_by_name($stmt, ':p5', $price);
            oci_bind_by_name($stmt, ':p6', $promo);
            oci_bind_by_name($stmt, ':p7', $shift_cash, 32);
            oci_bind_by_name($stmt, ':p8', $out_sale_id, 32);
            oci_bind_by_name($stmt, ':p9', $out_total, 32);

            if (@oci_execute($stmt, OCI_NO_AUTO_COMMIT)) {
                oci_commit($conn);
                $_SESSION['shift_cash'] = (float)$shift_cash;
                $flash_msg = "Daily Sale Saved! SALE_ID={$out_sale_id}, Cash=" . number_format((float)$out_total) . " RWF, Running Shift=" . number_format((float)$shift_cash) . " RWF";
            } else {
                $e = oci_error($stmt);
                oci_rollback($conn);
                $flash_type = 'err';
                $flash_msg = 'Sale Blocked by Oracle PL/SQL / Trigger: ' . ($e['message'] ?? 'Unknown error');
            }
            oci_free_statement($stmt);
            clear_session_sim_date($conn);
        }

        elseif ($act === 'update_sale') {
            $sid   = (int)($_POST['sale_id'] ?? 0);
            $promo = (float)($_POST['promotion_cost'] ?? 0);
            set_session_sim_date($conn, $sim_date);
            $stmt = oci_parse($conn, "UPDATE DAILY_SALES SET promotion_cost = :p WHERE sale_id = :id");
            oci_bind_by_name($stmt, ':p', $promo);
            oci_bind_by_name($stmt, ':id', $sid);
            if (@oci_execute($stmt, OCI_NO_AUTO_COMMIT)) {
                oci_commit($conn);
                $flash_msg = "Updated promotion cost on Sale #{$sid} (Compound trigger verified).";
            } else {
                $e = oci_error($stmt);
                oci_rollback($conn);
                $flash_type = 'err';
                $flash_msg = 'Sale Update Blocked: ' . ($e['message'] ?? 'Unknown error');
            }
            oci_free_statement($stmt);
            clear_session_sim_date($conn);
        }

        elseif ($act === 'delete_sale') {
            $sid = (int)($_POST['sale_id'] ?? 0);
            set_session_sim_date($conn, $sim_date);
            $stmt = oci_parse($conn, "DELETE FROM DAILY_SALES WHERE sale_id = :id");
            oci_bind_by_name($stmt, ':id', $sid);
            if (@oci_execute($stmt, OCI_NO_AUTO_COMMIT)) {
                oci_commit($conn);
                $flash_msg = "Deleted Sale #{$sid}.";
            } else {
                $e = oci_error($stmt);
                oci_rollback($conn);
                $flash_type = 'err';
                $flash_msg = 'Sale Delete Blocked: ' . ($e['message'] ?? 'Unknown error');
            }
            oci_free_statement($stmt);
            clear_session_sim_date($conn);
        }

        elseif ($act === 'add_dealer') {
            $did   = strtoupper(trim($_POST['dealer_id'] ?? ''));
            $dname = trim($_POST['dealer_name'] ?? '');
            $dist  = trim($_POST['district_location'] ?? '');
            $price = (float)($_POST['official_bag_price_rwf'] ?? 8500);
            set_session_sim_date($conn, $sim_date);
            $stmt = oci_parse($conn, "INSERT INTO DEALER (dealer_id, dealer_name, district_location, official_bag_price_rwf, status) VALUES (:id, :nm, :ds, :pr, 'ACTIVE')");
            oci_bind_by_name($stmt, ':id', $did, 15);
            oci_bind_by_name($stmt, ':nm', $dname, 100);
            oci_bind_by_name($stmt, ':ds', $dist, 60);
            oci_bind_by_name($stmt, ':pr', $price);
            if (@oci_execute($stmt, OCI_NO_AUTO_COMMIT)) {
                oci_commit($conn);
                $flash_msg = "Dealer {$did} ({$dname}) added.";
            } else {
                $e = oci_error($stmt);
                oci_rollback($conn);
                $flash_type = 'err';
                $flash_msg = 'Add Dealer Blocked: ' . ($e['message'] ?? 'Unknown error');
            }
            oci_free_statement($stmt);
            clear_session_sim_date($conn);
        }

        elseif ($act === 'update_dealer') {
            $did    = trim($_POST['dealer_id'] ?? '');
            $price  = (float)($_POST['official_bag_price_rwf'] ?? 8500);
            $status = trim($_POST['status'] ?? 'ACTIVE');
            set_session_sim_date($conn, $sim_date);
            $stmt = oci_parse($conn, "UPDATE DEALER SET official_bag_price_rwf = :pr, status = :st WHERE dealer_id = :id");
            oci_bind_by_name($stmt, ':pr', $price);
            oci_bind_by_name($stmt, ':st', $status, 20);
            oci_bind_by_name($stmt, ':id', $did, 15);
            if (@oci_execute($stmt, OCI_NO_AUTO_COMMIT)) {
                oci_commit($conn);
                $flash_msg = "Updated Dealer {$did}: Price=" . number_format($price) . " RWF, Status={$status}.";
            } else {
                $e = oci_error($stmt);
                oci_rollback($conn);
                $flash_type = 'err';
                $flash_msg = 'Dealer Update Blocked: ' . ($e['message'] ?? 'Unknown error');
            }
            oci_free_statement($stmt);
            clear_session_sim_date($conn);
        }

        elseif ($act === 'delete_dealer') {
            $did = trim($_POST['dealer_id'] ?? '');
            set_session_sim_date($conn, $sim_date);
            $stmt = oci_parse($conn, "DELETE FROM DEALER WHERE dealer_id = :id");
            oci_bind_by_name($stmt, ':id', $did, 15);
            if (@oci_execute($stmt, OCI_NO_AUTO_COMMIT)) {
                oci_commit($conn);
                $flash_msg = "Deleted Dealer {$did}.";
            } else {
                $e = oci_error($stmt);
                oci_rollback($conn);
                $flash_type = 'err';
                $flash_msg = 'Dealer Delete Blocked: ' . ($e['message'] ?? 'Unknown error');
            }
            oci_free_statement($stmt);
            clear_session_sim_date($conn);
        }

        elseif ($act === 'run_recon') {
            $rmonth = trim($_POST['recon_month'] ?? '2024-06');
            $proc = 0; $disc = 0;
            $stmt = oci_parse($conn, "BEGIN pkg_cimerwa_reconciliation.sp_run_monthly_recon_bulk(:m, :p, :d); END;");
            oci_bind_by_name($stmt, ':m', $rmonth, 10);
            oci_bind_by_name($stmt, ':p', $proc, 32);
            oci_bind_by_name($stmt, ':d', $disc, 32);
            if (@oci_execute($stmt, OCI_NO_AUTO_COMMIT)) {
                oci_commit($conn);
                $flash_msg = "Monthly Bulk Reconciliation Complete for {$rmonth}: Processed={$proc} dealers, Discrepancies={$disc}.";
            } else {
                $e = oci_error($stmt);
                oci_rollback($conn);
                $flash_type = 'err';
                $flash_msg = 'Reconciliation Error: ' . ($e['message'] ?? 'Unknown error');
            }
            oci_free_statement($stmt);
        }

        elseif ($act === 'mark_audited') {
            $rid = (int)($_POST['recon_id'] ?? 0);
            $aud = $db_user;
            $msg = '';
            $stmt = oci_parse($conn, "BEGIN pkg_cimerwa_reconciliation.sp_mark_recon_audited(:id, :u, :res); END;");
            oci_bind_by_name($stmt, ':id',  $rid);
            oci_bind_by_name($stmt, ':u',   $aud, 50);
            oci_bind_by_name($stmt, ':res', $msg, 300);
            if (@oci_execute($stmt, OCI_NO_AUTO_COMMIT)) {
                oci_commit($conn);
                $flash_msg = "Reconciliation #{$rid} Marked AUDITED: {$msg}";
            } else {
                $e = oci_error($stmt);
                oci_rollback($conn);
                $flash_type = 'err';
                $flash_msg = 'Audit Sign-Off Error: ' . ($e['message'] ?? 'Unknown error');
            }
            oci_free_statement($stmt);
        }

        elseif ($act === 'add_holiday') {
            $hdate = trim($_POST['holiday_date'] ?? '');
            $hname = trim($_POST['holiday_name'] ?? '');
            $stmt = oci_parse($conn, "INSERT INTO HOLIDAYS (holiday_id, holiday_date, holiday_name, country_code, is_active) VALUES ((SELECT NVL(MAX(holiday_id),0)+1 FROM HOLIDAYS), TO_DATE(:dt,'YYYY-MM-DD'), :nm, 'RW', 'Y')");
            oci_bind_by_name($stmt, ':dt', $hdate, 12);
            oci_bind_by_name($stmt, ':nm', $hname, 100);
            if (@oci_execute($stmt, OCI_NO_AUTO_COMMIT)) {
                oci_commit($conn);
                $flash_msg = "Public Holiday Added: {$hdate} ({$hname}).";
            } else {
                $e = oci_error($stmt);
                oci_rollback($conn);
                $flash_type = 'err';
                $flash_msg = 'Holiday Insert Error: ' . ($e['message'] ?? 'Unknown error');
            }
            oci_free_statement($stmt);
        }

        elseif ($act === 'toggle_holiday') {
            $hid = (int)($_POST['holiday_id'] ?? 0);
            $new_state = ($_POST['new_state'] ?? 'Y') === 'Y' ? 'Y' : 'N';
            $stmt = oci_parse($conn, "UPDATE HOLIDAYS SET is_active = :s WHERE holiday_id = :id");
            oci_bind_by_name($stmt, ':s', $new_state, 1);
            oci_bind_by_name($stmt, ':id', $hid);
            if (@oci_execute($stmt, OCI_NO_AUTO_COMMIT)) {
                oci_commit($conn);
                $flash_msg = "Holiday #{$hid} set to active='{$new_state}'.";
            } else {
                $e = oci_error($stmt);
                oci_rollback($conn);
                $flash_type = 'err';
                $flash_msg = 'Holiday Update Error: ' . ($e['message'] ?? 'Unknown error');
            }
            oci_free_statement($stmt);
        }

        elseif ($act === 'safe_lookup') {
            $din = $_POST['lookup_input'] ?? 'DLR-001';
            $oname = ''; $odist = '';
            $stmt = oci_parse($conn, "BEGIN sp_safe_dealer_lookup(:in, :nm, :ds); END;");
            oci_bind_by_name($stmt, ':in', $din, 100);
            oci_bind_by_name($stmt, ':nm', $oname, 100);
            oci_bind_by_name($stmt, ':ds', $odist, 60);
            if (@oci_execute($stmt)) {
                $flash_msg = "Safe Bind Lookup Success -> Dealer: {$oname} | District: {$odist}";
            } else {
                $e = oci_error($stmt);
                $flash_type = 'err';
                $flash_msg = 'SQLi / Invalid Input Blocked (-20102): ' . ($e['message'] ?? 'Unknown error');
            }
            oci_free_statement($stmt);
        }
    }
}

$dealer_filter = strtoupper(trim($_GET['dealer_id'] ?? 'ALL'));
?>
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>cimerwaTrack — Enterprise Management &amp; Security Dashboard</title>
<style>
  :root {
    --navy: #162544; --navy-dark: #0f172a; --blue: #275B8A; --sky: #0284c7;
    --orange: #E68436; --crimson: #C23B2B; --emerald: #15803d;
    --bg: #f1f5f9; --card: #ffffff; --border: #dbe3ed; --text: #1e293b; --muted: #64748b;
  }
  * { box-sizing: border-box; }
  body { margin: 0; font-family: "Segoe UI", system-ui, -apple-system, sans-serif; background: var(--bg); color: var(--text); min-height: 100vh; display: flex; flex-direction: column; }

  /* Header */
  .topbar { background: var(--navy); color: #fff; padding: 14px 26px; display: flex; justify-content: space-between; align-items: center; border-bottom: 3px solid var(--orange); }
  .brand h1 { margin: 0; font-size: 20px; letter-spacing: -0.2px; }
  .brand p { margin: 3px 0 0 0; font-size: 12px; color: #cbd5e1; }
  .top-right { display: flex; align-items: center; gap: 10px; flex-wrap: wrap; }
  .pdb-badge { background: #1e3a5f; border: 1px solid #38bdf8; color: #e0f2fe; padding: 7px 12px; border-radius: 8px; font-size: 12px; font-weight: 600; }
  .btn-logout { background: rgba(255,255,255,.12); color: #fff; text-decoration: none; padding: 7px 12px; border-radius: 7px; font-size: 12px; font-weight: 600; border: 1px solid rgba(255,255,255,.25); }
  .btn-logout:hover { background: var(--crimson); border-color: var(--crimson); }

  /* Layout Shell */
  .shell { flex: 1; display: flex; min-height: 0; }
  .sidebar { width: 250px; background: #1e293b; color: #e2e8f0; padding: 20px 14px; flex-shrink: 0; display: flex; flex-direction: column; gap: 6px; }
  .nav-label { font-size: 10.5px; text-transform: uppercase; letter-spacing: 0.8px; color: #94a3b8; padding: 10px 10px 4px; font-weight: 700; }
  .nav-link { display: flex; align-items: center; justify-content: space-between; padding: 10px 12px; border-radius: 8px; color: #e2e8f0; text-decoration: none; font-size: 13.5px; font-weight: 500; transition: 0.15s; }
  .nav-link:hover { background: #334155; }
  .nav-link.active { background: var(--sky); color: #fff; font-weight: 700; box-shadow: 0 2px 8px rgba(2,132,199,.35); }
  .sidebar-box { margin-top: auto; background: #0f172a; padding: 12px; border-radius: 8px; font-size: 12px; color: #cbd5e1; border: 1px solid #334155; }

  .main { flex: 1; padding: 22px 26px; overflow-x: auto; }
  .page-head { display: flex; justify-content: space-between; align-items: center; margin-bottom: 18px; flex-wrap: wrap; gap: 10px; }
  .page-head h2 { margin: 0; font-size: 22px; color: var(--navy); }
  .page-head p { margin: 3px 0 0; font-size: 13px; color: var(--muted); }

  /* Cards & KPIs */
  .kpis { display: grid; grid-template-columns: repeat(4, 1fr); gap: 14px; margin-bottom: 18px; }
  .kpi { background: var(--card); border: 1px solid var(--border); border-top: 4px solid var(--blue); border-radius: 10px; padding: 14px 16px; box-shadow: 0 2px 6px rgba(15,23,42,.04); }
  .kpi.alert { border-top-color: var(--crimson); }
  .kpi.good { border-top-color: var(--emerald); }
  .kpi.warn { border-top-color: var(--orange); }
  .kpi span { font-size: 11.5px; text-transform: uppercase; font-weight: 700; color: var(--muted); }
  .kpi strong { display: block; font-size: 21px; margin-top: 5px; color: var(--navy); }
  .kpi small { font-size: 12px; color: var(--muted); }

  .grid-2 { display: grid; grid-template-columns: 1fr 1fr; gap: 18px; margin-bottom: 18px; }
  .card { background: var(--card); border: 1px solid var(--border); border-radius: 10px; padding: 18px; margin-bottom: 18px; box-shadow: 0 2px 6px rgba(15,23,42,.04); }
  .card h3 { margin: 0 0 8px 0; font-size: 16px; color: var(--navy); }
  .sub { font-size: 12.5px; color: var(--muted); margin: 0 0 12px 0; }

  /* Forms & Buttons */
  .form-grid { display: grid; grid-template-columns: repeat(2, 1fr); gap: 10px; }
  label { display: block; font-size: 12px; font-weight: 600; color: #334155; margin-bottom: 3px; }
  input, select { width: 100%; padding: 8px 10px; border: 1px solid #cbd5e1; border-radius: 6px; font-size: 13px; background: #fff; }
  input:focus, select:focus { outline: 2px solid #bae6fd; border-color: var(--sky); }
  .btn { display: inline-block; padding: 8px 14px; border: none; border-radius: 6px; font-size: 13px; font-weight: 600; cursor: pointer; background: var(--sky); color: #fff; text-decoration: none; }
  .btn:hover { background: #0369a1; }
  .btn-orange { background: var(--orange); } .btn-orange:hover { background: #c96d24; }
  .btn-red { background: var(--crimson); } .btn-red:hover { background: #991b1b; }
  .btn-green { background: var(--emerald); } .btn-green:hover { background: #166534; }
  .btn-sm { padding: 4px 9px; font-size: 11.5px; }

  /* Alerts & Badges */
  .alert-ok { background: #dcfce7; border: 1px solid #16a34a; color: #14532d; padding: 12px 15px; border-radius: 8px; margin-bottom: 16px; font-size: 13.5px; font-weight: 500; }
  .alert-err { background: #fee2e2; border: 1px solid #dc2626; color: #7f1d1d; padding: 12px 15px; border-radius: 8px; margin-bottom: 16px; font-size: 13.5px; font-weight: 500; }
  .pill-ok { background: #dcfce7; color: #166534; padding: 2px 8px; border-radius: 999px; font-size: 11px; font-weight: 700; }
  .pill-err { background: #fee2e2; color: #991b1b; padding: 2px 8px; border-radius: 999px; font-size: 11px; font-weight: 700; }
  .pill-warn { background: #ffedd5; color: #9a3412; padding: 2px 8px; border-radius: 999px; font-size: 11px; font-weight: 700; }

  /* Tables */
  table { width: 100%; border-collapse: collapse; font-size: 12.8px; margin-top: 8px; }
  th, td { border-bottom: 1px solid var(--border); padding: 8px 9px; text-align: left; vertical-align: middle; }
  th { background: #f8fafc; color: var(--navy); font-weight: 700; border-top: 1px solid var(--border); }
  tr:hover td { background: #f8fafc; }
  .inline-form { display: flex; gap: 5px; align-items: center; }

  /* Login Card */
  .login-wrap { max-width: 480px; margin: 55px auto; background: #fff; border: 1px solid var(--border); border-radius: 12px; padding: 28px; box-shadow: 0 10px 25px rgba(15,23,42,.08); }
  .login-wrap h2 { margin: 0 0 6px; color: var(--navy); }

  /* Footer */
  footer { background: var(--navy-dark); color: #94a3b8; font-size: 12px; padding: 12px 26px; display: flex; justify-content: space-between; align-items: center; flex-wrap: wrap; gap: 10px; }
  footer strong { color: #e2e8f0; }

  @media (max-width: 1020px) { .kpis, .grid-2, .form-grid { grid-template-columns: 1fr; } .sidebar { width: 205px; } }
</style>
</head>
<body>

<header class="topbar">
  <div class="brand">
    <h1>cimerwaTrack — Cement Stock &amp; Revenue Integrity System</h1>
    <p>Cement distribution · Stock reconciliation · Revenue leakage detection</p>
  </div>
  <div class="top-right">
    <div class="pdb-badge">PDB: <?= htmlspecialchars($pdb_name) ?> &nbsp;|&nbsp; User: <?= htmlspecialchars($db_user) ?></div>
    <?php if ($conn): ?>
      <a class="btn-logout" href="?disconnect=1">Switch User / Disconnect</a>
    <?php endif; ?>
  </div>
</header>

<?php if (!$conn): ?>
  <main class="main">
    <div class="login-wrap">
      <h2>Connect to Oracle PDB</h2>
      <p class="sub">Sign in as <code>emmanuel_admin</code> (full operations) or <code>cimerwa_clerk</code> (least-privilege test).</p>
      <?php if ($conn_error): ?><div class="alert-err"><?= htmlspecialchars($conn_error) ?></div><?php endif; ?>
      <form method="post">
        <input type="hidden" name="action" value="connect_db">
        <div style="margin-bottom:10px;"><label>Host</label><input name="db_host" value="<?= htmlspecialchars($cfg['host']) ?>"></div>
        <div style="margin-bottom:10px;"><label>Port</label><input name="db_port" value="<?= htmlspecialchars($cfg['port']) ?>"></div>
        <div style="margin-bottom:10px;"><label>PDB Service Name</label><input name="db_service" value="<?= htmlspecialchars($cfg['service']) ?>"></div>
        <div style="margin-bottom:10px;"><label>Username</label><input name="db_user" value="<?= htmlspecialchars($cfg['user']) ?>"></div>
        <div style="margin-bottom:14px;"><label>Password (never stored in Git)</label><input type="password" name="db_pass" placeholder="Enter DB password" autofocus required></div>
        <button class="btn" type="submit" style="width:100%;padding:10px;">Open Live Dashboard</button>
      </form>
    </div>
  </main>
<?php else:
  $kpi_q = fetch_rows($conn, "
    SELECT
      (SELECT COUNT(*) FROM VW_DISPATCH_CUSTODY_REPORT) AS total_dispatches,
      (SELECT NVL(SUM(dispatch_qty),0) FROM VW_DISPATCH_CUSTODY_REPORT) AS total_bags,
      (SELECT COUNT(*) FROM VW_DISPATCH_CUSTODY_REPORT WHERE theft_flag = 'Y') AS theft_alerts
    FROM DUAL
  ");
  $k1 = $kpi_q[0] ?? ['TOTAL_DISPATCHES'=>0,'TOTAL_BAGS'=>0,'THEFT_ALERTS'=>0];

  $sales_cash = 0; $rev_gap = 0; $stock_gap = 0; $denied_cnt = 0;
  if (!$is_clerk) {
      $k2q = fetch_rows($conn, "
        SELECT
          (SELECT NVL(SUM(total_cash),0) FROM DAILY_SALES) AS sales_cash,
          (SELECT NVL(SUM(revenue_gap),0) FROM MONTHLY_RECONCILIATION) AS rev_gap,
          (SELECT NVL(SUM(stock_gap),0) FROM MONTHLY_RECONCILIATION) AS stock_gap,
          (SELECT COUNT(*) FROM SECURITY_AUDIT_LOG WHERE attempt_result = 'DENIED') AS denied_cnt
        FROM DUAL
      ");
      if (!empty($k2q)) {
          $sales_cash = (float)$k2q[0]['SALES_CASH'];
          $rev_gap    = (float)$k2q[0]['REV_GAP'];
          $stock_gap  = (int)$k2q[0]['STOCK_GAP'];
          $denied_cnt = (int)$k2q[0]['DENIED_CNT'];
      }
  }
  $dealers_list  = !$is_clerk ? fetch_rows($conn, "SELECT dealer_id, dealer_name, official_bag_price_rwf, status FROM DEALER ORDER BY dealer_id") : [];
  $products_list = !$is_clerk ? fetch_rows($conn, "SELECT product_id, grade_code, cement_type_name FROM CEMENT_PRODUCTS ORDER BY product_id") : [];
?>
<div class="shell">
  <aside class="sidebar">
    <div class="nav-label">Operations</div>
    <a class="nav-link <?= $page==='overview'?'active':'' ?>" href="?page=overview">1. Overview Dashboard</a>
    <a class="nav-link <?= $page==='distribution'?'active':'' ?>" href="?page=distribution">2. Cement Distribution</a>
    <a class="nav-link <?= $page==='sales'?'active':'' ?>" href="?page=sales">3. Counter Sales (POS)</a>
    <a class="nav-link <?= $page==='dealers'?'active':'' ?>" href="?page=dealers">4. Dealers &amp; Prices</a>

    <div class="nav-label">Integrity &amp; Security</div>
    <a class="nav-link <?= $page==='reconciliation'?'active':'' ?>" href="?page=reconciliation">5. Stock Reconciliation</a>
    <a class="nav-link <?= $page==='security'?'active':'' ?>" href="?page=security">6. Security &amp; Audit Log</a>

    <div class="sidebar-box">
      <strong>Rule Reminder</strong><br>
      Today is <strong><?= date('D, Y-m-d') ?></strong>.<br>
      Phase VI triggers block DML on weekdays (Mon–Fri) &amp; active holidays (<code>ORA-20101</code>) and log every attempt to <code>SECURITY_AUDIT_LOG</code>.
    </div>
  </aside>

  <main class="main">
    <?php if ($flash_msg): ?>
      <div class="<?= $flash_type === 'err' ? 'alert-err' : 'alert-ok' ?>"><?= htmlspecialchars($flash_msg) ?></div>
    <?php endif; ?>

    <?php if ($is_clerk): ?>
      <div class="alert-err">
        <strong>Least-Privilege Mode (CIMERWA_CLERK):</strong> You only have read access to <code>VW_DISPATCH_CUSTODY_REPORT</code>. Direct queries to <code>DEALER</code>, <code>DAILY_SALES</code>, <code>HOLIDAYS</code>, or <code>SECURITY_AUDIT_LOG</code> are blocked by Oracle privilege controls (<code>ORA-00942</code>).
      </div>
    <?php endif; ?>

    <?php if ($page === 'overview'): ?>
      <div class="page-head">
        <div>
          <h2>Executive System Overview</h2>
          <p>Live operational metrics fetched directly from Oracle 26ai PDB <code><?= htmlspecialchars($pdb_name) ?></code></p>
        </div>
        <div>
          <a class="btn" href="?page=distribution">+ New Dispatch / Receipt</a>
          <a class="btn btn-orange" href="?page=sales">+ Record Counter Sale</a>
        </div>
      </div>

      <div class="kpis">
        <div class="kpi">
          <span>Cement Distribution</span>
          <strong><?= number_format((int)$k1['TOTAL_DISPATCHES']) ?> Trips</strong>
          <small><?= number_format((int)$k1['TOTAL_BAGS']) ?> bags dispatched</small>
        </div>
        <div class="kpi alert">
          <span>Transit Theft Alerts</span>
          <strong><?= number_format((int)$k1['THEFT_ALERTS']) ?> Flagged</strong>
          <small>Received qty &lt; Dispatched qty</small>
        </div>
        <div class="kpi good">
          <span>Counter Sales Cash</span>
          <strong><?= number_format($sales_cash) ?> RWF</strong>
          <small>Validated official pricing</small>
        </div>
        <div class="kpi warn">
          <span>Revenue &amp; Stock Gap</span>
          <strong><?= number_format($rev_gap) ?> RWF</strong>
          <small><?= number_format($stock_gap) ?> missing bags · <?= $denied_cnt ?> blocked DMLs</small>
        </div>
      </div>

      <div class="grid-2">
        <div class="card">
          <h3>Recent Transit Theft Alerts (<code>theft_flag = 'Y'</code>)</h3>
          <?php $thefts = fetch_rows($conn, "SELECT dispatch_code, TO_CHAR(dispatch_date,'YYYY-MM-DD') AS dt, dealer_name, dispatch_qty, received_qty, transit_shortage_bags FROM VW_DISPATCH_CUSTODY_REPORT WHERE theft_flag = 'Y' ORDER BY dispatch_date DESC FETCH FIRST 6 ROWS ONLY"); ?>
          <table>
            <tr><th>Dispatch</th><th>Date</th><th>Dealer</th><th>Sent</th><th>Rec'd</th><th>Missing</th></tr>
            <?php foreach ($thefts as $t): ?>
              <tr>
                <td><?= htmlspecialchars($t['DISPATCH_CODE']) ?></td>
                <td><?= htmlspecialchars($t['DT']) ?></td>
                <td><?= htmlspecialchars($t['DEALER_NAME']) ?></td>
                <td><?= (int)$t['DISPATCH_QTY'] ?></td>
                <td><?= (int)$t['RECEIVED_QTY'] ?></td>
                <td><span class="pill-err">-<?= (int)$t['TRANSIT_SHORTAGE_BAGS'] ?> bags</span></td>
              </tr>
            <?php endforeach; ?>
          </table>
        </div>

        <div class="card">
          <h3>Latest Security &amp; Trigger Events (<code>SECURITY_AUDIT_LOG</code>)</h3>
          <?php if ($is_clerk): ?>
            <p class="sub">Access restricted for <code>CIMERWA_CLERK</code> (<code>ORA-00942</code>).</p>
          <?php else:
            $aud = fetch_rows($conn, "SELECT sec_audit_id, attempt_user, table_name, operation, attempt_result, TO_CHAR(effective_date,'YYYY-MM-DD') AS dt FROM SECURITY_AUDIT_LOG ORDER BY sec_audit_id DESC FETCH FIRST 6 ROWS ONLY"); ?>
            <table>
              <tr><th>ID</th><th>User</th><th>Table</th><th>Action</th><th>Status</th><th>Date</th></tr>
              <?php foreach ($aud as $a): ?>
                <tr>
                  <td><?= (int)$a['SEC_AUDIT_ID'] ?></td>
                  <td><?= htmlspecialchars($a['ATTEMPT_USER']) ?></td>
                  <td><?= htmlspecialchars($a['TABLE_NAME']) ?></td>
                  <td><?= htmlspecialchars($a['OPERATION']) ?></td>
                  <td><span class="<?= $a['ATTEMPT_RESULT']==='DENIED'?'pill-err':'pill-ok' ?>"><?= htmlspecialchars($a['ATTEMPT_RESULT']) ?></span></td>
                  <td><?= htmlspecialchars($a['DT']) ?></td>
                </tr>
              <?php endforeach; ?>
            </table>
          <?php endif; ?>
        </div>
      </div>

    <?php elseif ($page === 'distribution'): ?>
      <div class="page-head">
        <div>
          <h2>Cement Distribution &amp; Transit Custody</h2>
          <p>Create factory dispatches, confirm store arrivals, or update/delete records (Phase VI rules enforced live)</p>
        </div>
      </div>

      <div class="grid-2">
        <div class="card">
          <h3>Step 1: Send Cement Dispatch (<code>sp_record_dispatch_order</code>)</h3>
          <form method="post">
            <input type="hidden" name="action" value="record_dispatch">
            <div class="form-grid">
              <div><label>Dealer</label>
                <select name="dealer_id">
                  <?php foreach ($dealers_list as $d): ?><option value="<?= htmlspecialchars($d['DEALER_ID']) ?>"><?= htmlspecialchars($d['DEALER_ID'] . ' — ' . $d['DEALER_NAME']) ?></option><?php endforeach; ?>
                </select>
              </div>
              <div><label>Cement Grade</label>
                <select name="product_id">
                  <?php foreach ($products_list as $p): ?><option value="<?= htmlspecialchars($p['PRODUCT_ID']) ?>"><?= htmlspecialchars($p['GRADE_CODE'] . ' — ' . $p['CEMENT_TYPE_NAME']) ?></option><?php endforeach; ?>
                </select>
              </div>
              <div><label>Driver ID</label><input name="driver_id" value="DRV-101"></div>
              <div><label>Truck Plate</label><input name="truck_plate" value="RAD-500C"></div>
              <div><label>Bags Dispatched</label><input type="number" name="dispatch_qty" value="250" min="1"></div>
              <div><label>Transport Cost (RWF)</label><input type="number" name="transport_cost" value="45000" min="0"></div>
              <div><label>Dispatch Date</label><input type="date" name="dispatch_date" value="<?= date('Y-m-d') ?>"></div>
              <div><label>Rule Test Date Override (Optional)</label>
                <select name="sim_date">
                  <option value="">Real Calendar Date (Today)</option>
                  <option value="2026-12-13">Weekend Sunday (2026-12-13 · Allowed)</option>
                  <option value="2027-01-01">Public Holiday (2027-01-01 · Denied)</option>
                </select>
              </div>
            </div>
            <button class="btn" type="submit" style="margin-top:12px;">Create Dispatch Order</button>
          </form>
        </div>

        <div class="card">
          <h3>Step 2: Confirm Store Arrival (<code>sp_record_stock_receipt</code>)</h3>
          <p class="sub">If Received Bags &lt; Dispatched Bags, PL/SQL automatically sets <code>theft_flag = 'Y'</code> and logs a <code>THEFT_ALERT</code>.</p>
          <form method="post">
            <input type="hidden" name="action" value="record_receipt">
            <div class="form-grid">
              <div><label>Dispatch ID</label><input type="number" name="dispatch_id" value="1" min="1"></div>
              <div><label>Received Bags</label><input type="number" name="received_qty" value="230" min="0"></div>
              <div><label>Delivery Days</label><input type="number" name="delivery_days" value="1" min="0"></div>
              <div><label>Receiver Clerk ID</label><input name="receiver_id" value="CLK-01"></div>
              <div><label>Received Date</label><input type="date" name="received_date" value="<?= date('Y-m-d') ?>"></div>
              <div><label>Rule Test Date Override (Optional)</label>
                <select name="sim_date">
                  <option value="">Real Calendar Date (Today)</option>
                  <option value="2026-12-13">Weekend Sunday (2026-12-13 · Allowed)</option>
                  <option value="2027-01-01">Public Holiday (2027-01-01 · Denied)</option>
                </select>
              </div>
            </div>
            <button class="btn btn-orange" type="submit" style="margin-top:12px;">Confirm Bags Received</button>
          </form>
        </div>
      </div>

      <div class="card">
        <h3>Live Dispatch Orders &amp; Custody Actions (<code>VW_DISPATCH_CUSTODY_REPORT</code>)</h3>
        <form method="get" class="inline-form" style="margin-bottom:10px;">
          <input type="hidden" name="page" value="distribution">
          <input name="dealer_id" value="<?= htmlspecialchars($dealer_filter) ?>" placeholder="Filter dealer (ALL or DLR-001)" style="max-width:240px;">
          <button class="btn btn-sm" type="submit">Filter</button>
        </form>
        <?php
          $sql_c = "SELECT d.dispatch_id, d.dispatch_code, TO_CHAR(d.dispatch_date,'YYYY-MM-DD') AS dt, dl.dealer_name, d.truck_plate, d.transport_cost, d.dispatch_qty, NVL(r.received_qty,0) AS rec_qty, (d.dispatch_qty - NVL(r.received_qty,0)) AS shortage, NVL(r.theft_flag,'N') AS theft_flag FROM DISPATCH_ORDERS d JOIN DEALER dl ON dl.dealer_id = d.dealer_id LEFT JOIN STOCK_RECEIPTS r ON r.dispatch_id = d.dispatch_id ";
          if ($dealer_filter !== '' && $dealer_filter !== 'ALL') {
              $cust = fetch_rows($conn, $sql_c . "WHERE d.dealer_id = :dlr ORDER BY d.dispatch_id DESC FETCH FIRST 15 ROWS ONLY", [':dlr' => $dealer_filter]);
          } else {
              $cust = fetch_rows($conn, $sql_c . "ORDER BY d.dispatch_id DESC FETCH FIRST 15 ROWS ONLY");
          }
        ?>
        <table>
          <tr><th>ID</th><th>Code</th><th>Date</th><th>Dealer</th><th>Truck</th><th>Bags (Sent/Rec)</th><th>Shortage</th><th>Update Cost</th><th>Delete</th></tr>
          <?php foreach ($cust as $c): ?>
            <tr>
              <td><?= (int)$c['DISPATCH_ID'] ?></td>
              <td><?= htmlspecialchars($c['DISPATCH_CODE']) ?></td>
              <td><?= htmlspecialchars($c['DT']) ?></td>
              <td><?= htmlspecialchars($c['DEALER_NAME']) ?></td>
              <td><?= htmlspecialchars($c['TRUCK_PLATE']) ?></td>
              <td><?= (int)$c['DISPATCH_QTY'] ?> / <?= (int)$c['REC_QTY'] ?></td>
              <td><span class="<?= $c['THEFT_FLAG']==='Y'?'pill-err':'pill-ok' ?>"><?= $c['THEFT_FLAG']==='Y' ? '-'.$c['SHORTAGE'].' (THEFT)' : 'OK' ?></span></td>
              <td>
                <form method="post" class="inline-form">
                  <input type="hidden" name="action" value="update_dispatch">
                  <input type="hidden" name="dispatch_id" value="<?= (int)$c['DISPATCH_ID'] ?>">
                  <input type="number" name="transport_cost" value="<?= (float)$c['TRANSPORT_COST'] ?>" style="width:92px;padding:4px;">
                  <button class="btn btn-sm" type="submit">Update</button>
                </form>
              </td>
              <td>
                <form method="post" onsubmit="return confirm('Try deleting Dispatch #<?= (int)$c['DISPATCH_ID'] ?>?');">
                  <input type="hidden" name="action" value="delete_dispatch">
                  <input type="hidden" name="dispatch_id" value="<?= (int)$c['DISPATCH_ID'] ?>">
                  <button class="btn btn-sm btn-red" type="submit">Delete</button>
                </form>
              </td>
            </tr>
          <?php endforeach; ?>
        </table>
      </div>

    <?php elseif ($page === 'sales'): ?>
      <div class="page-head">
        <div>
          <h2>Counter Sales Register (POS)</h2>
          <p>Enforces official 8,500 RWF pricing, compound trigger guard (<code>trg_compound_daily_sales_guard</code>) &amp; running shift cash</p>
        </div>
      </div>

      <div class="card">
        <h3>Record Retail Counter Sale (<code>sp_record_daily_sale</code>)</h3>
        <form method="post">
          <input type="hidden" name="action" value="record_sale">
          <div class="form-grid" style="grid-template-columns: repeat(4, 1fr);">
            <div><label>Dealer</label>
              <select name="dealer_id">
                <?php foreach ($dealers_list as $d): ?><option value="<?= htmlspecialchars($d['DEALER_ID']) ?>"><?= htmlspecialchars($d['DEALER_ID'] . ' — ' . $d['DEALER_NAME']) ?></option><?php endforeach; ?>
              </select>
            </div>
            <div><label>Product</label>
              <select name="product_id">
                <?php foreach ($products_list as $p): ?><option value="<?= htmlspecialchars($p['PRODUCT_ID']) ?>"><?= htmlspecialchars($p['GRADE_CODE'] . ' — ' . $p['CEMENT_TYPE_NAME']) ?></option><?php endforeach; ?>
              </select>
            </div>
            <div><label>Sale Date</label><input type="date" name="sale_date" value="<?= date('Y-m-d') ?>"></div>
            <div><label>Bags Sold</label><input type="number" name="bags_sold" value="10" min="1"></div>
            <div><label>Unit Price (Official: 8500)</label><input type="number" name="unit_price" value="8500"></div>
            <div><label>Promotion Cost (RWF)</label><input type="number" name="promo_cost" value="0" min="0"></div>
            <div><label>Rule Test Date Override</label>
              <select name="sim_date">
                <option value="">Real Calendar Date (Today)</option>
                <option value="2026-12-13">Weekend Sunday (2026-12-13 · Allowed)</option>
                <option value="2027-01-01">Public Holiday (2027-01-01 · Denied)</option>
              </select>
            </div>
            <div style="display:flex;align-items:end;">
              <button class="btn btn-orange" type="submit" style="width:100%;">Submit Counter Sale</button>
            </div>
          </div>
        </form>
      </div>

      <div class="card">
        <h3>Recent Daily Sales &amp; Live Compound Trigger Actions</h3>
        <?php $sales = fetch_rows($conn, "SELECT s.sale_id, TO_CHAR(s.sale_date,'YYYY-MM-DD') AS dt, dl.dealer_name, p.grade_code, s.bags_sold, s.unit_price, s.total_cash, s.promotion_cost FROM DAILY_SALES s JOIN DEALER dl ON dl.dealer_id=s.dealer_id JOIN CEMENT_PRODUCTS p ON p.product_id=s.product_id ORDER BY s.sale_id DESC FETCH FIRST 15 ROWS ONLY"); ?>
        <table>
          <tr><th>Sale ID</th><th>Date</th><th>Dealer</th><th>Grade</th><th>Bags</th><th>Price</th><th>Total Cash</th><th>Update Promo</th><th>Delete</th></tr>
          <?php foreach ($sales as $s): ?>
            <tr>
              <td><?= (int)$s['SALE_ID'] ?></td>
              <td><?= htmlspecialchars($s['DT']) ?></td>
              <td><?= htmlspecialchars($s['DEALER_NAME']) ?></td>
              <td><?= htmlspecialchars($s['GRADE_CODE']) ?></td>
              <td><?= (int)$s['BAGS_SOLD'] ?></td>
              <td><?= number_format((float)$s['UNIT_PRICE']) ?></td>
              <td><strong><?= number_format((float)$s['TOTAL_CASH']) ?> RWF</strong></td>
              <td>
                <form method="post" class="inline-form">
                  <input type="hidden" name="action" value="update_sale">
                  <input type="hidden" name="sale_id" value="<?= (int)$s['SALE_ID'] ?>">
                  <input type="number" name="promotion_cost" value="<?= (float)$s['PROMOTION_COST'] ?>" style="width:85px;padding:4px;">
                  <button class="btn btn-sm" type="submit">Update</button>
                </form>
              </td>
              <td>
                <form method="post" onsubmit="return confirm('Try deleting Sale #<?= (int)$s['SALE_ID'] ?>?');">
                  <input type="hidden" name="action" value="delete_sale">
                  <input type="hidden" name="sale_id" value="<?= (int)$s['SALE_ID'] ?>">
                  <button class="btn btn-sm btn-red" type="submit">Delete</button>
                </form>
              </td>
            </tr>
          <?php endforeach; ?>
        </table>
      </div>

    <?php elseif ($page === 'dealers'): ?>
      <div class="page-head">
        <div>
          <h2>Authorized Dealers &amp; Official Prices</h2>
          <p>Manage registered dealerships, update regulated RWF bag pricing, or test FK <code>NO ACTION</code> / trigger locks</p>
        </div>
      </div>

      <div class="card">
        <h3>Register New Dealer</h3>
        <form method="post" class="inline-form" style="flex-wrap:wrap;gap:10px;">
          <input type="hidden" name="action" value="add_dealer">
          <input name="dealer_id" placeholder="DLR-011" style="max-width:120px;" required>
          <input name="dealer_name" placeholder="Dealership Name" style="max-width:240px;" required>
          <input name="district_location" placeholder="District (e.g. Kigali)" style="max-width:180px;" required>
          <input type="number" name="official_bag_price_rwf" value="8500" style="max-width:130px;">
          <select name="sim_date" style="max-width:230px;">
            <option value="">Real Calendar Date (Today)</option>
            <option value="2026-12-13">Weekend Sunday (2026-12-13 · Allowed)</option>
          </select>
          <button class="btn btn-green" type="submit">+ Add Dealer</button>
        </form>
      </div>

      <div class="card">
        <h3>Registered Dealerships (<code>DEALER</code>)</h3>
        <?php $drows = fetch_rows($conn, "SELECT dealer_id, dealer_name, district_location, official_bag_price_rwf, status FROM DEALER ORDER BY dealer_id"); ?>
        <table>
          <tr><th>ID</th><th>Dealer Name</th><th>District</th><th>Price (RWF) &amp; Status</th><th>Delete</th></tr>
          <?php foreach ($drows as $d): ?>
            <tr>
              <td><strong><?= htmlspecialchars($d['DEALER_ID']) ?></strong></td>
              <td><?= htmlspecialchars($d['DEALER_NAME']) ?></td>
              <td><?= htmlspecialchars($d['DISTRICT_LOCATION']) ?></td>
              <td>
                <form method="post" class="inline-form">
                  <input type="hidden" name="action" value="update_dealer">
                  <input type="hidden" name="dealer_id" value="<?= htmlspecialchars($d['DEALER_ID']) ?>">
                  <input type="number" name="official_bag_price_rwf" value="<?= (float)$d['OFFICIAL_BAG_PRICE_RWF'] ?>" style="width:95px;padding:4px;">
                  <select name="status" style="width:110px;padding:4px;">
                    <option value="ACTIVE" <?= $d['STATUS']==='ACTIVE'?'selected':'' ?>>ACTIVE</option>
                    <option value="SUSPENDED" <?= $d['STATUS']==='SUSPENDED'?'selected':'' ?>>SUSPENDED</option>
                  </select>
                  <button class="btn btn-sm" type="submit">Save Changes</button>
                </form>
              </td>
              <td>
                <form method="post" onsubmit="return confirm('Delete dealer <?= htmlspecialchars($d['DEALER_ID']) ?>?');">
                  <input type="hidden" name="action" value="delete_dealer">
                  <input type="hidden" name="dealer_id" value="<?= htmlspecialchars($d['DEALER_ID']) ?>">
                  <button class="btn btn-sm btn-red" type="submit">Delete</button>
                </form>
              </td>
            </tr>
          <?php endforeach; ?>
        </table>
      </div>

    <?php elseif ($page === 'reconciliation'): ?>
      <div class="page-head">
        <div>
          <h2>Monthly Stock Reconciliation &amp; Revenue Leakage</h2>
          <p>Run bulk reconciliation package (<code>pkg_cimerwa_reconciliation</code>) and approve owner audits</p>
        </div>
      </div>

      <div class="card">
        <h3>Execute Batch Reconciliation (<code>BULK COLLECT + FORALL</code>)</h3>
        <form method="post" class="inline-form" style="gap:10px;">
          <input type="hidden" name="action" value="run_recon">
          <label style="margin:0;">Target Month (YYYY-MM):</label>
          <input name="recon_month" value="2024-06" style="max-width:140px;" required>
          <button class="btn btn-orange" type="submit">Run Monthly Reconciliation</button>
        </form>
      </div>

      <div class="card">
        <h3>Reconciliation Statements (<code>MONTHLY_RECONCILIATION</code>)</h3>
        <?php $recons = fetch_rows($conn, "SELECT m.recon_id, m.recon_month, d.dealer_name, m.opening_stock, m.total_received, m.total_sold, m.physical_floor_count, m.stock_gap, m.bank_deposit_amount, m.revenue_gap, m.recon_status FROM MONTHLY_RECONCILIATION m JOIN DEALER d ON d.dealer_id=m.dealer_id ORDER BY m.recon_month DESC, m.revenue_gap DESC FETCH FIRST 20 ROWS ONLY"); ?>
        <table>
          <tr><th>ID</th><th>Month</th><th>Dealer</th><th>Rec'd / Sold</th><th>Stock Gap</th><th>Bank Deposit</th><th>Revenue Gap</th><th>Status</th><th>Owner Sign-Off</th></tr>
          <?php foreach ($recons as $r): ?>
            <tr>
              <td><?= (int)$r['RECON_ID'] ?></td>
              <td><?= htmlspecialchars($r['RECON_MONTH']) ?></td>
              <td><?= htmlspecialchars($r['DEALER_NAME']) ?></td>
              <td><?= (int)$r['TOTAL_RECEIVED'] ?> / <?= (int)$r['TOTAL_SOLD'] ?></td>
              <td><span class="<?= (int)$r['STOCK_GAP']>0?'pill-err':'pill-ok' ?>"><?= (int)$r['STOCK_GAP'] ?> bags</span></td>
              <td><?= number_format((float)$r['BANK_DEPOSIT_AMOUNT']) ?></td>
              <td><strong><?= number_format((float)$r['REVENUE_GAP']) ?> RWF</strong></td>
              <td><span class="<?= $r['RECON_STATUS']==='DISCREPANCY'?'pill-err':($r['RECON_STATUS']==='AUDITED'?'pill-ok':'pill-warn') ?>"><?= htmlspecialchars($r['RECON_STATUS']) ?></span></td>
              <td>
                <form method="post">
                  <input type="hidden" name="action" value="mark_audited">
                  <input type="hidden" name="recon_id" value="<?= (int)$r['RECON_ID'] ?>">
                  <button class="btn btn-sm btn-green" type="submit">Mark Audited</button>
                </form>
              </td>
            </tr>
          <?php endforeach; ?>
        </table>
      </div>

    <?php elseif ($page === 'security'): ?>
      <div class="page-head">
        <div>
          <h2>Security Rules, Public Holidays &amp; Audit Trail</h2>
          <p>Manage Rwanda holidays, test bind-variable SQLi protection, and monitor autonomous audit logs</p>
        </div>
      </div>

      <div class="grid-2">
        <div class="card">
          <h3>SQL Injection Defense Test (<code>sp_safe_dealer_lookup</code>)</h3>
          <p class="sub">Validates input regex <code>^DLR-[0-9]{3}$</code> + Oracle bind variable (<code>:id</code>). Payload <code>DLR-001' OR '1'='1</code> is blocked with <code>-20102</code>.</p>
          <form method="post" class="inline-form">
            <input type="hidden" name="action" value="safe_lookup">
            <input name="lookup_input" value="DLR-001' OR '1'='1" style="flex:1;">
            <button class="btn btn-red" type="submit">Test Lookup</button>
          </form>
        </div>

        <div class="card">
          <h3>Public Holidays Table (<code>HOLIDAYS</code>)</h3>
          <form method="post" class="inline-form" style="margin-bottom:10px;flex-wrap:wrap;">
            <input type="hidden" name="action" value="add_holiday">
            <input type="date" name="holiday_date" value="2027-04-07" style="max-width:145px;" required>
            <input name="holiday_name" placeholder="Holiday Name" style="flex:1;min-width:150px;" required>
            <button class="btn btn-sm btn-green" type="submit">+ Add Holiday</button>
          </form>
          <?php $hols = fetch_rows($conn, "SELECT holiday_id, TO_CHAR(holiday_date,'YYYY-MM-DD (DY)') AS dt, holiday_name, is_active FROM HOLIDAYS ORDER BY holiday_date"); ?>
          <table>
            <tr><th>Date</th><th>Holiday</th><th>Active</th><th>Toggle</th></tr>
            <?php foreach ($hols as $h): ?>
              <tr>
                <td><?= htmlspecialchars($h['DT']) ?></td>
                <td><?= htmlspecialchars($h['HOLIDAY_NAME']) ?></td>
                <td><span class="<?= $h['IS_ACTIVE']==='Y'?'pill-ok':'pill-warn' ?>"><?= htmlspecialchars($h['IS_ACTIVE']) ?></span></td>
                <td>
                  <form method="post">
                    <input type="hidden" name="action" value="toggle_holiday">
                    <input type="hidden" name="holiday_id" value="<?= (int)$h['HOLIDAY_ID'] ?>">
                    <input type="hidden" name="new_state" value="<?= $h['IS_ACTIVE']==='Y'?'N':'Y' ?>">
                    <button class="btn btn-sm" type="submit"><?= $h['IS_ACTIVE']==='Y'?'Disable':'Enable' ?></button>
                  </form>
                </td>
              </tr>
            <?php endforeach; ?>
          </table>
        </div>
      </div>

      <div class="card">
        <h3>Full Security Audit Log (<code>SECURITY_AUDIT_LOG</code>)</h3>
        <?php $aud_all = fetch_rows($conn, "SELECT sec_audit_id, attempt_user, TO_CHAR(attempt_timestamp,'YYYY-MM-DD HH24:MI:SS') AS ts, table_name, operation, attempt_result, TO_CHAR(effective_date,'YYYY-MM-DD') AS dt, reason_message FROM SECURITY_AUDIT_LOG ORDER BY sec_audit_id DESC FETCH FIRST 25 ROWS ONLY"); ?>
        <table>
          <tr><th>ID</th><th>Timestamp</th><th>User</th><th>Table</th><th>Op</th><th>Result</th><th>Effective Date</th><th>Reason</th></tr>
          <?php foreach ($aud_all as $a): ?>
            <tr>
              <td><?= (int)$a['SEC_AUDIT_ID'] ?></td>
              <td><?= htmlspecialchars($a['TS']) ?></td>
              <td><?= htmlspecialchars($a['ATTEMPT_USER']) ?></td>
              <td><?= htmlspecialchars($a['TABLE_NAME']) ?></td>
              <td><?= htmlspecialchars($a['OPERATION']) ?></td>
              <td><span class="<?= $a['ATTEMPT_RESULT']==='DENIED'?'pill-err':'pill-ok' ?>"><?= htmlspecialchars($a['ATTEMPT_RESULT']) ?></span></td>
              <td><?= htmlspecialchars($a['DT']) ?></td>
              <td><?= htmlspecialchars($a['REASON_MESSAGE']) ?></td>
            </tr>
          <?php endforeach; ?>
        </table>
      </div>
    <?php endif; ?>
  </main>
</div>
<?php oci_close($conn); endif; ?>

<footer>
  <div><strong>cimerwaTrack</strong> · Cement distribution · Stock reconciliation · Revenue leakage detection</div>
  <div>DUSHIMIMANA Emmanuel (20251SEN201) · Monday Grp I · All Rules Enforced in Oracle PL/SQL</div>
</footer>
</body>
</html>
