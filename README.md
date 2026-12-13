# Hive – Load Student Data and Analyze Marks with SQL

Load a small student marks file into **Apache Hive** on Windows 11 and analyze it with SQL-like queries: total, percentage, PASS/FAIL, grade, rank, topper, department and subject statistics.

> **Prerequisite:** Hadoop 3.3.6 and Hive 4.0.1 working on Windows, as described in the **Hadoop_setup_win11** and **Apache-Hive-setup-Win11** repositories. This guide uses the `C:\Hive\hive-cli.cmd` helper script from that setup.

## Technologies Used

- Apache Hive 4.0.1 (Derby metastore)
- Apache Hadoop 3.3.6 (HDFS)
- Windows 11

## Project Structure

```text
Hive-Student-Marks-Analysis/
│
├── data/
│   └── student_marks.csv
│
├── queries/
│   ├── 01_create_and_load.sql
│   ├── 02_analysis.sql
│   └── 03_cleanup.sql
│
├── README.md
│
└── troubleshoot/
    └── README.md
```

## 1. Dataset

`student_marks.csv` (no header row): `roll_no, name, department, maths, physics, programming`

```csv
101,Alice,CSE,85,90,78
102,Bob,CSE,65,70,60
103,Charlie,ECE,92,88,95
104,David,ECE,45,50,40
105,Eva,ME,76,82,80
106,Farhan,ME,38,42,35
```

Rules used in this lab: total of 3 subjects (max 300), percentage = total / 3, **PASS** if percentage is 50 or more.

## 2. Start Hadoop and Check Hive

Hive stores its tables in HDFS, so Hadoop must be running first.

```cmd
cd /d C:\Hadoop\hadoop-3.3.6\sbin
start-dfs.cmd
start-yarn.cmd
jps
```

`jps` must show `NameNode`, `DataNode`, `ResourceManager` and `NodeManager`. Check the HDFS address and that HDFS answers:

```cmd
hdfs getconf -confKey fs.defaultFS
hdfs dfs -ls /
```

The first command must print `hdfs://localhost:19000` (the address from the Hadoop setup repo). If a later command says `Name node is in safe mode`, wait about 30 seconds after starting and run `hdfs dfsadmin -safemode get` until it prints `Safe mode is OFF`. Web interfaces: NameNode at http://localhost:9870 and ResourceManager at http://localhost:8088.

Check the Hive warehouse folder in HDFS:

```cmd
hdfs dfs -ls /user/hive
```

If `/user/hive/warehouse` is missing, create it as in the Hive setup repo:

```cmd
hdfs dfs -mkdir -p /tmp
hdfs dfs -mkdir -p /user/hive/warehouse
hdfs dfs -chmod -R 777 /tmp
hdfs dfs -chmod -R 777 /user/hive/warehouse
```

In your Hive setup, queries run as local MapReduce jobs (`hive.execution.engine` is `mr` with `mapreduce.framework.name` set to `local`), so YARN is not needed by Hive itself. The tables and data live in HDFS.

## 3. Create the Data Files

Create the folder Hive will read from. Notepad opens for each command: click **Yes** to create the file, paste the content and save.

```cmd
mkdir C:\data\hive
cd /d C:\data\hive
```

**student_marks.csv**

```cmd
notepad C:\data\hive\student_marks.csv
```

```csv
101,Alice,CSE,85,90,78
102,Bob,CSE,65,70,60
103,Charlie,ECE,92,88,95
104,David,ECE,45,50,40
105,Eva,ME,76,82,80
106,Farhan,ME,38,42,35
```

Check the files (Notepad can add a hidden `.txt`, so the names must be exact):

```cmd
dir C:\data\hive
type C:\data\hive\student_marks.csv
```

> The same files are also in the `data` folder of this repo if you prefer to copy them.

## 4. Start Hive

```cmd
C:\Hive\hive-cli.cmd
```

Wait for `hive>`. Every statement ends with `;`.

## 5. Create the Table and Load the Data

```sql
CREATE DATABASE IF NOT EXISTS college_db;
USE college_db;

CREATE TABLE student_marks (
    roll_no     INT,
    name        STRING,
    department  STRING,
    maths       INT,
    physics     INT,
    programming INT
)
ROW FORMAT DELIMITED
FIELDS TERMINATED BY ','
STORED AS TEXTFILE;

LOAD DATA LOCAL INPATH 'C:/data/hive/student_marks.csv' INTO TABLE student_marks;

SELECT * FROM student_marks;
```

The last query must show all 6 students. Use forward slashes in the path.

### Check the data in HDFS

Open a second Command Prompt and look at the warehouse (Hive keeps the first one busy):

```cmd
hdfs dfs -ls -R /user/hive/warehouse
```

You should see the `student_marks` table folder with the loaded file inside the `college_db` database folder. The exact folder names depend on your Hive version, so use `-ls -R` to find them.

## 6. Create a Result View

A view keeps the total, percentage and status in one place, so later queries stay short.

```sql
CREATE VIEW student_result AS
SELECT roll_no, name, department, maths, physics, programming,
       (maths + physics + programming) AS total,
       ROUND((maths + physics + programming) / 3, 2) AS percentage,
       CASE WHEN (maths + physics + programming) / 3 >= 50 THEN 'PASS'
            ELSE 'FAIL' END AS status
FROM student_marks;

SELECT * FROM student_result ORDER BY roll_no;
```

| Name | Total | Percentage | Status |
|---|---|---|---|
| Alice | 253 | 84.33 | PASS |
| Bob | 195 | 65.0 | PASS |
| Charlie | 275 | 91.67 | PASS |
| David | 135 | 45.0 | FAIL |
| Eva | 238 | 79.33 | PASS |
| Farhan | 115 | 38.33 | FAIL |

## 7. Analysis Queries

On Windows, turn off the automatic map join first. Without it, the subquery in 7.8 fails with `FAILED: Execution Error, return code 1 from org.apache.hadoop.hive.ql.exec.mr.MapredLocalTask`. The setting lasts until you leave the Hive CLI.

```sql
SET hive.auto.convert.join=false;
```

Each query that needs MapReduce (`GROUP BY`, `RANK`, aggregates, the subquery) takes about 45 to 60 seconds on a single machine, so `02_analysis.sql` takes about 10 minutes in total. Queries that only read a table answer in a second or two.

### 7.1 Grade

A is 85 or more, B is 70 or more, C is 50 or more, otherwise F.

```sql
SELECT name, percentage,
       CASE WHEN percentage >= 85 THEN 'A'
            WHEN percentage >= 70 THEN 'B'
            WHEN percentage >= 50 THEN 'C'
            ELSE 'F' END AS grade
FROM student_result
ORDER BY percentage DESC;
```

Charlie A, Alice B, Eva B, Bob C, David F, Farhan F.

### 7.2 Rank in the class

```sql
SELECT name, total, RANK() OVER (ORDER BY total DESC) AS student_rank
FROM student_result;
```

```text
Charlie  275  1
Alice    253  2
Eva      238  3
Bob      195  4
David    135  5
Farhan   115  6
```

### 7.3 Topper

```sql
SELECT name, department, total, percentage
FROM student_result ORDER BY total DESC LIMIT 1;
```

```text
Charlie  ECE  275  91.67
```

### 7.4 Pass and fail count

```sql
SELECT status, COUNT(*) AS students FROM student_result GROUP BY status;
```

```text
FAIL  2
PASS  4
```

### 7.5 Department-wise average

```sql
SELECT department, COUNT(*) AS students, ROUND(AVG(total) / 3, 2) AS avg_percentage
FROM student_result
GROUP BY department
ORDER BY avg_percentage DESC;
```

```text
CSE  2  74.67
ECE  2  68.33
ME   2  58.83
```

### 7.6 Subject-wise average, highest and lowest

```sql
SELECT ROUND(AVG(maths), 2)       AS avg_maths,       MAX(maths)       AS max_maths,       MIN(maths)       AS min_maths,
       ROUND(AVG(physics), 2)     AS avg_physics,     MAX(physics)     AS max_physics,     MIN(physics)     AS min_physics,
       ROUND(AVG(programming), 2) AS avg_programming, MAX(programming) AS max_programming, MIN(programming) AS min_programming
FROM student_marks;
```

| Subject | Average | Highest | Lowest |
|---|---|---|---|
| Maths | 66.83 | 92 | 38 |
| Physics | 70.33 | 90 | 42 |
| Programming | 64.67 | 95 | 35 |

### 7.7 Students below 40 in any subject

```sql
SELECT name, maths, physics, programming
FROM student_marks
WHERE maths < 40 OR physics < 40 OR programming < 40;
```

```text
Farhan  38  42  35
```

### 7.8 Students above the class average

```sql
SELECT name, percentage
FROM student_result
WHERE percentage > (SELECT AVG(total) / 3 FROM student_result)
ORDER BY percentage DESC;
```

The class average is 67.28, so the result is Charlie (91.67), Alice (84.33) and Eva (79.33).

### 7.9 Save the final result as a table

```sql
CREATE TABLE final_result AS SELECT * FROM student_result;
SELECT * FROM final_result;
```

## 8. Clean Up

Run this before repeating the lab, because `LOAD DATA` appends rows each time:

```sql
DROP TABLE IF EXISTS final_result;
DROP VIEW IF EXISTS student_result;
DROP TABLE IF EXISTS student_marks;
DROP DATABASE IF EXISTS college_db;
```

Leave the Hive CLI with `exit;`.

## 9. Run the Whole Lab from Script Files

Open Command Prompt in the repo folder (the `queries` folder is there):

```cmd
C:\Hive\hive-cli.cmd -f queries\01_create_and_load.sql
C:\Hive\hive-cli.cmd -f queries\02_analysis.sql
C:\Hive\hive-cli.cmd -f queries\03_cleanup.sql
```

If a step fails, see [troubleshoot/README.md](troubleshoot/README.md).
