CREATE DATABASE organization_hierarchy_db;
USE organization_hierarchy_db;

CREATE TABLE employees (
    emp_id INT PRIMARY KEY,
    emp_name VARCHAR(100),
    manager_id INT,
    join_date DATE
);

INSERT INTO employees VALUES
(1, 'CEO', NULL, '2020-01-01'),
(2, 'Director A', 1, '2020-03-01'),
(3, 'Director B', 1, '2020-04-01'),
(4, 'Manager A1', 2, '2021-01-01'),
(5, 'Manager A2', 2, '2021-06-01'),
(6, 'Manager B1', 3, '2021-03-01'),
(7, 'Employee X', 4, '2022-01-01'),
(8, 'Employee Y', 5, '2022-02-01'),
(9, 'Employee Z', 6, '2022-03-01');

WITH RECURSIVE org_chart AS (
    SELECT emp_id, emp_name, manager_id, emp_id AS root_id, emp_name AS path, 0 AS level
    FROM employees
    WHERE manager_id IS NULL
    UNION ALL
    SELECT e.emp_id, e.emp_name, e.manager_id, oc.root_id,
           CONCAT(oc.path, ' → ', e.emp_name), oc.level + 1
    FROM employees e
    JOIN org_chart oc ON e.manager_id = oc.emp_id
),
report_order AS (
    SELECT manager_id, emp_id, emp_name,
           ROW_NUMBER() OVER (PARTITION BY manager_id ORDER BY join_date) AS report_order
    FROM employees
    WHERE manager_id IS NOT NULL
),
subordinate_count AS (
    SELECT manager_id, COUNT(*) AS num_subordinates
    FROM employees
    WHERE manager_id IS NOT NULL
    GROUP BY manager_id
),
manager_rankings AS (
    SELECT manager_id, num_subordinates,
           RANK() OVER (ORDER BY num_subordinates DESC) AS subordinate_rank
    FROM subordinate_count
),
leadership_changes AS (
    SELECT emp_id, emp_name, manager_id, join_date,
           LAG(manager_id) OVER (PARTITION BY emp_id ORDER BY join_date) AS previous_manager,
           LEAD(manager_id) OVER (PARTITION BY emp_id ORDER BY join_date) AS next_manager
    FROM employees
)

SELECT * FROM org_chart;
SELECT * FROM report_order;
SELECT * FROM manager_rankings;
SELECT * FROM leadership_changes;
