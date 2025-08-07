CREATE DATABASE course_curriculum_db;
USE course_curriculum_db;

CREATE TABLE courses (
    course_id INT PRIMARY KEY,
    course_name VARCHAR(100),
    course_type VARCHAR(20), -- 'Required' or 'Elective'
    prerequisite_id INT
);

CREATE TABLE students (
    student_id INT PRIMARY KEY,
    student_name VARCHAR(100)
);

CREATE TABLE student_courses (
    student_id INT,
    course_id INT,
    completion_date DATE,
    PRIMARY KEY (student_id, course_id),
    FOREIGN KEY (student_id) REFERENCES students(student_id),
    FOREIGN KEY (course_id) REFERENCES courses(course_id)
);

INSERT INTO courses VALUES
(1, 'Intro to Programming', 'Required', NULL),
(2, 'Data Structures', 'Required', 1),
(3, 'Algorithms', 'Required', 2),
(4, 'Databases', 'Required', 1),
(5, 'Web Development', 'Elective', 1),
(6, 'Machine Learning', 'Elective', 3),
(7, 'Cloud Computing', 'Elective', 4);

INSERT INTO students VALUES
(101, 'Alice'),
(102, 'Bob');

INSERT INTO student_courses VALUES
(101, 1, '2025-01-15'),
(101, 2, '2025-03-10'),
(101, 4, '2025-05-01'),
(102, 1, '2025-01-20'),
(102, 5, '2025-03-15');

WITH RECURSIVE course_paths AS (
    SELECT course_id, course_name, course_type, prerequisite_id,
           course_name AS path, course_id AS root_course
    FROM courses
    WHERE prerequisite_id IS NULL
    UNION ALL
    SELECT c.course_id, c.course_name, c.course_type, c.prerequisite_id,
           CONCAT(cp.path, ' → ', c.course_name), cp.root_course
    FROM courses c
    JOIN course_paths cp ON c.prerequisite_id = cp.course_id
),
course_priority AS (
    SELECT course_id, course_name, course_type,
           RANK() OVER (ORDER BY CASE WHEN course_type = 'Required' THEN 1 ELSE 2 END) AS priority_rank
    FROM courses
),
recommended_next_course AS (
    SELECT course_id, course_name,
           LEAD(course_name) OVER (ORDER BY course_id) AS next_course
    FROM courses
),
student_progress AS (
    SELECT sc.student_id, s.student_name, c.course_id, c.course_name, sc.completion_date
    FROM student_courses sc
    JOIN students s ON sc.student_id = s.student_id
    JOIN courses c ON sc.course_id = c.course_id
),
next_course_recommendation AS (
    SELECT s.student_id, s.student_name, c.course_id, c.course_name,
           LEAD(c.course_name) OVER (PARTITION BY s.student_id ORDER BY sc.completion_date) AS suggested_next
    FROM student_courses sc
    JOIN students s ON s.student_id = sc.student_id
    JOIN courses c ON sc.course_id = c.course_id
)

SELECT * FROM course_paths;
SELECT * FROM course_priority;
SELECT * FROM recommended_next_course;
SELECT * FROM student_progress;
SELECT * FROM next_course_recommendation;
