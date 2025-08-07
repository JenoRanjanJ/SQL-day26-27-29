CREATE DATABASE retail_sales_system_db;
USE retail_sales_system_db;

CREATE TABLE oltp_sales_log (
    log_id INT PRIMARY KEY AUTO_INCREMENT,
    purchase_date DATE,
    store_name VARCHAR(100),
    product_name VARCHAR(100),
    customer_name VARCHAR(100),
    quantity INT,
    amount DECIMAL(10,2)
);

CREATE TABLE dim_time (
    time_id INT PRIMARY KEY,
    date DATE,
    day INT,
    month INT,
    quarter INT,
    year INT
);

CREATE TABLE dim_store (
    store_id INT PRIMARY KEY,
    store_name VARCHAR(100),
    city VARCHAR(100),
    state VARCHAR(100),
    region VARCHAR(100)
);

CREATE TABLE dim_product (
    product_id INT PRIMARY KEY,
    product_name VARCHAR(100),
    category VARCHAR(100),
    brand VARCHAR(100),
    price DECIMAL(10,2)
);

CREATE TABLE dim_customer (
    customer_id INT PRIMARY KEY,
    customer_name VARCHAR(100),
    gender CHAR(1),
    age INT,
    membership_level VARCHAR(50)
);

CREATE TABLE fact_sales (
    sales_id INT PRIMARY KEY,
    time_id INT,
    store_id INT,
    product_id INT,
    customer_id INT,
    quantity INT,
    total_amount DECIMAL(10,2),
    FOREIGN KEY (time_id) REFERENCES dim_time(time_id),
    FOREIGN KEY (store_id) REFERENCES dim_store(store_id),
    FOREIGN KEY (product_id) REFERENCES dim_product(product_id),
    FOREIGN KEY (customer_id) REFERENCES dim_customer(customer_id)
);

INSERT INTO fact_sales (sales_id, time_id, store_id, product_id, customer_id, quantity, total_amount)
SELECT 
    ROW_NUMBER() OVER (), 
    t.time_id, s.store_id, p.product_id, c.customer_id, 
    o.quantity, o.amount
FROM oltp_sales_log o
JOIN dim_time t ON o.purchase_date = t.date
JOIN dim_store s ON o.store_name = s.store_name
JOIN dim_product p ON o.product_name = p.product_name
JOIN dim_customer c ON o.customer_name = c.customer_name
WHERE o.purchase_date = CURRENT_DATE;

SELECT t.date, SUM(fs.total_amount) AS daily_sales
FROM fact_sales fs
JOIN dim_time t ON fs.time_id = t.time_id
GROUP BY t.date;

SELECT t.month, t.year, SUM(fs.total_amount) AS monthly_sales
FROM fact_sales fs
JOIN dim_time t ON fs.time_id = t.time_id
GROUP BY t.year, t.month;

SELECT t.quarter, t.year, SUM(fs.total_amount) AS quarterly_sales
FROM fact_sales fs
JOIN dim_time t ON fs.time_id = t.time_id
GROUP BY t.year, t.quarter;

CREATE TABLE dim_region (
    region_id INT PRIMARY KEY,
    region_name VARCHAR(100)
);

ALTER TABLE dim_store ADD COLUMN region_id INT;
UPDATE dim_store SET region_id = 1;
ALTER TABLE dim_store DROP COLUMN region;
ALTER TABLE dim_store ADD FOREIGN KEY (region_id) REFERENCES dim_region(region_id);

SELECT s.region_id, SUM(f.total_amount)
FROM fact_sales f
JOIN dim_store s ON f.store_id = s.store_id
GROUP BY s.region_id;

SELECT r.region_name, SUM(f.total_amount)
FROM fact_sales f
JOIN dim_store s ON f.store_id = s.store_id
JOIN dim_region r ON s.region_id = r.region_id
GROUP BY r.region_name;
