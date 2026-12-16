-- =====================================================================
-- Margway - Phase 4: test script
-- Student: Duwarka Gupta | Roll No: 2510993235 | Group G8
-- Steps: 1) run Phase4_01_create_programs.sql
--        2) run Phase4_02_reset_data.sql
--        3) run the blocks below ONE AT A TIME in this order:
--           C1, C2, A1, A2, B1, D2, D1, B2
-- To repeat the tests, run the reset script again first.
-- =====================================================================
USE margway_db;

-- ######################## C1 fn_calc_ride_fare ########################
-- C1-1 correct fares (119.00, 102.00, 60.00)
SELECT fn_calc_ride_fare(1, 8.50) AS sedan, fn_calc_ride_fare(2, 8.50) AS hatchback,
 fn_calc_ride_fare(3, 10) AS ebike;
-- C1-2 compare with the fares stored in Phase 3
SELECT RideBooking_ID, Estimated_Fare,
 fn_calc_ride_fare(VehicleType_ID, Estimated_Distance_KM) AS calculated_fare
FROM RideBooking WHERE RideBooking_ID <= 3;
-- C1-3 zero distance
SELECT fn_calc_ride_fare(1, 0) AS zero_distance;
-- C1-4 negative distance (error)
SELECT fn_calc_ride_fare(1, -5);
-- C1-5 NULL distance (error)
SELECT fn_calc_ride_fare(1, NULL);
-- C1-6 unknown vehicle type (error)
SELECT fn_calc_ride_fare(99, 5);

-- ######################## C2 fn_rental_total ########################
-- C2-1 two full days of an e-bike (vehicle 3, rate 500)
SELECT fn_rental_total(3, '2026-11-15 10:00:00', '2026-11-17 10:00:00') AS two_days;
-- C2-2 compare with the totals stored in Phase 3
SELECT RentalBooking_ID, Total_Amount,
 fn_rental_total(Vehicle_ID, Start_DateTime, End_DateTime) AS calculated_total
FROM RentalBooking WHERE RentalBooking_ID <= 2;
-- C2-3 exactly one day, and one day plus one hour (started day is charged)
SELECT fn_rental_total(3, '2026-12-01 10:00:00', '2026-12-02 10:00:00') AS one_day,
 fn_rental_total(3, '2026-12-01 10:00:00', '2026-12-02 11:00:00') AS one_day_one_hour;
-- C2-4 end before start (error)
SELECT fn_rental_total(3, '2026-11-17 10:00:00', '2026-11-15 10:00:00');
-- C2-5 NULL start (error)
SELECT fn_rental_total(3, NULL, '2026-12-02 10:00:00');
-- C2-6 unknown vehicle (error)
SELECT fn_rental_total(999, '2026-12-01 10:00:00', '2026-12-02 10:00:00');

-- ######################## A1 sp_cursor_complete_charging_billing ########################
-- A1-1 invalid rate: returns -1 and a message (run both calls)
CALL sp_cursor_complete_charging_billing(0, @processed, @skipped, @msg);
SELECT @processed AS processed, @skipped AS skipped, @msg AS message;
CALL sp_cursor_complete_charging_billing(NULL, @processed, @skipped, @msg);
SELECT @processed AS processed, @skipped AS skipped, @msg AS message;
-- A1-2 nothing to process
CALL sp_cursor_complete_charging_billing(18.00, @processed, @skipped, @msg);
SELECT @processed AS processed, @skipped AS skipped, @msg AS message;
-- A1-3 add three completed sessions, then run the cursor (expect 2 billed, 1 skipped)
INSERT INTO ChargingSession (Station_ID, Vehicle_ID, Started_At, Ended_At,
 Start_Battery_Percent, End_Battery_Percent, Session_Status) VALUES
(1, 4, '2026-11-13 10:00:00', '2026-11-13 11:00:00', 20, 70, 'Completed'),
(3, 3, '2026-11-13 12:00:00', '2026-11-13 13:00:00', 10, 90, 'Completed'),
(2, 2, '2026-11-13 14:00:00', '2026-11-13 15:00:00', 80, 60, 'Completed');
CALL sp_cursor_complete_charging_billing(18.00, @processed, @skipped, @msg);
SELECT @processed AS processed, @skipped AS skipped, @msg AS message;
SELECT Station_ID, Vehicle_ID, Start_Battery_Percent AS Start_Pct,
 End_Battery_Percent AS End_Pct, Energy_KWh, Session_Charge
FROM ChargingSession WHERE Started_At >= '2026-11-13' ORDER BY Started_At;
-- A1-4 run again: already billed sessions are not processed twice
CALL sp_cursor_complete_charging_billing(18.00, @processed, @skipped, @msg);
SELECT @processed AS processed, @skipped AS skipped, @msg AS message;

-- ######################## A2 sp_cursor_cancel_unverified_rentals ########################
-- A2-1 NULL date
CALL sp_cursor_cancel_unverified_rentals(NULL, @cancelled, @msg);
SELECT @cancelled AS cancelled, @msg AS message;
-- A2-2 nothing to cancel
CALL sp_cursor_cancel_unverified_rentals('2026-11-01 00:00:00', @cancelled, @msg);
SELECT @cancelled AS cancelled, @msg AS message;
-- A2-3 rental 2 must be cancelled
CALL sp_cursor_cancel_unverified_rentals('2026-11-21 00:00:00', @cancelled, @msg);
SELECT @cancelled AS cancelled, @msg AS message;
SELECT rb.RentalBooking_ID, rb.Booking_Status, p.Payment_ID, p.Payment_Status
FROM RentalBooking rb
LEFT JOIN Payment p ON p.RentalBooking_ID = rb.RentalBooking_ID
ORDER BY rb.RentalBooking_ID;
-- A2-4 run again: nothing left to cancel
CALL sp_cursor_cancel_unverified_rentals('2026-11-21 00:00:00', @cancelled, @msg);
SELECT @cancelled AS cancelled, @msg AS message;

-- ######################## B1 sp_assign_driver_vehicle ########################
-- B1-1 ride does not exist
CALL sp_assign_driver_vehicle(999, 1, 1, @msg); SELECT @msg AS message;
-- B1-2 ride 1 is already Completed
CALL sp_assign_driver_vehicle(1, 1, 1, @msg); SELECT @msg AS message;
-- B1-3 driver does not exist
CALL sp_assign_driver_vehicle(2, 999, 1, @msg); SELECT @msg AS message;
-- B1-4 driver 3 is Pending and Inactive
CALL sp_assign_driver_vehicle(2, 3, 1, @msg); SELECT @msg AS message;
-- B1-5 vehicle does not exist
CALL sp_assign_driver_vehicle(2, 1, 999, @msg); SELECT @msg AS message;
-- B1-6 vehicle 4 is Charging
CALL sp_assign_driver_vehicle(2, 1, 4, @msg); SELECT @msg AS message;
-- B1-7 vehicle 2 is a Hatchback, ride 2 asked for a Sedan
CALL sp_assign_driver_vehicle(2, 1, 2, @msg); SELECT @msg AS message;
-- B1-8 suspended customer (last line restores the data)
UPDATE Customer SET Account_Status = 'Suspended' WHERE Customer_ID = 2;
CALL sp_assign_driver_vehicle(2, 1, 1, @msg); SELECT @msg AS message;
UPDATE Customer SET Account_Status = 'Active' WHERE Customer_ID = 2;
-- B1-9 successful assignment
CALL sp_assign_driver_vehicle(2, 1, 1, @msg); SELECT @msg AS message;
SELECT r.RideBooking_ID, r.Driver_ID, r.Vehicle_ID, r.Booking_Status, v.Current_Status
FROM RideBooking r JOIN Vehicle v ON v.Vehicle_ID = r.Vehicle_ID
WHERE r.RideBooking_ID = 2;
-- B1-10 same ride again: no longer Requested
CALL sp_assign_driver_vehicle(2, 1, 1, @msg); SELECT @msg AS message;

-- ######################## D2 trg_ride_status_control ########################
-- D2-1 new hatchback ride: Estimated_Fare = 12 km x 12.00 = 144.00
INSERT INTO RideBooking (Customer_ID, Pickup_Location_ID, Drop_Location_ID, Requested_Date,
 Requested_Time, Passenger_Count, VehicleType_ID, Estimated_Distance_KM, Estimated_Fare)
VALUES (1, 1, 2, '2026-12-05', '10:00:00', 2, 2, 12.00, fn_calc_ride_fare(2, 12.00));
SET @r1 = LAST_INSERT_ID();
SELECT RideBooking_ID, Booking_Status, Estimated_Fare, Final_Fare
FROM RideBooking WHERE RideBooking_ID = @r1;
-- D2-2 invalid: Requested -> Completed
UPDATE RideBooking SET Booking_Status = 'Completed' WHERE RideBooking_ID = @r1;
-- D2-3 invalid: ride 1 is Completed, cannot go back to Requested
UPDATE RideBooking SET Booking_Status = 'Requested' WHERE RideBooking_ID = 1;
-- D2-4 valid: assign driver 2 and vehicle 2 with B1
CALL sp_assign_driver_vehicle(@r1, 2, 2, @msg);
SELECT @msg AS message;
SELECT Vehicle_ID, Current_Status FROM Vehicle WHERE Vehicle_ID = 2;
-- D2-5 valid: Driver_Assigned -> Confirmed -> In_Progress
UPDATE RideBooking SET Booking_Status = 'Confirmed' WHERE RideBooking_ID = @r1;
UPDATE RideBooking SET Booking_Status = 'In_Progress' WHERE RideBooking_ID = @r1;
-- D2-6 invalid: In_Progress -> Requested
UPDATE RideBooking SET Booking_Status = 'Requested' WHERE RideBooking_ID = @r1;
-- D2-7 valid: In_Progress -> Completed (Final_Fare filled, vehicle released)
UPDATE RideBooking SET Booking_Status = 'Completed' WHERE RideBooking_ID = @r1;
SELECT r.RideBooking_ID, r.Booking_Status, r.Estimated_Fare, r.Final_Fare, v.Current_Status
FROM RideBooking r JOIN Vehicle v ON v.Vehicle_ID = r.Vehicle_ID
WHERE r.RideBooking_ID = @r1;
-- D2-8 invalid: Completed -> Cancelled
UPDATE RideBooking SET Booking_Status = 'Cancelled' WHERE RideBooking_ID = @r1;
-- D2-9 two rides share vehicle 2 (second one assigned by a direct UPDATE)
INSERT INTO RideBooking (Customer_ID, Pickup_Location_ID, Drop_Location_ID, Requested_Date,
 Requested_Time, Passenger_Count, VehicleType_ID, Estimated_Distance_KM, Estimated_Fare)
VALUES (1, 1, 2, '2026-12-05', '10:00:00', 2, 2, 12.00, fn_calc_ride_fare(2, 12.00));
SET @r2 = LAST_INSERT_ID();
INSERT INTO RideBooking (Customer_ID, Pickup_Location_ID, Drop_Location_ID, Requested_Date,
 Requested_Time, Passenger_Count, VehicleType_ID, Estimated_Distance_KM, Estimated_Fare)
VALUES (1, 1, 2, '2026-12-05', '10:00:00', 2, 2, 12.00, fn_calc_ride_fare(2, 12.00));
SET @r3 = LAST_INSERT_ID();
CALL sp_assign_driver_vehicle(@r2, 2, 2, @msg);
SELECT @msg AS message;
UPDATE RideBooking SET Driver_ID = 2, Vehicle_ID = 2, Booking_Status = 'Driver_Assigned'
WHERE RideBooking_ID = @r3;
-- D2-10 cancel the first ride: vehicle must stay Assigned
UPDATE RideBooking SET Booking_Status = 'Cancelled' WHERE RideBooking_ID = @r2;
SELECT r.RideBooking_ID, r.Booking_Status, r.Cancelled_At, v.Current_Status
FROM RideBooking r JOIN Vehicle v ON v.Vehicle_ID = r.Vehicle_ID
WHERE r.RideBooking_ID IN (@r2, @r3) ORDER BY r.RideBooking_ID;
-- D2-11 cancel the second ride: vehicle is now released
UPDATE RideBooking SET Booking_Status = 'Cancelled' WHERE RideBooking_ID = @r3;
SELECT r.RideBooking_ID, r.Booking_Status, r.Cancelled_At, v.Current_Status
FROM RideBooking r JOIN Vehicle v ON v.Vehicle_ID = r.Vehicle_ID
WHERE r.RideBooking_ID IN (@r2, @r3) ORDER BY r.RideBooking_ID;

-- ######################## D1 trg_rental_no_overlap ########################
-- D1-1 overlaps rental 1 (vehicle 3): rejected
INSERT INTO RentalBooking (Customer_ID, Vehicle_ID, Start_DateTime, End_DateTime,
 Rental_Rate, Security_Deposit, Total_Amount, Pickup_Location_ID, Return_Location_ID)
VALUES (3, 3, '2026-11-16 10:00:00', '2026-11-18 10:00:00', 500.00, 2000.00, 1000.00, 3, 4);
-- D1-2 back-to-back: starts exactly when rental 1 ends: accepted
INSERT INTO RentalBooking (Customer_ID, Vehicle_ID, Start_DateTime, End_DateTime,
 Rental_Rate, Security_Deposit, Total_Amount, Pickup_Location_ID, Return_Location_ID)
VALUES (3, 3, '2026-11-17 10:00:00', '2026-11-18 10:00:00', 500.00, 2000.00, 500.00, 3, 4);
-- D1-3 overlaps cancelled rental 2: accepted
INSERT INTO RentalBooking (Customer_ID, Vehicle_ID, Start_DateTime, End_DateTime,
 Rental_Rate, Security_Deposit, Total_Amount, Pickup_Location_ID, Return_Location_ID)
VALUES (1, 2, '2026-11-21 09:00:00', '2026-11-22 09:00:00', 1800.00, 5000.00, 1800.00, 3, 3);
SELECT RentalBooking_ID, Vehicle_ID, Start_DateTime, End_DateTime, Booking_Status
FROM RentalBooking WHERE Vehicle_ID IN (2, 3) ORDER BY Vehicle_ID, Start_DateTime;

-- ######################## B2 sp_create_rental_booking ########################
-- B2-1 successful booking (expect rental_id 5, total 1000.00)
CALL sp_create_rental_booking(3, 3, '2026-12-01 10:00:00', '2026-12-03 10:00:00',
 3, 4, 2000.00, @rental_id, @total, @msg);
SELECT @rental_id AS rental_id, @total AS total_amount, @msg AS message;
SELECT RentalBooking_ID, Customer_ID, Vehicle_ID, Rental_Rate, Security_Deposit,
 Total_Amount, Booking_Status, Verification_Status
FROM RentalBooking WHERE RentalBooking_ID = @rental_id;
-- B2-2 overlapping rental (error from trigger D1)
CALL sp_create_rental_booking(3, 3, '2026-11-16 10:00:00', '2026-11-18 10:00:00',
 3, 4, 2000.00, @rental_id, @total, @msg);
SELECT @rental_id AS rental_id, @total AS total_amount, @msg AS message;
-- B2-3 suspended customer (last line restores the data)
UPDATE Customer SET Account_Status = 'Suspended' WHERE Customer_ID = 3;
CALL sp_create_rental_booking(3, 3, '2026-12-10 10:00:00', '2026-12-11 10:00:00',
 3, 4, 2000.00, @rental_id, @total, @msg);
SELECT @rental_id AS rental_id, @total AS total_amount, @msg AS message;
UPDATE Customer SET Account_Status = 'Active' WHERE Customer_ID = 3;
-- B2-4 unknown vehicle
CALL sp_create_rental_booking(3, 999, '2026-12-10 10:00:00', '2026-12-11 10:00:00',
 3, 4, 2000.00, @rental_id, @total, @msg);
SELECT @rental_id AS rental_id, @total AS total_amount, @msg AS message;
-- B2-5 unknown customer
CALL sp_create_rental_booking(999, 3, '2026-12-10 10:00:00', '2026-12-11 10:00:00',
 3, 4, 2000.00, @rental_id, @total, @msg);
SELECT @rental_id AS rental_id, @total AS total_amount, @msg AS message;
-- B2-6 end before start (error from function C2)
CALL sp_create_rental_booking(3, 3, '2026-12-11 10:00:00', '2026-12-10 10:00:00',
 3, 4, 2000.00, @rental_id, @total, @msg);
SELECT @rental_id AS rental_id, @total AS total_amount, @msg AS message;
-- B2-7 negative deposit
CALL sp_create_rental_booking(3, 3, '2026-12-10 10:00:00', '2026-12-11 10:00:00',
 3, 4, -1.00, @rental_id, @total, @msg);
SELECT @rental_id AS rental_id, @total AS total_amount, @msg AS message;
-- B2-8 vehicle in Maintenance (last line restores the data)
UPDATE Vehicle SET Current_Status = 'Maintenance' WHERE Vehicle_ID = 3;
CALL sp_create_rental_booking(3, 3, '2026-12-10 10:00:00', '2026-12-11 10:00:00',
 3, 4, 2000.00, @rental_id, @total, @msg);
SELECT @rental_id AS rental_id, @total AS total_amount, @msg AS message;
UPDATE Vehicle SET Current_Status = 'Available' WHERE Vehicle_ID = 3;
-- B2-9 city not Active (last line restores the data)
UPDATE City SET Service_Status = 'Paused' WHERE City_ID = 1;
CALL sp_create_rental_booking(3, 3, '2026-12-10 10:00:00', '2026-12-11 10:00:00',
 3, 4, 2000.00, @rental_id, @total, @msg);
SELECT @rental_id AS rental_id, @total AS total_amount, @msg AS message;
UPDATE City SET Service_Status = 'Active' WHERE City_ID = 1;
