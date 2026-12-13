-- 01_create_and_load.sql
-- Run:  C:\Hive\hive-cli.cmd -f queries\01_create_and_load.sql

CREATE DATABASE IF NOT EXISTS college_db;
USE college_db;

CREATE TABLE IF NOT EXISTS student_marks (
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
