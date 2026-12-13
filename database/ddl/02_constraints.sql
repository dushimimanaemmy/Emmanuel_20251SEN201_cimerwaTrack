SELECT sys_context('USERENV','SESSION_USER') AS session_user,
       sys_context('USERENV','CON_NAME')     AS pdb_name
FROM dual;

SELECT table_name, tablespace_name
FROM user_tables
WHERE table_name IN ('DEALER','CEMENT_PRODUCTS','DISPATCH_ORDERS','STOCK_RECEIPTS','DAILY_SALES','MONTHLY_RECONCILIATION','AUDIT_LOG')
ORDER BY table_name;

SELECT constraint_name, constraint_type, table_name, delete_rule, status, validated
FROM user_constraints
WHERE table_name IN ('DEALER','CEMENT_PRODUCTS','DISPATCH_ORDERS','STOCK_RECEIPTS','DAILY_SALES','MONTHLY_RECONCILIATION','AUDIT_LOG')
ORDER BY table_name, constraint_type, constraint_name;

SELECT COUNT(*) AS sys_generated_constraints
FROM user_constraints
WHERE constraint_name LIKE 'SYS_C%';