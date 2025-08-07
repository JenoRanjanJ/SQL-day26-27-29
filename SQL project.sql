
DROP DATABASE ecommerce_db;
CREATE DATABASE ecommerce_db;
USE ecommerce_db;


CREATE TABLE customers (
    customer_id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100),
    email VARCHAR(100),
    phone_number VARCHAR(15),
    address TEXT,
    registration_date DATE
);

CREATE TABLE products (
    product_id INT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100),
    category VARCHAR(100),
    price DECIMAL(10,2),
    stock_quantity INT
);

CREATE TABLE orders (
    order_id INT AUTO_INCREMENT PRIMARY KEY,
    customer_id INT,
    order_date DATE,
    total_amount DECIMAL(10,2),
    order_status VARCHAR(50),
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id)
);

CREATE TABLE order_details (
    order_detail_id INT AUTO_INCREMENT PRIMARY KEY,
    order_id INT,
    product_id INT,
    quantity INT,
    subtotal_price DECIMAL(10,2),
    FOREIGN KEY (order_id) REFERENCES orders(order_id),
    FOREIGN KEY (product_id) REFERENCES products(product_id)
);

CREATE TABLE payments (
    payment_id INT AUTO_INCREMENT PRIMARY KEY,
    order_id INT,
    payment_date DATE,
    amount_paid DECIMAL(10,2),
    payment_method VARCHAR(50),
    FOREIGN KEY (order_id) REFERENCES orders(order_id)
);

CREATE TABLE shipments (
    shipment_id INT AUTO_INCREMENT PRIMARY KEY,
    order_id INT,
    shipment_date DATE,
    delivery_status VARCHAR(50),
    shipping_address TEXT,
    FOREIGN KEY (order_id) REFERENCES orders(order_id)
);

INSERT INTO customers (name, email, phone_number, address, registration_date) VALUES
('John Doe', 'john@example.com', '9876543210', '123 Main St, NY', '2023-01-10'),
('Jane Smith', 'jane@example.com', '9876504321', '456 Maple St, LA', '2023-02-15'),
('Michael Brown', 'michael@example.com', '9876512345', '789 Oak St, TX', '2023-03-20'),
('Emily Davis', 'emily@example.com', '9876523456', '101 Pine St, FL', '2023-04-05'),
('David Johnson', 'david@example.com', '9876534567', '202 Elm St, IL', '2023-05-10');

INSERT INTO products (name, category, price, stock_quantity) VALUES
('Laptop', 'Electronics', 1200.00, 50),
('Smartphone', 'Electronics', 800.00, 100),
('Headphones', 'Accessories', 150.00, 200),
('Tablet', 'Electronics', 600.00, 75),
('Keyboard', 'Accessories', 50.00, 300);

INSERT INTO orders (customer_id, order_date, total_amount, order_status) VALUES
(1, '2023-06-01', 2000.00, 'Confirmed'),
(2, '2023-06-03', 800.00, 'Shipped'),
(3, '2023-06-05', 950.00, 'Delivered'),
(4, '2023-06-07', 1200.00, 'Confirmed'),
(5, '2023-06-10', 150.00, 'Delivered');

INSERT INTO order_details (order_id, product_id, quantity, subtotal_price) VALUES
(1, 1, 1, 1200.00),
(1, 2, 1, 800.00),
(2, 2, 1, 800.00),
(3, 3, 2, 300.00),
(4, 1, 1, 1200.00);

INSERT INTO payments (order_id, payment_date, amount_paid, payment_method) VALUES
(1, '2023-06-01', 2000.00, 'Credit Card'),
(2, '2023-06-03', 800.00, 'PayPal'),
(3, '2023-06-05', 950.00, 'Debit Card'),
(4, '2023-06-07', 1200.00, 'UPI'),
(5, '2023-06-10', 150.00, 'Cash on Delivery');

INSERT INTO shipments (order_id, shipment_date, delivery_status, shipping_address) VALUES
(1, '2023-06-02', 'In Transit', '123 Main St, NY'),
(2, '2023-06-04', 'Delivered', '456 Maple St, LA'),
(3, '2023-06-06', 'Delivered', '789 Oak St, TX'),
(4, '2023-06-08', 'In Transit', '101 Pine St, FL'),
(5, '2023-06-11', 'Delivered', '202 Elm St, IL');

SELECT c.name, o.order_id, o.order_date, o.total_amount, o.order_status
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
ORDER BY o.order_date DESC;

SELECT p.name, SUM(od.quantity) AS total_sold
FROM order_details od
JOIN products p ON od.product_id = p.product_id
GROUP BY p.name
ORDER BY total_sold DESC;

SELECT
    EXTRACT(YEAR FROM order_date) AS year,
    EXTRACT(MONTH FROM order_date) AS month,
    SUM(total_amount) AS monthly_sales,
    RANK() OVER (ORDER BY SUM(total_amount) DESC) AS sales_rank
FROM orders
GROUP BY year, month
ORDER BY year DESC, month DESC;

SELECT c.name, COUNT(o.order_id) AS total_orders
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
GROUP BY c.name
ORDER BY total_orders DESC;

CREATE INDEX idx_customer_id ON orders(customer_id);
CREATE INDEX idx_product_id ON order_details(product_id);

