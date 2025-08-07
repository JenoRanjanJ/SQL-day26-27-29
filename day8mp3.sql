CREATE DATABASE student_performance_db;
USE student_performance_db;

CREATE TABLE students (
    student_id INT PRIMARY KEY,
    student_name VARCHAR(100)
);

CREATE TABLE courses (
    course_id INT PRIMARY KEY,
    course_name VARCHAR(100),
    prerequisite_id INT
);

CREATE TABLE exams (
    exam_id INT PRIMARY KEY,
    student_id INT,
    course_id INT,
    semester INT,
    marks INT,
    exam_date DATE,
    FOREIGN KEY (student_id) REFERENCES students(student_id),
    FOREIGN KEY (course_id) REFERENCES courses(course_id)
);

INSERT INTO students VALUES
(1, 'Alice'),
(2, 'Bob'),
(3, 'Charlie');

INSERT INTO courses VALUES
(101, 'Mathematics I', NULL),
(102, 'Mathematics II', 101),
(103, 'Physics I', NULL),
(104, 'Physics II', 103),
(105, 'Chemistry', NULL);

INSERT INTO exams VALUES
(1, 1, 101, 1, 85, '2024-06-01'),
(2, 1, 102, 2, 90, '2024-12-10'),
(3, 2, 101, 1, 88, '2024-06-01'),
(4, 2, 102, 2, 91, '2024-12-10'),
(5, 3, 101, 1, 72, '2024-06-01'),
(6, 3, 102, 2, 75, '2024-12-10'),
(7, 1, 103, 1, 78, '2024-06-05'),
(8, 1, 104, 2, 82, '2024-12-15'),
(9, 2, 103, 1, 79, '2024-06-05'),
(10, 2, 104, 2, 84, '2024-12-15'),
(11, 3, 103, 1, 85, '2024-06-05'),
(12, 3, 104, 2, 88, '2024-12-15');

WITH subject_rank AS (
    SELECT course_id, semester, student_id, marks,
           RANK() OVER (PARTITION BY course_id, semester ORDER BY marks DESC) AS subject_rank
    FROM exams
),
attempt_order AS (
    SELECT exam_id, student_id, course_id,
           ROW_NUMBER() OVER (PARTITION BY student_id, course_id ORDER BY exam_date) AS attempt_no
    FROM exams
),
marks_comparison AS (
    SELECT student_id, course_id, semester, marks,
           LAG(marks) OVER (PARTITION BY student_id, course_id ORDER BY semester) AS prev_marks,
           LEAD(marks) OVER (PARTITION BY student_id, course_id ORDER BY semester) AS next_marks
    FROM exams
),
subject_analysis AS (
    SELECT course_id, semester, AVG(marks) AS avg_marks, MAX(marks) AS max_marks, MIN(marks) AS min_marks
    FROM exams
    GROUP BY course_id, semester
),
semester_analysis AS (
    SELECT semester, AVG(marks) AS avg_semester_marks
    FROM exams
    GROUP BY semester
),
prerequisite_path AS (
    SELECT course_id, course_name, prerequisite_id, course_id AS root_course, course_name AS path
    FROM courses
    WHERE prerequisite_id IS NULL
    UNION ALL
    SELECT c.course_id, c.course_name, c.prerequisite_id, p.root_course,
           CONCAT(p.path, ' -> ', c.course_name)
    FROM courses c
    JOIN prerequisite_path p ON c.prerequisite_id = p.course_id
)

SELECT * FROM subject_rank;
SELECT * FROM attempt_order;
SELECT * FROM marks_comparison;
SELECT * FROM subject_analysis;
SELECT * FROM semester_analysis;
SELECT * FROM prerequisite_path;
