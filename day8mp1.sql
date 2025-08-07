CREATE DATABASE employee_promotion_db;
USE employee_promotion_db;

CREATE TABLE employees (
    emp_id INT PRIMARY KEY,
    emp_name VARCHAR(100),
    manager_id INT,
    join_date DATE
);

CREATE TABLE promotions (
    promo_id INT PRIMARY KEY,
    emp_id INT,
    role_title VARCHAR(100),
    salary DECIMAL(10,2),
    promo_date DATE,
    FOREIGN KEY (emp_id) REFERENCES employees(emp_id)
);

INSERT INTO employees VALUES
(1, 'Alice', NULL, '2015-01-10'),
(2, 'Bob', 1, '2016-03-15'),
(3, 'Charlie', 1, '2017-05-20'),
(4, 'David', 2, '2018-08-12'),
(5, 'Eva', 2, '2019-09-25');

INSERT INTO promotions VALUES
(101, 1, 'Junior Developer', 50000, '2015-01-10'),
(102, 1, 'Senior Developer', 70000, '2017-01-01'),
(103, 1, 'Lead Developer', 90000, '2019-06-01'),
(104, 2, 'Intern', 30000, '2016-03-15'),
(105, 2, 'Developer', 50000, '2017-09-01'),
(106, 2, 'Senior Developer', 65000, '2019-01-01'),
(107, 3, 'Intern', 30000, '2017-05-20'),
(108, 3, 'Developer', 45000, '2018-10-01'),
(109, 4, 'Trainee', 28000, '2018-08-12'),
(110, 5, 'Trainee', 28000, '2019-09-25');

WITH ordered_promotions AS (
  SELECT *,
         ROW_NUMBER() OVER (PARTITION BY emp_id ORDER BY promo_date) AS rn,
         LEAD(role_title) OVER (PARTITION BY emp_id ORDER BY promo_date) AS next_role,
         LEAD(salary) OVER (PARTITION BY emp_id ORDER BY promo_date) AS next_salary,
         LEAD(promo_date) OVER (PARTITION BY emp_id ORDER BY promo_date) AS next_promo_date
  FROM promotions
),
promotion_timeline AS (
  SELECT emp_id, role_title, salary, promo_date,
         next_role, next_salary, next_promo_date,
         DATEDIFF(next_promo_date, promo_date) AS days_between_promos
  FROM ordered_promotions
  WHERE next_promo_date IS NOT NULL
),
promotion_speed AS (
  SELECT emp_id,
         MIN(DATEDIFF(next_promo_date, promo_date)) AS fastest_promo_days
  FROM promotion_timeline
  GROUP BY emp_id
),
ranked_promotion_speed AS (
  SELECT emp_id, fastest_promo_days,
         RANK() OVER (ORDER BY fastest_promo_days) AS promo_rank
  FROM promotion_speed
),
manager_chain AS (
  SELECT emp_id, emp_name, manager_id, emp_id AS root_id, emp_name AS path
  FROM employees
  WHERE manager_id IS NULL
  UNION ALL
  SELECT e.emp_id, e.emp_name, e.manager_id, mc.root_id, CONCAT(mc.path, ' → ', e.emp_name)
  FROM employees e
  JOIN manager_chain mc ON e.manager_id = mc.emp_id
)
SELECT * FROM promotion_timeline;

SELECT * FROM ranked_promotion_speed;

SELECT * FROM manager_chain;
