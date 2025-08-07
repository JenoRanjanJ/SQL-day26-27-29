CREATE DATABASE ecommerce_product_db;
USE ecommerce_product_db;

CREATE TABLE products (
    product_id INT PRIMARY KEY,
    product_name VARCHAR(100)
);

CREATE TABLE sales (
    sale_id INT PRIMARY KEY,
    product_id INT,
    sale_date DATE,
    quantity INT,
    FOREIGN KEY (product_id) REFERENCES products(product_id)
);

INSERT INTO products VALUES
(1, 'Phone'),
(2, 'Laptop'),
(3, 'Headphones'),
(4, 'Smartwatch'),
(5, 'Tablet');

INSERT INTO sales VALUES
(101, 1, '2025-07-01', 50),
(102, 2, '2025-07-01', 30),
(103, 3, '2025-07-01', 40),
(104, 1, '2025-07-08', 45),
(105, 2, '2025-07-08', 35),
(106, 3, '2025-07-08', 55),
(107, 4, '2025-07-08', 60),
(108, 5, '2025-07-08', 20),
(109, 1, '2025-07-15', 70),
(110, 2, '2025-07-15', 50),
(111, 3, '2025-07-15', 40),
(112, 4, '2025-07-15', 80),
(113, 5, '2025-07-15', 25);

WITH weekly_sales AS (
    SELECT 
        product_id,
        WEEK(sale_date) AS sale_week,
        YEAR(sale_date) AS sale_year,
        SUM(quantity) AS total_quantity
    FROM sales
    GROUP BY product_id, WEEK(sale_date), YEAR(sale_date)
),
weekly_rankings AS (
    SELECT 
        ws.*,
        RANK() OVER (PARTITION BY sale_year, sale_week ORDER BY total_quantity DESC) AS weekly_rank,
        DENSE_RANK() OVER (PARTITION BY sale_year, sale_week ORDER BY total_quantity DESC) AS weekly_dense_rank
    FROM weekly_sales ws
),
rank_movement AS (
    SELECT 
        product_id,
        sale_week,
        sale_year,
        weekly_rank,
        LAG(weekly_rank) OVER (PARTITION BY product_id ORDER BY sale_year, sale_week) AS previous_rank,
        weekly_rank - LAG(weekly_rank) OVER (PARTITION BY product_id ORDER BY sale_year, sale_week) AS rank_change
    FROM weekly_rankings
),
monthly_sales AS (
    SELECT 
        product_id,
        MONTH(sale_date) AS sale_month,
        YEAR(sale_date) AS sale_year,
        SUM(quantity) AS total_quantity
    FROM sales
    GROUP BY product_id, MONTH(sale_date), YEAR(sale_date)
),
monthly_rankings AS (
    SELECT 
        ms.*,
        RANK() OVER (PARTITION BY sale_year, sale_month ORDER BY total_quantity DESC) AS monthly_rank
    FROM monthly_sales ms
)

SELECT * FROM weekly_rankings;
SELECT * FROM rank_movement;
SELECT * FROM monthly_rankings;
