CREATE DATABASE customer_order_db;
USE customer_order_db;

CREATE TABLE customers (
    customer_id INT PRIMARY KEY,
    customer_name VARCHAR(100)
);

CREATE TABLE order_states (
    state_id INT PRIMARY KEY,
    state_name VARCHAR(100),
    parent_id INT
);

CREATE TABLE orders (
    order_id INT PRIMARY KEY,
    customer_id INT,
    state_id INT,
    event_time DATETIME,
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id),
    FOREIGN KEY (state_id) REFERENCES order_states(state_id)
);

INSERT INTO customers VALUES
(1, 'Alice'),
(2, 'Bob'),
(3, 'Charlie');

INSERT INTO order_states VALUES
(1, 'Order Placed', NULL),
(2, 'Processed', 1),
(3, 'Shipped', 2),
(4, 'Delivered', 3),
(5, 'Returned', 4);

INSERT INTO orders VALUES
(101, 1, 1, '2025-07-01 10:00:00'),
(102, 1, 2, '2025-07-01 12:00:00'),
(103, 1, 3, '2025-07-02 09:00:00'),
(104, 1, 4, '2025-07-03 11:00:00'),
(105, 2, 1, '2025-07-01 09:30:00'),
(106, 2, 2, '2025-07-01 13:00:00'),
(107, 2, 3, '2025-07-02 14:00:00'),
(108, 2, 4, '2025-07-04 10:30:00'),
(109, 2, 5, '2025-07-05 12:00:00'),
(110, 3, 1, '2025-07-03 08:00:00'),
(111, 3, 2, '2025-07-03 10:00:00');

WITH RECURSIVE state_hierarchy AS (
    SELECT state_id, state_name, parent_id, state_name AS full_path
    FROM order_states
    WHERE parent_id IS NULL
    UNION ALL
    SELECT o.state_id, o.state_name, o.parent_id,
           CONCAT(h.full_path, ' → ', o.state_name)
    FROM order_states o
    JOIN state_hierarchy h ON o.parent_id = h.state_id
),
customer_journey AS (
    SELECT o.order_id, o.customer_id, c.customer_name, o.state_id, s.state_name, o.event_time,
           ROW_NUMBER() OVER (PARTITION BY o.customer_id ORDER BY o.event_time) AS step_number,
           LAG(o.event_time) OVER (PARTITION BY o.customer_id ORDER BY o.event_time) AS previous_event_time,
           TIMESTAMPDIFF(HOUR, LAG(o.event_time) OVER (PARTITION BY o.customer_id ORDER BY o.event_time), o.event_time) AS hours_between_steps
    FROM orders o
    JOIN customers c ON o.customer_id = c.customer_id
    JOIN order_states s ON o.state_id = s.state_id
),
order_frequency AS (
    SELECT customer_id, COUNT(*) AS total_orders,
           RANK() OVER (ORDER BY COUNT(*) DESC) AS order_rank
    FROM orders
    GROUP BY customer_id
)

SELECT * FROM state_hierarchy;
SELECT * FROM customer_journey;
SELECT * FROM order_frequency;
