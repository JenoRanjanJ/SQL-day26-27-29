CREATE DATABASE bank_loan_dw;
USE bank_loan_dw;

CREATE TABLE oltp_customers (
    customer_id INT PRIMARY KEY,
    name VARCHAR(100),
    email VARCHAR(100),
    dob DATE
);

CREATE TABLE oltp_branches (
    branch_id INT PRIMARY KEY,
    branch_name VARCHAR(100),
    city VARCHAR(100)
);

CREATE TABLE oltp_loans (
    loan_id INT PRIMARY KEY,
    customer_id INT,
    branch_id INT,
    loan_type VARCHAR(50),
    amount DECIMAL(12,2),
    start_date DATE,
    end_date DATE,
    status VARCHAR(20)
);

CREATE TABLE oltp_payments (
    payment_id INT PRIMARY KEY,
    loan_id INT,
    payment_date DATE,
    amount_paid DECIMAL(12,2)
);

CREATE TABLE dim_customer (
    customer_id INT PRIMARY KEY,
    name VARCHAR(100),
    email VARCHAR(100),
    birth_year INT
);

CREATE TABLE dim_branch (
    branch_id INT PRIMARY KEY,
    branch_name VARCHAR(100),
    city VARCHAR(100)
);

CREATE TABLE dim_loan_type (
    loan_type_id INT PRIMARY KEY AUTO_INCREMENT,
    loan_type VARCHAR(50)
);

CREATE TABLE dim_time (
    time_id INT PRIMARY KEY AUTO_INCREMENT,
    date DATE,
    day INT,
    month INT,
    year INT,
    quarter INT
);

CREATE TABLE fact_loans (
    fact_id INT PRIMARY KEY AUTO_INCREMENT,
    loan_id INT,
    customer_id INT,
    branch_id INT,
    loan_type_id INT,
    time_id INT,
    original_amount DECIMAL(12,2),
    total_paid DECIMAL(12,2),
    loan_status VARCHAR(20),
    is_defaulted BOOLEAN
);

INSERT INTO dim_customer (customer_id, name, email, birth_year)
SELECT customer_id, name, email, YEAR(dob) FROM oltp_customers;

INSERT INTO dim_branch (branch_id, branch_name, city)
SELECT * FROM oltp_branches;

INSERT INTO dim_loan_type (loan_type)
SELECT DISTINCT loan_type FROM oltp_loans;

INSERT INTO dim_time (date, day, month, year, quarter)
SELECT DISTINCT payment_date,
       EXTRACT(DAY FROM payment_date),
       EXTRACT(MONTH FROM payment_date),
       EXTRACT(YEAR FROM payment_date),
       EXTRACT(QUARTER FROM payment_date)
FROM oltp_payments;

INSERT INTO fact_loans (
    loan_id, customer_id, branch_id, loan_type_id, time_id,
    original_amount, total_paid, loan_status, is_defaulted
)
SELECT 
    l.loan_id,
    l.customer_id,
    l.branch_id,
    dlt.loan_type_id,
    dt.time_id,
    l.amount,
    COALESCE(SUM(p.amount_paid), 0),
    l.status,
    CASE WHEN l.status = 'default' THEN TRUE ELSE FALSE END
FROM oltp_loans l
JOIN dim_loan_type dlt ON l.loan_type = dlt.loan_type
LEFT JOIN oltp_payments p ON l.loan_id = p.loan_id
LEFT JOIN dim_time dt ON p.payment_date = dt.date
GROUP BY l.loan_id, l.customer_id, l.branch_id, dlt.loan_type_id, dt.time_id, l.amount, l.status;

SELECT b.branch_name, COUNT(*) AS total_loans,
       SUM(CASE WHEN f.is_defaulted = TRUE THEN 1 ELSE 0 END) AS defaulted_loans,
       ROUND(100.0 * SUM(CASE WHEN f.is_defaulted = TRUE THEN 1 ELSE 0 END) / COUNT(*), 2) AS default_rate
FROM fact_loans f
JOIN dim_branch b ON f.branch_id = b.branch_id
GROUP BY b.branch_name
ORDER BY default_rate DESC;

SELECT dlt.loan_type, COUNT(*) AS total_loans,
       ROUND(SUM(f.total_paid), 2) AS total_repayment,
       ROUND(AVG(f.original_amount), 2) AS avg_loan_amount
FROM fact_loans f
JOIN dim_loan_type dlt ON f.loan_type_id = dlt.loan_type_id
GROUP BY dlt.loan_type
ORDER BY total_repayment DESC;

SELECT dt.year, dt.quarter, dlt.loan_type,
       ROUND(SUM(f.total_paid), 2) AS repayment_amount
FROM fact_loans f
JOIN dim_loan_type dlt ON f.loan_type_id = dlt.loan_type_id
JOIN dim_time dt ON f.time_id = dt.time_id
GROUP BY dt.year, dt.quarter, dlt.loan_type
ORDER BY dt.year, dt.quarter;
