CREATE DATABASE airline_insights_db;
USE airline_insights_db;

CREATE TABLE oltp_customers (
    customer_id INT PRIMARY KEY,
    name VARCHAR(100),
    email VARCHAR(100),
    phone VARCHAR(20)
);

CREATE TABLE oltp_flights (
    flight_id INT PRIMARY KEY,
    flight_number VARCHAR(10),
    carrier VARCHAR(50),
    aircraft_id INT,
    origin VARCHAR(3),
    destination VARCHAR(3),
    scheduled_departure DATETIME,
    actual_departure DATETIME,
    scheduled_arrival DATETIME,
    actual_arrival DATETIME
);

CREATE TABLE oltp_bookings (
    booking_id INT PRIMARY KEY,
    customer_id INT,
    flight_id INT,
    booking_time DATETIME,
    checkin_time DATETIME
);

CREATE TABLE dim_customer (
    customer_id INT PRIMARY KEY,
    name VARCHAR(100),
    email VARCHAR(100)
);

CREATE TABLE dim_aircraft (
    aircraft_id INT PRIMARY KEY,
    model VARCHAR(50),
    capacity INT
);

CREATE TABLE dim_route (
    route_id INT PRIMARY KEY AUTO_INCREMENT,
    origin VARCHAR(3),
    destination VARCHAR(3)
);

CREATE TABLE dim_time (
    time_id INT PRIMARY KEY AUTO_INCREMENT,
    full_time DATETIME,
    day INT,
    month INT,
    year INT,
    hour INT
);

CREATE TABLE fact_flights (
    fact_id INT PRIMARY KEY AUTO_INCREMENT,
    flight_id INT,
    route_id INT,
    aircraft_id INT,
    time_id INT,
    carrier VARCHAR(50),
    flight_duration INT,
    departure_delay INT,
    arrival_delay INT
);

INSERT INTO dim_customer (customer_id, name, email)
SELECT customer_id, name, email FROM oltp_customers;

INSERT INTO dim_aircraft (aircraft_id, model, capacity)
SELECT DISTINCT aircraft_id, CONCAT('Model_', aircraft_id), 200 FROM oltp_flights;

INSERT INTO dim_route (origin, destination)
SELECT DISTINCT origin, destination FROM oltp_flights;

INSERT INTO dim_time (full_time, day, month, year, hour)
SELECT DISTINCT scheduled_departure,
       DAY(scheduled_departure),
       MONTH(scheduled_departure),
       YEAR(scheduled_departure),
       HOUR(scheduled_departure)
FROM oltp_flights;

INSERT INTO fact_flights (
    flight_id, route_id, aircraft_id, time_id, carrier,
    flight_duration, departure_delay, arrival_delay)
SELECT 
    f.flight_id,
    r.route_id,
    f.aircraft_id,
    t.time_id,
    f.carrier,
    TIMESTAMPDIFF(MINUTE, f.actual_departure, f.actual_arrival),
    TIMESTAMPDIFF(MINUTE, f.scheduled_departure, f.actual_departure),
    TIMESTAMPDIFF(MINUTE, f.scheduled_arrival, f.actual_arrival)
FROM oltp_flights f
JOIN dim_route r ON f.origin = r.origin AND f.destination = r.destination
JOIN dim_time t ON f.scheduled_departure = t.full_time;

SELECT r.origin, r.destination, AVG(f.arrival_delay) AS avg_arrival_delay
FROM fact_flights f
JOIN dim_route r ON f.route_id = r.route_id
GROUP BY r.origin, r.destination
ORDER BY avg_arrival_delay DESC;

SELECT carrier, AVG(departure_delay) AS avg_departure_delay
FROM fact_flights
GROUP BY carrier
ORDER BY avg_departure_delay ASC;

SELECT carrier, COUNT(*) AS total_flights, AVG(flight_duration) AS avg_flight_duration
FROM fact_flights
GROUP BY carrier
ORDER BY total_flights DESC;
