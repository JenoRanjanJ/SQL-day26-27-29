CREATE DATABASE logistics_dw;
USE logistics_dw;

CREATE TABLE oltp_drivers (
    driver_id INT PRIMARY KEY,
    driver_name VARCHAR(100),
    license_no VARCHAR(50),
    join_date DATE
);

CREATE TABLE oltp_vehicles (
    vehicle_id INT PRIMARY KEY,
    vehicle_type VARCHAR(50),
    fuel_type VARCHAR(50),
    capacity_kg INT
);

CREATE TABLE oltp_routes (
    route_id INT PRIMARY KEY,
    start_location VARCHAR(100),
    end_location VARCHAR(100),
    distance_km DECIMAL(6,2)
);

CREATE TABLE oltp_deliveries (
    delivery_id INT PRIMARY KEY,
    driver_id INT,
    vehicle_id INT,
    route_id INT,
    start_time TIMESTAMP,
    end_time TIMESTAMP,
    fuel_used_liters DECIMAL(6,2),
    gps_start VARCHAR(100),
    gps_end VARCHAR(100)
);

CREATE TABLE dim_driver (
    driver_id INT PRIMARY KEY,
    driver_name VARCHAR(100),
    experience_years INT
);

CREATE TABLE dim_vehicle (
    vehicle_id INT PRIMARY KEY,
    vehicle_type VARCHAR(50),
    fuel_type VARCHAR(50)
);

CREATE TABLE dim_route (
    route_id INT PRIMARY KEY,
    start_location VARCHAR(100),
    end_location VARCHAR(100),
    distance_km DECIMAL(6,2)
);

CREATE TABLE dim_time (
    time_id INT PRIMARY KEY AUTO_INCREMENT,
    date DATE,
    day INT,
    month INT,
    year INT,
    weekday VARCHAR(10)
);

CREATE TABLE fact_deliveries (
    fact_id INT PRIMARY KEY AUTO_INCREMENT,
    delivery_id INT,
    driver_id INT,
    vehicle_id INT,
    route_id INT,
    time_id INT,
    fuel_used_liters DECIMAL(6,2),
    duration_minutes INT
);

INSERT INTO dim_driver (driver_id, driver_name, experience_years)
SELECT driver_id, driver_name, YEAR(CURDATE()) - YEAR(join_date)
FROM oltp_drivers;

INSERT INTO dim_vehicle (vehicle_id, vehicle_type, fuel_type)
SELECT vehicle_id, vehicle_type, fuel_type
FROM oltp_vehicles;

INSERT INTO dim_route (route_id, start_location, end_location, distance_km)
SELECT route_id, start_location, end_location, distance_km
FROM oltp_routes;

INSERT INTO dim_time (date, day, month, year, weekday)
SELECT DISTINCT DATE(start_time),
       DAY(start_time),
       MONTH(start_time),
       YEAR(start_time),
       DAYNAME(start_time)
FROM oltp_deliveries;

INSERT INTO fact_deliveries (
    delivery_id, driver_id, vehicle_id, route_id, time_id, fuel_used_liters, duration_minutes
)
SELECT 
    d.delivery_id,
    d.driver_id,
    d.vehicle_id,
    d.route_id,
    t.time_id,
    d.fuel_used_liters,
    TIMESTAMPDIFF(MINUTE, d.start_time, d.end_time)
FROM oltp_deliveries d
JOIN dim_time t ON DATE(d.start_time) = t.date;

SELECT dd.driver_name,
       COUNT(fd.fact_id) AS total_trips,
       ROUND(AVG(fd.duration_minutes), 2) AS avg_duration,
       ROUND(SUM(fd.fuel_used_liters), 2) AS total_fuel
FROM fact_deliveries fd
JOIN dim_driver dd ON fd.driver_id = dd.driver_id
GROUP BY dd.driver_name
ORDER BY total_trips DESC;

SELECT dv.vehicle_type,
       COUNT(fd.fact_id) AS total_trips,
       ROUND(SUM(fd.fuel_used_liters), 2) AS total_fuel,
       ROUND(SUM(dr.distance_km), 2) AS total_distance
FROM fact_deliveries fd
JOIN dim_vehicle dv ON fd.vehicle_id = dv.vehicle_id
JOIN dim_route dr ON fd.route_id = dr.route_id
GROUP BY dv.vehicle_type;

SELECT dr.start_location, dr.end_location,
       COUNT(fd.fact_id) AS trips,
       ROUND(AVG(fd.duration_minutes), 2) AS avg_duration,
       ROUND(AVG(fd.fuel_used_liters), 2) AS avg_fuel
FROM fact_deliveries fd
JOIN dim_route dr ON fd.route_id = dr.route_id
GROUP BY dr.start_location, dr.end_location
ORDER BY avg_duration ASC;
