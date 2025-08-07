CREATE DATABASE healthcare_visit_analytics_db;
USE healthcare_visit_analytics_db;

CREATE TABLE oltp_patients (
    patient_id INT PRIMARY KEY,
    name VARCHAR(100),
    gender CHAR(1),
    birthdate DATE
);

CREATE TABLE oltp_doctors (
    doctor_id INT PRIMARY KEY,
    name VARCHAR(100),
    department_id INT
);

CREATE TABLE oltp_departments (
    department_id INT PRIMARY KEY,
    department_name VARCHAR(100)
);

CREATE TABLE oltp_appointments (
    appointment_id INT PRIMARY KEY,
    patient_id INT,
    doctor_id INT,
    department_id INT,
    appointment_date DATE,
    scheduled_time TIME,
    arrival_time TIME,
    FOREIGN KEY (patient_id) REFERENCES oltp_patients(patient_id),
    FOREIGN KEY (doctor_id) REFERENCES oltp_doctors(doctor_id),
    FOREIGN KEY (department_id) REFERENCES oltp_departments(department_id)
);

CREATE TABLE dim_time (
    date_id INT PRIMARY KEY AUTO_INCREMENT,
    full_date DATE,
    day INT,
    month INT,
    year INT,
    quarter INT,
    week INT
);

CREATE TABLE dim_patient (
    patient_id INT PRIMARY KEY,
    name VARCHAR(100),
    gender CHAR(1),
    birth_year INT
);

CREATE TABLE dim_doctor (
    doctor_id INT PRIMARY KEY,
    name VARCHAR(100),
    department_id INT
);

CREATE TABLE fact_visits (
    fact_id INT PRIMARY KEY AUTO_INCREMENT,
    date_id INT,
    doctor_id INT,
    patient_id INT,
    department_id INT,
    wait_time_minutes INT,
    FOREIGN KEY (date_id) REFERENCES dim_time(date_id),
    FOREIGN KEY (doctor_id) REFERENCES dim_doctor(doctor_id),
    FOREIGN KEY (patient_id) REFERENCES dim_patient(patient_id)
);

INSERT INTO dim_patient (patient_id, name, gender, birth_year)
SELECT patient_id, name, gender, YEAR(birthdate) FROM oltp_patients;

INSERT INTO dim_doctor (doctor_id, name, department_id)
SELECT doctor_id, name, department_id FROM oltp_doctors;

INSERT INTO dim_time (full_date, day, month, year, quarter, week)
SELECT DISTINCT
    appointment_date,
    DAY(appointment_date),
    MONTH(appointment_date),
    YEAR(appointment_date),
    QUARTER(appointment_date),
    WEEK(appointment_date)
FROM oltp_appointments;

INSERT INTO fact_visits (date_id, doctor_id, patient_id, department_id, wait_time_minutes)
SELECT 
    t.date_id,
    a.doctor_id,
    a.patient_id,
    a.department_id,
    TIMESTAMPDIFF(MINUTE, a.scheduled_time, a.arrival_time)
FROM oltp_appointments a
JOIN dim_time t ON a.appointment_date = t.full_date;

SELECT d.name AS doctor_name, AVG(f.wait_time_minutes) AS avg_wait_time
FROM fact_visits f
JOIN dim_doctor d ON f.doctor_id = d.doctor_id
GROUP BY d.name
ORDER BY avg_wait_time DESC;

SELECT dept.department_name, COUNT(*) AS total_visits
FROM fact_visits f
JOIN oltp_departments dept ON f.department_id = dept.department_id
GROUP BY dept.department_name
ORDER BY total_visits DESC;

SELECT * FROM oltp_appointments ORDER BY appointment_date, scheduled_time;
