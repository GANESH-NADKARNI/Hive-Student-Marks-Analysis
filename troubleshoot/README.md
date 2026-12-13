# Hive Student Marks Analysis – Troubleshooting

| Error or symptom | Cause and fix |
|---|---|
| `'hive-cli.cmd' is not recognized` | Use the full path `C:\Hive\hive-cli.cmd`. Check the file is not saved as `hive-cli.cmd.txt` (Hive setup repo, Section 9). |
| `Another instance of Derby may have already booted the database` | Only one Hive session can run at a time. Close the other window, or delete `C:\Hive\metastore_db\*.lck` after closing all Hive processes. |
| `Invalid path` / `No files matching path` in `LOAD DATA` | Use forward slashes: `'C:/data/hive/student_marks.csv'`. Check `dir C:\data\hive`. |
| Marks columns show `NULL` | The file has a header row, extra spaces or the wrong delimiter. The CSV must have no header and use commas. |
| `Table already exists` / `View already exists` | Left over from an earlier run. Run `queries\03_cleanup.sql`. |
| Each student appears twice | `LOAD DATA` ran twice. Clean up and run the lab once. |
| `Table not found: student_result` | The view is created in `college_db`. Run `USE college_db;` first. |
| `FAILED: Execution Error, return code 1 from org.apache.hadoop.hive.ql.exec.mr.MapredLocalTask` | Hive's automatic map join (used for joins and the scalar subquery) starts a local task that fails on Windows. Run `SET hive.auto.convert.join=false;` first (the script `02_analysis.sql` already does). |
| `Warning: Shuffle Join ... is a cross product` during query 7.8 | Harmless. The subquery returns one row (the class average), so the "cross product" has only 6 result rows. The query still gives Charlie, Alice and Eva. |
| `ParseException` near `rank` or `status` | Do not use reserved or function names as column aliases. This lab uses `student_rank` and `status`, which work in Hive 4. |
| Scalar subquery in `WHERE` is rejected | Your Hive version may not allow it. Use two steps: run `SELECT AVG(total) / 3 FROM student_result;` and compare `percentage` with that number. |
| Query seems stuck after `Query ID = ...` | Hive starts a local MapReduce job for `GROUP BY` and joins. Wait 20 to 60 seconds. |
| `Permission denied` on `/user/hive/warehouse` or `/tmp` | `hdfs dfs -chmod -R 777 /tmp` and `hdfs dfs -chmod -R 777 /user/hive/warehouse`. |
| Connection refused / HDFS errors | Run `start-dfs.cmd` from `C:\Hadoop\hadoop-3.3.6\sbin` and check `jps`. HDFS must answer at `hdfs://localhost:19000` (`hdfs getconf -confKey fs.defaultFS`). |
