-- =====================================================================
-- Margway - Phase 3: verification, constraint tests, JOINs, lossless join
-- Run each statement one at a time in MySQL Workbench.
-- =====================================================================
USE margway_db;

-- 9.1 Verify tables and row counts
SHOW TABLES;
DESCRIBE RideBooking;

SELECT 'City' AS tbl, COUNT(*) AS rows_count FROM City
UNION ALL SELECT 'Location', COUNT(*) FROM Location
UNION ALL SELECT 'Customer', COUNT(*) FROM Customer
UNION ALL SELECT 'Driver', COUNT(*) FROM Driver
UNION ALL SELECT 'VehicleType', COUNT(*) FROM VehicleType
UNION ALL SELECT 'Vehicle', COUNT(*) FROM Vehicle
UNION ALL SELECT 'RideBooking', COUNT(*) FROM RideBooking
UNION ALL SELECT 'RentalBooking', COUNT(*) FROM RentalBooking
UNION ALL SELECT 'Payment', COUNT(*) FROM Payment
UNION ALL SELECT 'ChargingStation', COUNT(*) FROM ChargingStation
UNION ALL SELECT 'ChargingStation_Connector', COUNT(*) FROM ChargingStation_Connector
UNION ALL SELECT 'ChargingSession', COUNT(*) FROM ChargingSession
UNION ALL SELECT 'Review', COUNT(*) FROM Review;

-- 9.2 Constraint tests (EACH statement below must FAIL)
-- 1 PRIMARY KEY (1062)
INSERT INTO City (City_ID, City_Name, State) VALUES (1, 'Jalandhar', 'Punjab');
-- 2 FOREIGN KEY (1452)
INSERT INTO RideBooking (Customer_ID, Pickup_Location_ID, Drop_Location_ID, Requested_Date, Requested_Time,
 Passenger_Count, VehicleType_ID, Estimated_Distance_KM, Estimated_Fare)
VALUES (999, 1, 2, '2026-11-20', '10:00:00', 2, 1, 5.00, 70.00);
-- 3 FOREIGN KEY on delete (1451)
DELETE FROM City WHERE City_ID = 1;
-- 4 UNIQUE (1062)
INSERT INTO Review (Customer_ID, RideBooking_ID, Rating) VALUES (1, 1, 4);
-- 5 CHECK chk_rev_rating (3819)
INSERT INTO Review (Customer_ID, RideBooking_ID, Rating) VALUES (2, 2, 7);
-- 6 CHECK chk_pay_one (3819)
INSERT INTO Payment (Customer_ID, Amount, Payment_Method) VALUES (1, 100.00, 'UPI');
-- 7 CHECK chk_rent_dates (3819)
INSERT INTO RentalBooking (Customer_ID, Vehicle_ID, Start_DateTime, End_DateTime, Rental_Rate, Security_Deposit,
 Total_Amount, Pickup_Location_ID, Return_Location_ID)
VALUES (3, 1, '2026-11-25 10:00:00', '2026-11-24 10:00:00', 2500.00, 5000.00, 2500.00, 3, 3);
-- 8 CHECK chk_ride_loc (3819)
INSERT INTO RideBooking (Customer_ID, Pickup_Location_ID, Drop_Location_ID, Requested_Date, Requested_Time,
 Passenger_Count, VehicleType_ID, Estimated_Distance_KM, Estimated_Fare)
VALUES (1, 1, 1, '2026-11-20', '10:00:00', 1, 1, 0, 0);

-- 9.3 JOIN queries
-- Q1 Ride details
SELECT r.RideBooking_ID,
 CONCAT(c.First_Name, ' ', c.Last_Name) AS Customer,
 CONCAT(d.First_Name, ' ', d.Last_Name) AS Driver,
 v.Registration_No, vt.Type_Name,
 lp.Location_Name AS Pickup, ld.Location_Name AS Drop_Point,
 r.Booking_Status, r.Final_Fare
FROM RideBooking r
JOIN Customer c ON r.Customer_ID = c.Customer_ID
JOIN VehicleType vt ON r.VehicleType_ID = vt.VehicleType_ID
JOIN Location lp ON r.Pickup_Location_ID = lp.Location_ID
JOIN Location ld ON r.Drop_Location_ID = ld.Location_ID
LEFT JOIN Driver d ON r.Driver_ID = d.Driver_ID
LEFT JOIN Vehicle v ON r.Vehicle_ID = v.Vehicle_ID;

-- Q2 Rental bookings with payments
SELECT rb.RentalBooking_ID, CONCAT(c.First_Name, ' ', c.Last_Name) AS Customer,
 v.Make, v.Model, rb.Start_DateTime, rb.End_DateTime,
 lp.Location_Name AS Pickup, lr.Location_Name AS Returned_At,
 p.Amount, p.Payment_Status
FROM RentalBooking rb
JOIN Customer c ON rb.Customer_ID = c.Customer_ID
JOIN Vehicle v ON rb.Vehicle_ID = v.Vehicle_ID
JOIN Location lp ON rb.Pickup_Location_ID = lp.Location_ID
JOIN Location lr ON rb.Return_Location_ID = lr.Location_ID
LEFT JOIN Payment p ON p.RentalBooking_ID = rb.RentalBooking_ID;

-- Q3 Charging stations with city and connectors
SELECT s.Station_ID, s.Station_Name, ci.City_Name,
 GROUP_CONCAT(sc.Connector_Type ORDER BY sc.Connector_Type SEPARATOR ', ') AS Connectors
FROM ChargingStation s
JOIN Location l ON s.Location_ID = l.Location_ID
JOIN City ci ON l.City_ID = ci.City_ID
JOIN ChargingStation_Connector sc ON sc.Station_ID = s.Station_ID
GROUP BY s.Station_ID, s.Station_Name, ci.City_Name;

-- Q4 Charging sessions
SELECT cs.ChargingSession_ID, st.Station_Name, v.Registration_No,
 cs.Started_At, cs.Ended_At, cs.Energy_KWh, cs.Session_Charge, cs.Session_Status
FROM ChargingSession cs
JOIN ChargingStation st ON cs.Station_ID = st.Station_ID
JOIN Vehicle v ON cs.Vehicle_ID = v.Vehicle_ID;

-- Q5 Customer-wise rides and reviews
SELECT c.Customer_ID, c.First_Name, r.RideBooking_ID, r.Booking_Status, rv.Rating, rv.Review_Text
FROM Customer c
JOIN RideBooking r ON r.Customer_ID = c.Customer_ID
LEFT JOIN Review rv ON rv.RideBooking_ID = r.RideBooking_ID;

-- 9.4 Lossless-join check (first returns 5 and 5; second returns exactly one row)
SELECT (SELECT COUNT(*) FROM ChargingStation_Connector) AS stored_pairs,
 COUNT(*) AS rejoined_pairs
FROM ChargingStation s
JOIN ChargingStation_Connector c ON s.Station_ID = c.Station_ID;

SELECT p.Payment_ID, p.Amount, p.Payment_Status, r.RideBooking_ID, r.Estimated_Fare,
 c.First_Name, c.Email, d.Licence_Number, rv.Rating
FROM Payment p
JOIN RideBooking r ON p.RideBooking_ID = r.RideBooking_ID
JOIN Customer c ON r.Customer_ID = c.Customer_ID
LEFT JOIN Driver d ON r.Driver_ID = d.Driver_ID
LEFT JOIN Review rv ON rv.RideBooking_ID = r.RideBooking_ID;
