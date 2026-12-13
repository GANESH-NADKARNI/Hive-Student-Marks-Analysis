-- 02_analysis.sql
-- SQL-like analysis of student marks.
-- Run:  C:\Hive\hive-cli.cmd -f queries\02_analysis.sql

USE college_db;

-- On Windows, Hive's automatic map join starts a local task that fails with
-- "MapredLocalTask ... return code 1". Turn it off so joins run as normal MapReduce.
SET hive.auto.convert.join=false;

-- 1. View with total, percentage and PASS/FAIL (pass mark: 50 percent)
CREATE VIEW IF NOT EXISTS student_result AS
SELECT roll_no, name, department, maths, physics, programming,
       (maths + physics + programming) AS total,
       ROUND((maths + physics + programming) / 3, 2) AS percentage,
       CASE WHEN (maths + physics + programming) / 3 >= 50 THEN 'PASS'
            ELSE 'FAIL' END AS status
FROM student_marks;

SELECT * FROM student_result ORDER BY roll_no;

-- 2. Grade: A >= 85, B >= 70, C >= 50, otherwise F
SELECT name, percentage,
       CASE WHEN percentage >= 85 THEN 'A'
            WHEN percentage >= 70 THEN 'B'
            WHEN percentage >= 50 THEN 'C'
            ELSE 'F' END AS grade
FROM student_result
ORDER BY percentage DESC;

-- 3. Rank in the class
SELECT name, total, RANK() OVER (ORDER BY total DESC) AS student_rank
FROM student_result;

-- 4. Topper
SELECT name, department, total, percentage
FROM student_result
ORDER BY total DESC
LIMIT 1;

-- 5. Pass and fail count
SELECT status, COUNT(*) AS students
FROM student_result
GROUP BY status;

-- 6. Department-wise average percentage
SELECT department, COUNT(*) AS students,
       ROUND(AVG(total) / 3, 2) AS avg_percentage
FROM student_result
GROUP BY department
ORDER BY avg_percentage DESC;

-- 7. Subject-wise average, highest and lowest
SELECT ROUND(AVG(maths), 2)       AS avg_maths,       MAX(maths)       AS max_maths,       MIN(maths)       AS min_maths,
       ROUND(AVG(physics), 2)     AS avg_physics,     MAX(physics)     AS max_physics,     MIN(physics)     AS min_physics,
       ROUND(AVG(programming), 2) AS avg_programming, MAX(programming) AS max_programming, MIN(programming) AS min_programming
FROM student_marks;

-- 8. Students who scored below 40 in any subject
SELECT name, maths, physics, programming
FROM student_marks
WHERE maths < 40 OR physics < 40 OR programming < 40;

-- 9. Students above the class average
SELECT name, percentage
FROM student_result
WHERE percentage > (SELECT AVG(total) / 3 FROM student_result)
ORDER BY percentage DESC;

-- 10. Save the final result as a new table
CREATE TABLE IF NOT EXISTS final_result AS
SELECT * FROM student_result;

SELECT * FROM final_result;
