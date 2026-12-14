<?php
/* =============================================================================
 * SCRIPT NAME: innovation/db_config.php
 * STUDENT NAME: DUSHIMIMANA Emmanuel
 * STUDENT ID:   20251SEN201
 * GROUP:        Monday Grp I (mon)
 * PROJECT NAME: cimerwaTrack (CIMERWA Cement Dealer Stock Reconciliation & Revenue Integrity System)
 * KEYWORDS:     Cement distribution, Stock reconciliation, Revenue leakage detection
 * INSTRUCTOR:   Eric Maniraguha
 * COURSE:       INSY 8311 - Database Development with PL/SQL
 * PHASE:        Phase VII - Documentation, Innovation and Final Presentation
 * ============================================================================= */

session_start();

if ($_SERVER['REQUEST_METHOD'] === 'POST' && ($_POST['action'] ?? '') === 'connect_db') {
    $_SESSION['db_host']    = trim($_POST['db_host'] ?? 'localhost');
    $_SESSION['db_port']    = trim($_POST['db_port'] ?? '1521');
    $_SESSION['db_service'] = trim($_POST['db_service'] ?? 'MON_20251SEN201_EMMANUEL_CD_DB');
    $_SESSION['db_user']    = trim($_POST['db_user'] ?? 'emmanuel_admin');
    $pwd = $_POST['db_pass'] ?? '';
    if ($pwd !== '') {
        $_SESSION['db_pass'] = $pwd;
    }
}

if (isset($_GET['disconnect'])) {
    unset($_SESSION['db_pass'], $_SESSION['db_user']);
    header('Location: index.php');
    exit;
}

function get_db_config(): array {
    return [
        'host'    => $_SESSION['db_host']    ?? (getenv('CIMERWA_DB_HOST') ?: 'localhost'),
        'port'    => $_SESSION['db_port']    ?? (getenv('CIMERWA_DB_PORT') ?: '1521'),
        'service' => $_SESSION['db_service'] ?? (getenv('CIMERWA_DB_SERVICE') ?: 'MON_20251SEN201_EMMANUEL_CD_DB'),
        'user'    => $_SESSION['db_user']    ?? (getenv('CIMERWA_DB_USER') ?: 'emmanuel_admin'),
        'pass'    => $_SESSION['db_pass']    ?? (getenv('CIMERWA_DB_PASSWORD') ?: ''),
    ];
}

function get_oracle_connection(&$error_msg = null) {
    if (!function_exists('oci_connect')) {
        $error_msg = 'PHP OCI8 extension is not enabled. Enable extension=oci8_19 in php.ini with Oracle 26ai bin on PATH.';
        return false;
    }
    $cfg = get_db_config();
    if ($cfg['pass'] === '') {
        $error_msg = 'Please sign in with your Oracle PDB credentials to start.';
        return false;
    }
    $conn_str = sprintf('//%s:%s/%s', $cfg['host'], $cfg['port'], $cfg['service']);
    $conn = @oci_connect($cfg['user'], $cfg['pass'], $conn_str, 'AL32UTF8');
    if (!$conn) {
        $e = oci_error();
        $error_msg = $e ? $e['message'] : 'Unable to connect to Oracle PDB.';
        return false;
    }
    return $conn;
}
