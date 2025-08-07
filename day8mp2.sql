CREATE DATABASE sales_region_db;
USE sales_region_db;

CREATE TABLE locations (
    location_id INT PRIMARY KEY,
    location_name VARCHAR(100),
    parent_id INT
);

CREATE TABLE sales (
    sale_id INT PRIMARY KEY,
    location_id INT,
    sale_amount DECIMAL(10,2),
    sale_date DATE,
    FOREIGN KEY (location_id) REFERENCES locations(location_id)
);

INSERT INTO locations VALUES
(1, 'Country', NULL),
(2, 'North Region', 1),
(3, 'South Region', 1),
(4, 'North State A', 2),
(5, 'North State B', 2),
(6, 'South State A', 3),
(7, 'City X', 4),
(8, 'City Y', 4),
(9, 'City Z', 6);

INSERT INTO sales VALUES
(101, 7, 1000, '2025-07-01'),
(102, 7, 1200, '2025-07-08'),
(103, 8, 800, '2025-07-09'),
(104, 9, 1500, '2025-07-01'),
(105, 9, 1600, '2025-07-10'),
(106, 5, 2000, '2025-07-02'),
(107, 5, 2500, '2025-07-09');

WITH RECURSIVE location_hierarchy AS (
    SELECT location_id, location_name, parent_id, location_name AS full_path, location_id AS base_id
    FROM locations
    WHERE parent_id IS NULL
    UNION ALL
    SELECT l.location_id, l.location_name, l.parent_id,
           CONCAT(h.full_path, ' > ', l.location_name),
           h.base_id
    FROM locations l
    JOIN location_hierarchy h ON l.parent_id = h.location_id
),
weekly_sales AS (
    SELECT l.base_id, lh.full_path, YEAR(s.sale_date) AS sale_year, WEEK(s.sale_date) AS sale_week,
           SUM(s.sale_amount) AS weekly_total
    FROM sales s
    JOIN location_hierarchy lh ON s.location_id = lh.location_id
    JOIN locations l ON lh.base_id = l.location_id
    GROUP BY l.base_id, lh.full_path, YEAR(s.sale_date), WEEK(s.sale_date)
),
monthly_sales AS (
    SELECT l.base_id, lh.full_path, YEAR(s.sale_date) AS sale_year, MONTH(s.sale_date) AS sale_month,
           SUM(s.sale_amount) AS monthly_total
    FROM sales s
    JOIN location_hierarchy lh ON s.location_id = lh.location_id
    JOIN locations l ON lh.base_id = l.location_id
    GROUP BY l.base_id, lh.full_path, YEAR(s.sale_date), MONTH(s.sale_date)
),
region_rankings AS (
    SELECT full_path, SUM(sale_amount) AS total_sales,
           RANK() OVER (ORDER BY SUM(sale_amount) DESC) AS sales_rank,
           DENSE_RANK() OVER (ORDER BY SUM(sale_amount) DESC) AS dense_sales_rank
    FROM sales s
    JOIN location_hierarchy lh ON s.location_id = lh.location_id
    GROUP BY full_path
),
weekly_comparison AS (
    SELECT base_id, full_path, sale_week, weekly_total,
           LAG(weekly_total) OVER (PARTITION BY base_id ORDER BY sale_week) AS last_week_total,
           CASE 
               WHEN weekly_total > LAG(weekly_total) OVER (PARTITION BY base_id ORDER BY sale_week) THEN 'UP'
               WHEN weekly_total < LAG(weekly_total) OVER (PARTITION BY base_id ORDER BY sale_week) THEN 'DOWN'
               ELSE 'SAME'
           END AS trend
    FROM weekly_sales
),
top_performers AS (
    SELECT base_id, full_path, sale_week, weekly_total,
           RANK() OVER (PARTITION BY sale_week ORDER BY weekly_total DESC) AS weekly_rank,
           CASE WHEN RANK() OVER (PARTITION BY sale_week ORDER BY weekly_total DESC) = 1 THEN 'TOP' ELSE 'NORMAL' END AS flag
    FROM weekly_sales
)

SELECT * FROM location_hierarchy;
SELECT * FROM weekly_sales;
SELECT * FROM monthly_sales;
SELECT * FROM region_rankings;
SELECT * FROM weekly_comparison;
SELECT * FROM top_performers;
