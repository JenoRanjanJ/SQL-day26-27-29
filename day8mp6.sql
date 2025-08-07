CREATE DATABASE call_center_db;
USE call_center_db;

CREATE TABLE staff (
    staff_id INT PRIMARY KEY,
    staff_name VARCHAR(100),
    role VARCHAR(50),
    supervisor_id INT
);

CREATE TABLE interactions (
    interaction_id INT PRIMARY KEY,
    customer_id INT,
    agent_id INT,
    issue_description TEXT,
    start_time DATETIME,
    end_time DATETIME
);

CREATE TABLE escalations (
    escalation_id INT PRIMARY KEY,
    interaction_id INT,
    escalated_to_id INT,
    escalation_time DATETIME,
    FOREIGN KEY (interaction_id) REFERENCES interactions(interaction_id),
    FOREIGN KEY (escalated_to_id) REFERENCES staff(staff_id)
);

INSERT INTO staff VALUES
(1, 'Agent A', 'Agent', 2),
(2, 'Supervisor B', 'Supervisor', 3),
(3, 'Manager C', 'Manager', NULL),
(4, 'Agent D', 'Agent', 2),
(5, 'Supervisor E', 'Supervisor', 3);

INSERT INTO interactions VALUES
(101, 1001, 1, 'Login issue', '2025-07-01 09:00:00', '2025-07-01 09:45:00'),
(102, 1002, 1, 'Payment failed', '2025-07-01 10:00:00', '2025-07-01 10:50:00'),
(103, 1003, 4, 'App crash', '2025-07-02 11:30:00', '2025-07-02 12:20:00'),
(104, 1004, 1, 'Password reset', '2025-07-03 14:00:00', '2025-07-03 14:30:00');

INSERT INTO escalations VALUES
(201, 101, 2, '2025-07-01 09:20:00'),
(202, 101, 3, '2025-07-01 09:30:00'),
(203, 102, 2, '2025-07-01 10:30:00'),
(204, 103, 5, '2025-07-02 11:45:00');

WITH RECURSIVE escalation_flow AS (
    SELECT s.staff_id, s.staff_name, s.role, s.supervisor_id,
           s.staff_name AS path
    FROM staff s
    WHERE s.supervisor_id IS NULL
    UNION ALL
    SELECT s.staff_id, s.staff_name, s.role, s.supervisor_id,
           CONCAT(ef.path, ' → ', s.staff_name)
    FROM staff s
    JOIN escalation_flow ef ON s.supervisor_id = ef.staff_id
),
interaction_order AS (
    SELECT interaction_id, customer_id, agent_id,
           ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY start_time) AS interaction_rank
    FROM interactions
),
resolution_timing AS (
    SELECT interaction_id, customer_id, agent_id, start_time, end_time,
           TIMESTAMPDIFF(MINUTE, start_time, end_time) AS resolution_minutes,
           LAG(end_time) OVER (PARTITION BY agent_id ORDER BY start_time) AS previous_end,
           TIMESTAMPDIFF(MINUTE, LAG(end_time) OVER (PARTITION BY agent_id ORDER BY start_time), start_time) AS minutes_since_last
    FROM interactions
),
escalation_counts AS (
    SELECT i.agent_id, COUNT(e.escalation_id) AS escalation_count
    FROM interactions i
    JOIN escalations e ON i.interaction_id = e.interaction_id
    GROUP BY i.agent_id
),
escalation_ranks AS (
    SELECT agent_id, escalation_count,
           RANK() OVER (ORDER BY escalation_count DESC) AS escalation_rank
    FROM escalation_counts
)

SELECT * FROM escalation_flow;
SELECT * FROM interaction_order;
SELECT * FROM resolution_timing;
SELECT * FROM escalation_ranks;
