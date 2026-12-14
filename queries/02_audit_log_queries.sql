SELECT attempt_result, COUNT(*) AS total
FROM SECURITY_AUDIT_LOG
GROUP BY attempt_result;