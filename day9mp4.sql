CREATE DATABASE university_performance_warehouse_db;
USE university_performance_warehouse_db;

CREATE TABLE oltp_students (
    student_id INT PRIMARY KEY,
    name VARCHAR(100),
    department VARCHAR(100),
    batch_year INT
);

CREATE TABLE oltp_subjects (
    subject_id INT PRIMARY KEY,
    subject_name VARCHAR(100),
    department VARCHAR(100)
);

CREATE TABLE oltp_exams (
    exam_id INT PRIMARY KEY,
    subject_id INT,
    exam_date DATE,
    FOREIGN KEY (subject_id) REFERENCES oltp_subjects(subject_id)
);

CREATE TABLE oltp_grades (
    grade_id INT PRIMARY KEY,
    student_id INT,
    exam_id INT,
    raw_score VARCHAR(10),
    FOREIGN KEY (student_id) REFERENCES oltp_students(student_id),
    FOREIGN KEY (exam_id) REFERENCES oltp_exams(exam_id)
);

CREATE TABLE dim_time (
    date_id INT PRIMARY KEY AUTO_INCREMENT,
    full_date DATE,
    day INT,
    month INT,
    year INT,
    semester VARCHAR(10)
);

CREATE TABLE dim_student (
    student_id INT PRIMARY KEY,
    name VARCHAR(100),
    department VARCHAR(100),
    batch_year INT
);

CREATE TABLE dim_subject (
    subject_id INT PRIMARY KEY,
    subject_name VARCHAR(100),
    department VARCHAR(100)
);

CREATE TABLE fact_scores (
    fact_id INT PRIMARY KEY AUTO_INCREMENT,
    student_id INT,
    subject_id INT,
    date_id INT,
    numeric_score DECIMAL(5,2),
    pass_flag BOOLEAN,
    FOREIGN KEY (student_id) REFERENCES dim_student(student_id),
    FOREIGN KEY (subject_id) REFERENCES dim_subject(subject_id),
    FOREIGN KEY (date_id) REFERENCES dim_time(date_id)
);

INSERT INTO dim_student (student_id, name, department, batch_year)
SELECT student_id, name, department, batch_year FROM oltp_students;

INSERT INTO dim_subject (subject_id, subject_name, department)
SELECT subject_id, subject_name, department FROM oltp_subjects;

INSERT INTO dim_time (full_date, day, month, year, semester)
SELECT DISTINCT
    exam_date,
    DAY(exam_date),
    MONTH(exam_date),
    YEAR(exam_date),
    CASE
        WHEN MONTH(exam_date) BETWEEN 1 AND 6 THEN 'Spring'
        ELSE 'Fall'
    END
FROM oltp_exams;

CREATE TEMPORARY TABLE transformed_grades AS
SELECT 
    g.student_id,
    e.subject_id,
    e.exam_date,
    CASE
        WHEN g.raw_score REGEXP '^[0-9]+$' THEN CAST(g.raw_score AS DECIMAL(5,2))
        WHEN g.raw_score = 'A' THEN 90
        WHEN g.raw_score = 'B' THEN 80
        WHEN g.raw_score = 'C' THEN 70
        WHEN g.raw_score = 'D' THEN 60
        WHEN g.raw_score = 'F' THEN 50
        ELSE NULL
    END AS numeric_score
FROM oltp_grades g
JOIN oltp_exams e ON g.exam_id = e.exam_id;

INSERT INTO fact_scores (student_id, subject_id, date_id, numeric_score, pass_flag)
SELECT 
    tg.student_id,
    tg.subject_id,
    dt.date_id,
    tg.numeric_score,
    CASE WHEN tg.numeric_score >= 60 THEN TRUE ELSE FALSE END
FROM transformed_grades tg
JOIN dim_time dt ON tg.exam_date = dt.full_date;

SELECT year, semester, AVG(numeric_score) AS avg_score
FROM fact_scores f
JOIN dim_time t ON f.date_id = t.date_id
GROUP BY year, semester
ORDER BY year, semester;

SELECT s.subject_name, 
       ROUND(100.0 * SUM(CASE WHEN f.pass_flag = FALSE THEN 1 ELSE 0 END)/COUNT(*), 2) AS failure_rate
FROM fact_scores f
JOIN dim_subject s ON f.subject_id = s.subject_id
GROUP BY s.subject_name
ORDER BY failure_rate DESC;

SELECT d.department, AVG(f.numeric_score) AS avg_score
FROM fact_scores f
JOIN dim_student d ON f.student_id = d.student_id
GROUP BY d.department
ORDER BY avg_score DESC;

SELECT d.batch_year, AVG(f.numeric_score) AS avg_score
FROM fact_scores f
JOIN dim_student d ON f.student_id = d.student_id
GROUP BY d.batch_year
ORDER BY avg_score DESC;
