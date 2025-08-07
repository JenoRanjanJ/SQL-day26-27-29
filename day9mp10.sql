CREATE DATABASE hotel_dw;
USE hotel_dw;

CREATE TABLE oltp_guests (
    guest_id INT PRIMARY KEY,
    name VARCHAR(100),
    email VARCHAR(100),
    phone VARCHAR(20)
);

CREATE TABLE oltp_room_types (
    room_type_id INT PRIMARY KEY,
    room_type VARCHAR(50),
    base_rate DECIMAL(10,2)
);

CREATE TABLE oltp_rooms (
    room_id INT PRIMARY KEY,
    room_number VARCHAR(10),
    room_type_id INT,
    FOREIGN KEY (room_type_id) REFERENCES oltp_room_types(room_type_id)
);

CREATE TABLE oltp_bookings (
    booking_id INT PRIMARY KEY,
    guest_id INT,
    room_id INT,
    check_in DATE,
    check_out DATE,
    FOREIGN KEY (guest_id) REFERENCES oltp_guests(guest_id),
    FOREIGN KEY (room_id) REFERENCES oltp_rooms(room_id)
);

CREATE TABLE oltp_services (
    service_id INT PRIMARY KEY,
    booking_id INT,
    service_name VARCHAR(100),
    service_cost DECIMAL(10,2),
    FOREIGN KEY (booking_id) REFERENCES oltp_bookings(booking_id)
);

CREATE TABLE dim_guest (
    guest_id INT PRIMARY KEY,
    name VARCHAR(100)
);

CREATE TABLE dim_room_type (
    room_type_id INT PRIMARY KEY,
    room_type VARCHAR(50),
    base_rate DECIMAL(10,2)
);

CREATE TABLE dim_date (
    date_id INT PRIMARY KEY AUTO_INCREMENT,
    date_val DATE,
    day INT,
    month INT,
    year INT,
    season VARCHAR(20)
);

CREATE TABLE fact_stays (
    fact_id INT PRIMARY KEY AUTO_INCREMENT,
    booking_id INT,
    guest_id INT,
    room_type_id INT,
    date_id INT,
    stay_duration INT,
    room_revenue DECIMAL(10,2),
    service_revenue DECIMAL(10,2),
    total_revenue DECIMAL(10,2)
);

INSERT INTO dim_guest (guest_id, name)
SELECT guest_id, name FROM oltp_guests;

INSERT INTO dim_room_type (room_type_id, room_type, base_rate)
SELECT room_type_id, room_type, base_rate FROM oltp_room_types;

INSERT INTO dim_date (date_val, day, month, year, season)
SELECT DISTINCT
    check_in,
    DAY(check_in),
    MONTH(check_in),
    YEAR(check_in),
    CASE 
        WHEN MONTH(check_in) IN (12, 1, 2) THEN 'Winter'
        WHEN MONTH(check_in) IN (3, 4, 5) THEN 'Spring'
        WHEN MONTH(check_in) IN (6, 7, 8) THEN 'Summer'
        ELSE 'Autumn'
    END
FROM oltp_bookings;

INSERT INTO fact_stays (
    booking_id, guest_id, room_type_id, date_id, stay_duration, room_revenue, service_revenue, total_revenue
)
SELECT 
    b.booking_id,
    b.guest_id,
    r.room_type_id,
    d.date_id,
    DATEDIFF(b.check_out, b.check_in),
    rt.base_rate * DATEDIFF(b.check_out, b.check_in),
    IFNULL(SUM(s.service_cost), 0),
    (rt.base_rate * DATEDIFF(b.check_out, b.check_in)) + IFNULL(SUM(s.service_cost), 0)
FROM oltp_bookings b
JOIN oltp_rooms r ON b.room_id = r.room_id
JOIN oltp_room_types rt ON r.room_type_id = rt.room_type_id
JOIN dim_date d ON b.check_in = d.date_val
LEFT JOIN oltp_services s ON b.booking_id = s.booking_id
GROUP BY b.booking_id, b.guest_id, r.room_type_id, d.date_id, rt.base_rate, b.check_in, b.check_out;

SELECT 
    dd.season,
    COUNT(fs.fact_id) AS total_bookings,
    SUM(fs.total_revenue) AS total_revenue,
    ROUND(AVG(fs.total_revenue), 2) AS avg_revenue
FROM fact_stays fs
JOIN dim_date dd ON fs.date_id = dd.date_id
GROUP BY dd.season;

SELECT 
    dr.room_type,
    COUNT(fs.fact_id) AS bookings,
    SUM(fs.room_revenue) AS room_revenue,
    SUM(fs.service_revenue) AS service_revenue,
    ROUND(SUM(fs.total_revenue), 2) AS total_revenue
FROM fact_stays fs
JOIN dim_room_type dr ON fs.room_type_id = dr.room_type_id
GROUP BY dr.room_type
ORDER BY total_revenue DESC;
