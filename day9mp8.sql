CREATE DATABASE cinema_dw;
USE cinema_dw;

CREATE TABLE oltp_customers (
    customer_id INT PRIMARY KEY,
    name VARCHAR(100),
    email VARCHAR(100),
    dob DATE
);

CREATE TABLE oltp_theaters (
    theater_id INT PRIMARY KEY,
    theater_name VARCHAR(100),
    city VARCHAR(100),
    capacity INT
);

CREATE TABLE oltp_shows (
    show_id INT PRIMARY KEY,
    movie_title VARCHAR(100),
    genre VARCHAR(50),
    theater_id INT,
    show_time TIMESTAMP,
    price_usd DECIMAL(6,2)
);

CREATE TABLE oltp_bookings (
    booking_id INT PRIMARY KEY,
    customer_id INT,
    show_id INT,
    tickets INT,
    booking_time TIMESTAMP
);

CREATE TABLE dim_customer (
    customer_id INT PRIMARY KEY,
    name VARCHAR(100),
    birth_year INT
);

CREATE TABLE dim_time (
    time_id INT PRIMARY KEY AUTO_INCREMENT,
    date DATE,
    day INT,
    month INT,
    year INT,
    quarter INT
);

CREATE TABLE dim_movie (
    movie_id INT PRIMARY KEY AUTO_INCREMENT,
    movie_title VARCHAR(100),
    genre VARCHAR(50)
);

CREATE TABLE fact_bookings (
    fact_id INT PRIMARY KEY AUTO_INCREMENT,
    show_id INT,
    movie_id INT,
    customer_id INT,
    time_id INT,
    tickets INT,
    revenue_usd DECIMAL(10,2)
);

INSERT INTO dim_customer (customer_id, name, birth_year)
SELECT customer_id, name, YEAR(dob)
FROM oltp_customers;

INSERT INTO dim_time (date, day, month, year, quarter)
SELECT DISTINCT DATE(booking_time),
    EXTRACT(DAY FROM booking_time),
    EXTRACT(MONTH FROM booking_time),
    EXTRACT(YEAR FROM booking_time),
    EXTRACT(QUARTER FROM booking_time)
FROM oltp_bookings;

INSERT INTO dim_movie (movie_title, genre)
SELECT DISTINCT movie_title, genre
FROM oltp_shows;

INSERT INTO fact_bookings (
    show_id, movie_id, customer_id, time_id, tickets, revenue_usd
)
SELECT 
    b.show_id,
    dm.movie_id,
    b.customer_id,
    dt.time_id,
    b.tickets,
    b.tickets * s.price_usd
FROM oltp_bookings b
JOIN oltp_shows s ON b.show_id = s.show_id
JOIN dim_movie dm ON s.movie_title = dm.movie_title AND s.genre = dm.genre
JOIN dim_time dt ON DATE(b.booking_time) = dt.date;

SELECT dm.movie_title,
       SUM(fb.tickets) AS total_tickets,
       COUNT(DISTINCT fb.show_id) AS total_shows,
       ROUND(100.0 * SUM(fb.tickets) / (COUNT(DISTINCT fb.show_id) * t.capacity), 2) AS occupancy_rate
FROM fact_bookings fb
JOIN dim_movie dm ON fb.movie_id = dm.movie_id
JOIN oltp_shows s ON fb.show_id = s.show_id
JOIN oltp_theaters t ON s.theater_id = t.theater_id
GROUP BY dm.movie_title, t.capacity
ORDER BY occupancy_rate DESC;

SELECT genre,
       SUM(tickets) AS total_tickets_sold,
       ROUND(SUM(revenue_usd), 2) AS total_revenue
FROM fact_bookings fb
JOIN dim_movie dm ON fb.movie_id = dm.movie_id
GROUP BY genre
ORDER BY total_tickets_sold DESC;

SELECT dt.year, dt.quarter, dm.genre,
       SUM(fb.tickets) AS tickets_sold
FROM fact_bookings fb
JOIN dim_time dt ON fb.time_id = dt.time_id
JOIN dim_movie dm ON fb.movie_id = dm.movie_id
GROUP BY dt.year, dt.quarter, dm.genre
ORDER BY dt.year, dt.quarter, tickets_sold DESC;
