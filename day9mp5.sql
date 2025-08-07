CREATE DATABASE food_delivery_reporting_db;
USE food_delivery_reporting_db;

CREATE TABLE oltp_customers (
    customer_id INT PRIMARY KEY,
    name VARCHAR(100),
    phone VARCHAR(20),
    email VARCHAR(100),
    city VARCHAR(50),
    region VARCHAR(50)
);

CREATE TABLE oltp_locations (
    location_id INT PRIMARY KEY AUTO_INCREMENT,
    city VARCHAR(50),
    region VARCHAR(50)
);

CREATE TABLE oltp_restaurants (
    restaurant_id INT PRIMARY KEY,
    name VARCHAR(100),
    category VARCHAR(50),
    location_id INT
);

CREATE TABLE oltp_drivers (
    driver_id INT PRIMARY KEY,
    name VARCHAR(100),
    phone VARCHAR(20)
);

CREATE TABLE oltp_orders (
    order_id INT PRIMARY KEY,
    customer_id INT,
    restaurant_id INT,
    driver_id INT,
    order_time DATETIME,
    delivery_time DATETIME,
    total_amount DECIMAL(10,2),
    delivery_fee DECIMAL(5,2)
);

CREATE TABLE dim_customer (
    customer_id INT PRIMARY KEY,
    name VARCHAR(100),
    email VARCHAR(100),
    location_id INT
);

CREATE TABLE dim_location (
    location_id INT PRIMARY KEY,
    city VARCHAR(50),
    region VARCHAR(50)
);

CREATE TABLE dim_restaurant (
    restaurant_id INT PRIMARY KEY,
    name VARCHAR(100),
    category VARCHAR(50),
    location_id INT
);

CREATE TABLE dim_driver (
    driver_id INT PRIMARY KEY,
    name VARCHAR(100)
);

CREATE TABLE dim_time (
    time_id INT PRIMARY KEY AUTO_INCREMENT,
    full_time DATETIME,
    hour INT,
    day INT,
    month INT,
    year INT
);

CREATE TABLE fact_orders (
    fact_id INT PRIMARY KEY AUTO_INCREMENT,
    order_id INT,
    customer_id INT,
    restaurant_id INT,
    driver_id INT,
    time_id INT,
    delivery_duration INT,
    total_amount DECIMAL(10,2),
    delivery_fee DECIMAL(5,2)
);

INSERT INTO dim_location (city, region)
SELECT DISTINCT city, region FROM oltp_customers;

INSERT INTO dim_customer (customer_id, name, email, location_id)
SELECT c.customer_id, c.name, c.email, l.location_id
FROM oltp_customers c
JOIN dim_location l ON c.city = l.city AND c.region = l.region;

INSERT INTO dim_restaurant (restaurant_id, name, category, location_id)
SELECT r.restaurant_id, r.name, r.category, r.location_id
FROM oltp_restaurants r;

INSERT INTO dim_driver (driver_id, name)
SELECT driver_id, name FROM oltp_drivers;

INSERT INTO dim_time (full_time, hour, day, month, year)
SELECT DISTINCT order_time,
       HOUR(order_time),
       DAY(order_time),
       MONTH(order_time),
       YEAR(order_time)
FROM oltp_orders;

INSERT INTO fact_orders (
    order_id, customer_id, restaurant_id, driver_id, time_id,
    delivery_duration, total_amount, delivery_fee)
SELECT 
    o.order_id,
    o.customer_id,
    o.restaurant_id,
    o.driver_id,
    dt.time_id,
    TIMESTAMPDIFF(MINUTE, o.order_time, o.delivery_time),
    o.total_amount,
    o.delivery_fee
FROM oltp_orders o
JOIN dim_time dt ON o.order_time = dt.full_time;

SELECT l.region, AVG(f.delivery_duration) AS avg_delivery_time
FROM fact_orders f
JOIN dim_customer c ON f.customer_id = c.customer_id
JOIN dim_location l ON c.location_id = l.location_id
GROUP BY l.region
ORDER BY avg_delivery_time;

SELECT r.category, COUNT(*) AS total_orders
FROM fact_orders f
JOIN dim_restaurant r ON f.restaurant_id = r.restaurant_id
GROUP BY r.category
ORDER BY total_orders DESC;

SELECT l.city, COUNT(*) AS order_count, AVG(f.delivery_duration) AS avg_delivery_time
FROM fact_orders f
JOIN dim_customer c ON f.customer_id = c.customer_id
JOIN dim_location l ON c.location_id = l.location_id
GROUP BY l.city
ORDER BY order_count DESC;

SELECT r.name AS vendor, COUNT(*) AS total_orders, AVG(f.total_amount) AS avg_order_value
FROM fact_orders f
JOIN dim_restaurant r ON f.restaurant_id = r.restaurant_id
GROUP BY r.name
ORDER BY total_orders DESC;
