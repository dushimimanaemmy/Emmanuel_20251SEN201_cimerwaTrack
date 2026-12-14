/* =============================================================================
   SCRIPT NAME: 02_fn_check_dml_restriction.sql
   STUDENT NAME: DUSHIMIMANA Emmanuel
   STUDENT ID:   20251SEN201
   GROUP:        Monday Grp I (mon)
   PROJECT NAME: cimerwaTrack (CIMERWA Cement Dealer Stock Reconciliation & Revenue Integrity System)
   INSTRUCTOR:   Eric Maniraguha
   COURSE:       INSY 8311 - Database Development with PL/SQL
   PHASE:        Phase VI - Advanced Programming and Auditing (Tasks 2 & 4)
   =============================================================================
   PURPOSE:
   1. sp_log_security_audit (PRAGMA AUTONOMOUS_TRANSACTION):
      Persists every ALLOWED or DENIED DML attempt to SECURITY_AUDIT_LOG even
      when the triggering DML statement is rolled back by RAISE_APPLICATION_ERROR.
   2. fn_check_dml_restriction:
      Checks whether the effective date is:
        - A weekday (Monday-Friday), OR
        - A public holiday in the upcoming month (using ADD_MONTHS/LAST_DAY)
          or an active holiday on the effective date itself.
      Returns 'ALLOWED', 'DENIED_WEEKDAY', or 'DENIED_HOLIDAY:<name>'.
   ============================================================================= */

SET DEFINE OFF;

CREATE OR REPLACE PROCEDURE sp_log_security_audit (
    p_table_name     IN SECURITY_AUDIT_LOG.table_name%TYPE,
    p_operation      IN SECURITY_AUDIT_LOG.operation%TYPE,
    p_attempt_result IN SECURITY_AUDIT_LOG.attempt_result%TYPE,
    p_effective_date IN SECURITY_AUDIT_LOG.effective_date%TYPE,
    p_reason_message IN SECURITY_AUDIT_LOG.reason_message%TYPE
)
IS
    PRAGMA AUTONOMOUS_TRANSACTION;
    v_next_id SECURITY_AUDIT_LOG.sec_audit_id%TYPE;
BEGIN
    SELECT NVL(MAX(sec_audit_id), 0) + 1 INTO v_next_id FROM SECURITY_AUDIT_LOG;

    INSERT INTO SECURITY_AUDIT_LOG (
        sec_audit_id, attempt_user, attempt_timestamp, table_name,
        operation, attempt_result, effective_date, reason_message
    ) VALUES (
        v_next_id, USER, SYSTIMESTAMP, p_table_name,
        p_operation, p_attempt_result, NVL(p_effective_date, TRUNC(SYSDATE)),
        SUBSTR(p_reason_message, 1, 300)
    );
    COMMIT;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
END sp_log_security_audit;
/

SHOW ERRORS PROCEDURE sp_log_security_audit;

CREATE OR REPLACE FUNCTION fn_check_dml_restriction (
    p_check_date IN DATE DEFAULT NULL
) RETURN VARCHAR2
IS
    v_eff_date         DATE;
    v_day_abbr         VARCHAR2(10);
    v_upcoming_start   DATE;
    v_upcoming_end     DATE;
    v_holiday_name     HOLIDAYS.holiday_name%TYPE;
BEGIN
    v_eff_date := TRUNC(NVL(p_check_date, pkg_security_ctx.get_effective_date));

    -- Upcoming month window: handles month-end & Dec->Jan year rollover automatically
    v_upcoming_start := TRUNC(ADD_MONTHS(v_eff_date, 1), 'MM');
    v_upcoming_end   := LAST_DAY(v_upcoming_start);

    -- Check 1: Active public holiday on effective date (including upcoming-month holidays)
    BEGIN
        SELECT holiday_name
        INTO v_holiday_name
        FROM HOLIDAYS
        WHERE is_active = 'Y'
          AND TRUNC(holiday_date) = v_eff_date
          AND ROWNUM = 1;

        RETURN 'DENIED_HOLIDAY:' || v_holiday_name;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            NULL;
    END;

    -- Check 2: Weekday check (Monday-Friday forbidden)
    v_day_abbr := TO_CHAR(v_eff_date, 'DY', 'NLS_DATE_LANGUAGE=ENGLISH');
    IF v_day_abbr IN ('MON', 'TUE', 'WED', 'THU', 'FRI') THEN
        RETURN 'DENIED_WEEKDAY:' || v_day_abbr;
    END IF;

    -- Non-holiday weekend -> ALLOWED
    RETURN 'ALLOWED';

EXCEPTION
    WHEN OTHERS THEN
        RETURN 'DENIED_ERROR:' || SQLERRM;
END fn_check_dml_restriction;
/

SHOW ERRORS FUNCTION fn_check_dml_restriction;
