CREATE DATABASE ecommerce_perf_warehouse_db;
USE ecommerce_perf_warehouse_db;

CREATE TABLE oltp_orders (
    order_id INT PRIMARY KEY,
    customer_id INT,
    order_date DATE,
    status VARCHAR(50)
);

CREATE TABLE oltp_order_items (
    item_id INT PRIMARY KEY,
    order_id INT,
    product_id INT,
    quantity INT,
    price DECIMAL(10,2)
);

CREATE TABLE oltp_customers (
    customer_id INT PRIMARY KEY,
    name VARCHAR(100),
    email VARCHAR(100),
    gender CHAR(1),
    birthdate DATE
);

CREATE TABLE oltp_products (
    product_id INT PRIMARY KEY,
    product_name VARCHAR(100),
    category_id INT,
    brand_id INT,
    price DECIMAL(10,2)
);

CREATE TABLE dim_date (
    date_id INT PRIMARY KEY,
    full_date DATE,
    day INT,
    month INT,
    year INT,
    quarter INT,
    week INT
);

CREATE TABLE dim_customer (
    customer_id INT PRIMARY KEY,
    name VARCHAR(100),
    gender CHAR(1),
    birth_year INT
);

CREATE TABLE dim_brand (
    brand_id INT PRIMARY KEY,
    brand_name VARCHAR(100)
);

CREATE TABLE dim_category (
    category_id INT PRIMARY KEY,
    category_name VARCHAR(100)
);

CREATE TABLE dim_product (
    product_id INT PRIMARY KEY,
    product_name VARCHAR(100),
    category_id INT,
    brand_id INT,
    price DECIMAL(10,2),
    FOREIGN KEY (category_id) REFERENCES dim_category(category_id),
    FOREIGN KEY (brand_id) REFERENCES dim_brand(brand_id)
);

CREATE TABLE fact_orders (
    fact_id INT PRIMARY KEY AUTO_INCREMENT,
    date_id INT,
    customer_id INT,
    product_id INT,
    quantity INT,
    total_price DECIMAL(10,2),
    FOREIGN KEY (date_id) REFERENCES dim_date(date_id),
    FOREIGN KEY (customer_id) REFERENCES dim_customer(customer_id),
    FOREIGN KEY (product_id) REFERENCES dim_product(product_id)
);

INSERT INTO dim_customer (customer_id, name, gender, birth_year)
SELECT customer_id, name, gender, YEAR(birthdate) FROM oltp_customers;

INSERT INTO dim_product (product_id, product_name, category_id, brand_id, price)
SELECT product_id, product_name, category_id, brand_id, price FROM oltp_products;

INSERT INTO fact_orders (date_id, customer_id, product_id, quantity, total_price)
SELECT 
    d.date_id,
    o.customer_id,
    i.product_id,
    i.quantity,
    i.quantity * i.price
FROM oltp_orders o
JOIN oltp_order_items i ON o.order_id = i.order_id
JOIN dim_date d ON o.order_date = d.full_date;

SELECT p.product_name, SUM(f.quantity) AS total_sold
FROM fact_orders f
JOIN dim_product p ON f.product_id = p.product_id
GROUP BY p.product_name
ORDER BY total_sold DESC;

SELECT d.month, d.year, SUM(f.total_price) AS revenue
FROM fact_orders f
JOIN dim_date d ON f.date_id = d.date_id
GROUP BY d.year, d.month
ORDER BY d.year, d.month;

SELECT d.year, d.quarter, SUM(f.total_price) AS quarterly_revenue
FROM fact_orders f
JOIN dim_date d ON f.date_id = d.date_id
GROUP BY d.year, d.quarter;

SELECT c.category_name, SUM(f.total_price) AS category_sales
FROM fact_orders f
JOIN dim_product p ON f.product_id = p.product_id
JOIN dim_category c ON p.category_id = c.category_id
GROUP BY c.category_name;

SELECT b.brand_name, SUM(f.total_price) AS brand_sales
FROM fact_orders f
JOIN dim_product p ON f.product_id = p.product_id
JOIN dim_brand b ON p.brand_id = b.brand_id
GROUP BY b.brand_name;
