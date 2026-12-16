-- =====================================================================
-- Margway - Phase 4: reset data to the Phase 3 sample records
-- WARNING: deletes ALL rows of ALL 13 tables. Use only on the practice database.
-- Run before the tests and again before any repeat run.
-- =====================================================================
USE margway_db;

SET FOREIGN_KEY_CHECKS = 0;
TRUNCATE TABLE Review;
TRUNCATE TABLE ChargingSession;
TRUNCATE TABLE ChargingStation_Connector;
TRUNCATE TABLE ChargingStation;
TRUNCATE TABLE Payment;
TRUNCATE TABLE RentalBooking;
TRUNCATE TABLE RideBooking;
TRUNCATE TABLE Vehicle;
TRUNCATE TABLE VehicleType;
TRUNCATE TABLE Driver;
TRUNCATE TABLE Customer;
TRUNCATE TABLE Location;
TRUNCATE TABLE City;
SET FOREIGN_KEY_CHECKS = 1;

INSERT INTO City (City_ID, City_Name, State, Country, Service_Status) VALUES
(1, 'Ludhiana', 'Punjab', 'India', 'Active'),
(2, 'Chandigarh', 'Chandigarh', 'India', 'Active'),
(3, 'Amritsar', 'Punjab', 'India', 'Planned');

INSERT INTO Location (Location_ID, Location_Name, Address_Line, Area, City_ID, Pincode, Latitude, Longitude, Location_Type) VALUES
(1, 'Ludhiana Railway Station', 'Railway Road', 'Civil Lines', 1, '141001', 30.901000, 75.857300, 'Ride Point'),
(2, 'Ludhiana Bus Stand', 'Ferozepur Road', 'Ferozepur Road', 1, '141001', 30.910000, 75.840000, 'Ride Point'),
(3, 'Margway Hub Pakhowal Road', 'Pakhowal Road', 'Model Town', 1, '141002', 30.889000, 75.821000, 'Rental Pickup'),
(4, 'Margway Return Point Sarabha Nagar', 'Sarabha Nagar Main Road', 'Sarabha Nagar', 1, '141001', 30.893000, 75.830000, 'Rental Return'),
(5, 'Sector 17 Plaza', 'Sector 17', 'Sector 17', 2, '160017', 30.741000, 76.782000, 'Ride Point'),
(6, 'Industrial Area Charging Bay', 'Industrial Area Phase 1', 'Industrial Area', 2, '160002', 30.706000, 76.801000, 'Other');

INSERT INTO Customer (Customer_ID, First_Name, Last_Name, Email, Phone, Date_of_Birth, Address_Line, Area, City_ID, Pincode, Account_Status) VALUES
(1, 'Aarav', 'Sharma', 'aarav.sharma@example.com', '9876543210', '2000-05-14', '12 Model Town', 'Model Town', 1, '141002', 'Active'),
(2, 'Priya', 'Kaur', 'priya.kaur@example.com', '9876543211', '1998-09-21', '45 Sector 17', 'Sector 17', 2, '160017', 'Active'),
(3, 'Rohan', 'Mehta', NULL, '9876543212', '1995-01-30', NULL, NULL, 1, NULL, 'Active');

INSERT INTO Driver (Driver_ID, First_Name, Last_Name, Phone, Licence_Number, Verification_Status, Driver_Status) VALUES
(1, 'Rajesh', 'Kumar', '9811100001', 'PB10-2015-001234', 'Verified', 'Active'),
(2, 'Amit', 'Singh', '9811100002', 'PB10-2017-005678', 'Verified', 'Active'),
(3, 'Sunil', 'Verma', '9811100003', 'PB10-2020-009012', 'Pending', 'Inactive');

INSERT INTO VehicleType (VehicleType_ID, Type_Name, Category, Fuel_Type, Base_Fare_Rate, Rental_Rate_Per_Day, Passenger_Limit) VALUES
(1, 'Electric Sedan', 'Car', 'Electric', 14.00, 2500.00, 4),
(2, 'Electric Hatchback', 'Car', 'Electric', 12.00, 1800.00, 4),
(3, 'E-Bike', 'Bike', 'Electric', 6.00, 500.00, 2);

INSERT INTO Vehicle (Vehicle_ID, Registration_No, VehicleType_ID, Make, Model, Variant, Seat_Count, Battery_Capacity, Range_KM, Current_Status, Current_Odometer) VALUES
(1, 'PB10EV1001', 1, 'Tata', 'Tigor EV', 'XZ+', 4, 26.00, 315, 'Available', 12450.5),
(2, 'PB10EV2002', 2, 'Tata', 'Tiago EV', 'XT', 4, 24.00, 293, 'Available', 8300.0),
(3, 'PB10EB3003', 3, 'Ola', 'S1 Pro', NULL, 2, 4.00, 181, 'Available', 1500.0),
(4, 'CH01EV4004', 1, 'MG', 'ZS EV', 'Exclusive', 5, 50.30, 461, 'Charging', 20110.0);

INSERT INTO RideBooking (RideBooking_ID, Customer_ID, Pickup_Location_ID, Drop_Location_ID, Requested_Date, Requested_Time, Passenger_Count, VehicleType_ID, Estimated_Distance_KM, Estimated_Fare, Driver_ID, Vehicle_ID, Booking_Status, Final_Fare, Cancelled_At) VALUES
(1, 1, 1, 2, '2026-11-10', '09:30:00', 2, 1, 8.50, 119.00, 1, 1, 'Completed', 122.00, NULL),
(2, 2, 5, 6, '2026-11-12', '18:00:00', 3, 1, 6.20, 86.80, NULL, NULL, 'Requested', NULL, NULL),
(3, 3, 2, 1, '2026-11-11', '08:00:00', 1, 2, 8.50, 102.00, 2, 2, 'Cancelled', NULL, '2026-11-10 20:00:00');

INSERT INTO RentalBooking (RentalBooking_ID, Customer_ID, Vehicle_ID, Start_DateTime, End_DateTime, Rental_Rate, Security_Deposit, Deposit_Status, Total_Amount, Pickup_Location_ID, Return_Location_ID, Verification_Status, Booking_Status, Pickup_Condition, Return_Condition) VALUES
(1, 1, 3, '2026-11-15 10:00:00', '2026-11-17 10:00:00', 500.00, 2000.00, 'Held', 1000.00, 3, 4, 'Verified', 'Confirmed', 'Good condition, no scratches', NULL),
(2, 2, 2, '2026-11-20 09:00:00', '2026-11-22 09:00:00', 1800.00, 5000.00, 'Pending', 3600.00, 3, 3, 'Pending', 'Requested', NULL, NULL);

INSERT INTO Payment (Payment_ID, Customer_ID, RideBooking_ID, RentalBooking_ID, Amount, Payment_Method, Payment_Status, Transaction_Reference, Paid_At) VALUES
(1, 1, 1, NULL, 122.00, 'UPI', 'Successful', 'TXN-UPI-0001', '2026-11-10 10:05:00'),
(2, 1, NULL, 1, 3000.00, 'Card', 'Successful', 'TXN-CARD-0002', '2026-11-12 11:00:00'),
(3, 2, NULL, 2, 3600.00, 'UPI', 'Initiated', 'TXN-UPI-0003', NULL);

INSERT INTO ChargingStation (Station_ID, Station_Name, Location_ID, Operator_Name, Charging_Speed, Availability_Status, Contact_Info) VALUES
(1, 'Margway Fast Charge Hub', 3, 'Margway Energy', 60.0, 'Available', '1800-111-222'),
(2, 'Industrial Area Charge Bay', 6, 'ChargeZone', 30.0, 'Occupied', '1800-333-444'),
(3, 'Railway Station Charger', 1, 'Tata Power', 22.0, 'Available', NULL);

INSERT INTO ChargingStation_Connector (Station_ID, Connector_Type) VALUES
(1, 'CCS2'), (1, 'Type 2'), (2, 'CCS2'), (3, 'Type 2'), (3, 'Bharat AC-001');

INSERT INTO ChargingSession (ChargingSession_ID, Station_ID, Vehicle_ID, Started_At, Ended_At, Start_Battery_Percent, End_Battery_Percent, Energy_KWh, Session_Charge, Session_Status) VALUES
(1, 1, 1, '2026-11-10 14:00:00', '2026-11-10 15:00:00', 20, 80, 15.60, 280.80, 'Completed'),
(2, 2, 4, '2026-11-12 09:00:00', NULL, 35, NULL, NULL, NULL, 'Active'),
(3, 3, 2, '2026-11-11 19:00:00', '2026-11-11 20:30:00', 10, 60, 12.00, 216.00, 'Completed');

INSERT INTO Review (Review_ID, Customer_ID, RideBooking_ID, Rating, Review_Text) VALUES
(1, 1, 1, 5, 'Smooth and quiet ride, driver was polite.');

-- Row counts after reset: 3, 6, 3, 3, 3, 4, 3, 2, 3, 3, 5, 3, 1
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
