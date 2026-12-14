# Phase VI Trace & TKPROF Guide (`trace/`)

**Student:** DUSHIMIMANA Emmanuel (`20251SEN201`)  
**Group:** Monday Grp I (`mon`)  
**PDB:** `MON_20251SEN201_EMMANUEL_CD_DB`

## Overview
Running `plsql/triggers/05_trace_transactions.sql` (or `plsql/run_phase6_all.sql`) generates two raw Oracle `.trc` files in your Oracle `Diag Trace` directory:
1. `*_CIMERWA_TX1_SINGLE.trc` — **Transaction 1**: Row-by-row PL/SQL cursor loop with `TO_CHAR(sale_date, 'YYYY-MM')` (suppresses index usage) and 100 individual `UPDATE` statements.
2. `*_CIMERWA_TX2_BULK.trc` — **Transaction 2**: Indexed `BULK COLLECT` using `idx_daily_sales_dealer_date` followed by a single `FORALL` bulk `UPDATE`.

## Generate TKPROF Reports Locally
After running `sqlplus /nolog @plsql/run_phase6_all.sql`, check the `Diag Trace` path printed in `screenshots/phase6_verification_spool.txt`, then run in PowerShell from the repository root:

```powershell
# Replace <DIAG_TRACE_DIR> with the Diag Trace path printed by 05_trace_transactions.sql
$diag = "<DIAG_TRACE_DIR>"
$tx1 = (Get-ChildItem "$diag\*CIMERWA_TX1_SINGLE.trc" | Sort-Object LastWriteTime -Descending | Select-Object -First 1).FullName
$tx2 = (Get-ChildItem "$diag\*CIMERWA_TX2_BULK.trc"   | Sort-Object LastWriteTime -Descending | Select-Object -First 1).FullName

tkprof $tx1 trace\tkprof_tx1_single.txt sys=no sort=exeela,prsela,fchela
tkprof $tx2 trace\tkprof_tx2_bulk.txt   sys=no sort=exeela,prsela,fchela
```

## Expected TKPROF Comparison Summary
| Metric | TX1 (`tkprof_tx1_single.txt`) | TX2 (`tkprof_tx2_bulk.txt`) | Improvement |
|---|---|---|---|
| **Access Path** | `TABLE ACCESS FULL` on `DAILY_SALES` (`TO_CHAR` disables index) | `INDEX RANGE SCAN` via `IDX_DAILY_SALES_DEALER_DATE` | Eliminates full table scan |
| **SQL Execute Count** | 100 individual `UPDATE` executions (100 PL/SQL-to-SQL context switches) | 1 `FORALL` bulk `UPDATE` execution | ~99% fewer context switches |
| **Parse / Execute Elapsed** | Higher recursive/loop overhead across 100 calls | Single parse + single array bind execution | Faster elapsed & CPU time |
