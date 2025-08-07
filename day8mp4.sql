CREATE DATABASE product_category_db;
USE product_category_db;

CREATE TABLE categories (
    category_id INT PRIMARY KEY,
    category_name VARCHAR(100),
    parent_id INT
);

CREATE TABLE products (
    product_id INT PRIMARY KEY,
    product_name VARCHAR(100),
    category_id INT,
    available BOOLEAN,
    created_at DATE,
    FOREIGN KEY (category_id) REFERENCES categories(category_id)
);

INSERT INTO categories VALUES
(1, 'Electronics', NULL),
(2, 'Computers', 1),
(3, 'Laptops', 2),
(4, 'Desktops', 2),
(5, 'Mobiles', 1),
(6, 'Fashion', NULL),
(7, 'Men', 6),
(8, 'Women', 6);

INSERT INTO products VALUES
(101, 'Gaming Laptop', 3, TRUE, '2025-07-01'),
(102, 'Office Laptop', 3, TRUE, '2025-07-05'),
(103, 'Gaming PC', 4, FALSE, '2025-06-15'),
(104, 'iPhone', 5, TRUE, '2025-07-10'),
(105, 'T-Shirt', 7, TRUE, '2025-07-03'),
(106, 'Dress', 8, FALSE, '2025-06-25'),
(107, 'Smartwatch', 5, TRUE, '2025-07-04'),
(108, 'Shoes', 7, TRUE, '2025-07-02');

WITH RECURSIVE category_tree AS (
    SELECT category_id, category_name, parent_id,
           category_name AS full_path, category_id AS root_id
    FROM categories
    WHERE parent_id IS NULL
    UNION ALL
    SELECT c.category_id, c.category_name, c.parent_id,
           CONCAT(ct.full_path, ' > ', c.category_name),
           ct.root_id
    FROM categories c
    JOIN category_tree ct ON c.parent_id = ct.category_id
),
product_counts AS (
    SELECT c.category_id, ct.full_path, COUNT(p.product_id) AS product_count
    FROM category_tree ct
    JOIN categories c ON ct.category_id = c.category_id
    LEFT JOIN products p ON c.category_id = p.category_id
    GROUP BY c.category_id, ct.full_path
),
category_ranks AS (
    SELECT full_path, product_count,
           RANK() OVER (ORDER BY product_count DESC) AS rank,
           DENSE_RANK() OVER (ORDER BY product_count DESC) AS dense_rank
    FROM product_counts
),
product_timeline AS (
    SELECT category_id, created_at,
           LAG(category_id) OVER (PARTITION BY product_id ORDER BY created_at) AS previous_category,
           LEAD(category_id) OVER (PARTITION BY product_id ORDER BY created_at) AS next_category
    FROM products
),
availability_report AS (
    SELECT c.category_id, ct.full_path,
           COUNT(CASE WHEN p.available = TRUE THEN 1 END) AS available_products,
           COUNT(CASE WHEN p.available = FALSE THEN 1 END) AS unavailable_products
    FROM category_tree ct
    JOIN categories c ON ct.category_id = c.category_id
    LEFT JOIN products p ON c.category_id = p.category_id
    GROUP BY c.category_id, ct.full_path
)

SELECT * FROM category_tree;
SELECT * FROM product_counts;
SELECT * FROM category_ranks;
SELECT * FROM product_timeline;
SELECT * FROM availability_report;
