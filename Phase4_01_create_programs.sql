-- =====================================================================
-- Margway - Phase 4: create all programs
-- Creation order: C1, C2 (functions), D1, D2 (triggers),
--                 B1, B2 (procedures), A1, A2 (cursor procedures)
-- =====================================================================
USE margway_db;

-- =====================================================================
-- C1 fn_calc_ride_fare
-- =====================================================================
DROP FUNCTION IF EXISTS fn_calc_ride_fare;
DELIMITER $$
CREATE FUNCTION fn_calc_ride_fare(p_vehicletype_id INT, p_distance DECIMAL(7,2))
RETURNS DECIMAL(10,2)
READS SQL DATA
BEGIN
 DECLARE v_rate DECIMAL(8,2) DEFAULT NULL;
 DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_rate = NULL;
 IF p_distance IS NULL OR p_distance < 0 THEN
 SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Distance cannot be negative';
 END IF;
 SELECT Base_Fare_Rate INTO v_rate
 FROM VehicleType WHERE VehicleType_ID = p_vehicletype_id;
 IF v_rate IS NULL THEN
 SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Vehicle type not found';
 END IF;
 RETURN ROUND(p_distance * v_rate, 2);
END$$
DELIMITER ;

-- =====================================================================
-- C2 fn_rental_total
-- =====================================================================
DROP FUNCTION IF EXISTS fn_rental_total;
DELIMITER $$
CREATE FUNCTION fn_rental_total(p_vehicle_id INT, p_start DATETIME, p_end DATETIME)
RETURNS DECIMAL(10,2)
READS SQL DATA
BEGIN
 DECLARE v_rate DECIMAL(10,2) DEFAULT NULL;
 DECLARE v_days INT;
 DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_rate = NULL;
 IF p_start IS NULL OR p_end IS NULL OR p_end <= p_start THEN
 SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'End date must be later than start date';
 END IF;
 SELECT vt.Rental_Rate_Per_Day INTO v_rate
 FROM Vehicle v
 JOIN VehicleType vt ON vt.VehicleType_ID = v.VehicleType_ID
 WHERE v.Vehicle_ID = p_vehicle_id;
 IF v_rate IS NULL THEN
 SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Vehicle not found';
 END IF;
 -- every started day is charged (rounded up)
 SET v_days = CEIL(TIMESTAMPDIFF(MINUTE, p_start, p_end) / 1440);
 RETURN v_rate * v_days;
END$$
DELIMITER ;

-- =====================================================================
-- D1 trg_rental_no_overlap
-- =====================================================================
DROP TRIGGER IF EXISTS trg_rental_no_overlap;
DELIMITER $$
CREATE TRIGGER trg_rental_no_overlap
BEFORE INSERT ON RentalBooking
FOR EACH ROW
BEGIN
 IF EXISTS (SELECT 1
 FROM RentalBooking
 WHERE Vehicle_ID = NEW.Vehicle_ID
 AND Booking_Status NOT IN ('Cancelled', 'Returned')
 AND NEW.Start_DateTime < End_DateTime
 AND NEW.End_DateTime > Start_DateTime) THEN
 SIGNAL SQLSTATE '45000'
 SET MESSAGE_TEXT = 'Vehicle already has an overlapping rental booking';
 END IF;
END$$
DELIMITER ;

-- =====================================================================
-- D2 trg_ride_status_control
-- =====================================================================
DROP TRIGGER IF EXISTS trg_ride_status_control;
DELIMITER $$
CREATE TRIGGER trg_ride_status_control
BEFORE UPDATE ON RideBooking
FOR EACH ROW
BEGIN
 DECLARE v_valid TINYINT DEFAULT 1;
 DECLARE v_msg VARCHAR(100);
 DECLARE v_other_rides INT DEFAULT 0;
 DECLARE v_active_rents INT DEFAULT 0;

 -- 1. only valid status changes are allowed
 IF NEW.Booking_Status <> OLD.Booking_Status THEN
 SET v_valid = 0;
 IF OLD.Booking_Status = 'Requested'
 AND NEW.Booking_Status IN ('Driver_Assigned', 'Cancelled') THEN
 SET v_valid = 1;
 ELSEIF OLD.Booking_Status = 'Driver_Assigned'
 AND NEW.Booking_Status IN ('Confirmed', 'Cancelled') THEN
 SET v_valid = 1;
 ELSEIF OLD.Booking_Status = 'Confirmed'
 AND NEW.Booking_Status IN ('In_Progress', 'Cancelled') THEN
 SET v_valid = 1;
 ELSEIF OLD.Booking_Status = 'In_Progress'
 AND NEW.Booking_Status IN ('Completed', 'Cancelled') THEN
 SET v_valid = 1;
 END IF;
 IF v_valid = 0 THEN
 SET v_msg = CONCAT('Invalid status change: ', OLD.Booking_Status,
 ' to ', NEW.Booking_Status);
 SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_msg;
 END IF;
 END IF;

 -- 2. cancellation time is filled automatically
 IF NEW.Booking_Status = 'Cancelled' AND OLD.Booking_Status <> 'Cancelled'
 AND NEW.Cancelled_At IS NULL THEN
 SET NEW.Cancelled_At = NOW();
 END IF;

 -- 3. final fare defaults to the estimated fare on completion
 IF NEW.Booking_Status = 'Completed' AND OLD.Booking_Status <> 'Completed'
 AND NEW.Final_Fare IS NULL THEN
 SET NEW.Final_Fare = NEW.Estimated_Fare;
 END IF;

 -- 4. release the vehicle when the ride ends, unless it is still needed elsewhere
 IF NEW.Booking_Status IN ('Completed', 'Cancelled')
 AND OLD.Booking_Status NOT IN ('Completed', 'Cancelled')
 AND NEW.Vehicle_ID IS NOT NULL THEN
 SELECT COUNT(*) INTO v_other_rides
 FROM RideBooking
 WHERE Vehicle_ID = NEW.Vehicle_ID
 AND RideBooking_ID <> NEW.RideBooking_ID
 AND Booking_Status IN ('Driver_Assigned', 'Confirmed', 'In_Progress');

 SELECT COUNT(*) INTO v_active_rents
 FROM RentalBooking
 WHERE Vehicle_ID = NEW.Vehicle_ID
 AND Booking_Status = 'Active';

 IF v_other_rides = 0 AND v_active_rents = 0 THEN
 UPDATE Vehicle
 SET Current_Status = 'Available'
 WHERE Vehicle_ID = NEW.Vehicle_ID
 AND Current_Status = 'Assigned';
 END IF;
 END IF;
END$$
DELIMITER ;

-- =====================================================================
-- B1 sp_assign_driver_vehicle
-- =====================================================================
DROP PROCEDURE IF EXISTS sp_assign_driver_vehicle;
DELIMITER $$
CREATE PROCEDURE sp_assign_driver_vehicle(
 IN p_ride_id INT,
 IN p_driver_id INT,
 IN p_vehicle_id INT,
 OUT p_message VARCHAR(150))
main_block: BEGIN
 DECLARE v_status VARCHAR(20);
 DECLARE v_ride_type INT;
 DECLARE v_pax INT;
 DECLARE v_cust INT;
 DECLARE v_cstatus VARCHAR(20);
 DECLARE v_verif VARCHAR(20);
 DECLARE v_dstatus VARCHAR(20);
 DECLARE v_veh_type INT;
 DECLARE v_vstatus VARCHAR(20);
 DECLARE v_seats INT;
 DECLARE v_msg TEXT;
 DECLARE v_found TINYINT DEFAULT 1;
 DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_found = 0;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION
 BEGIN
 GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
 ROLLBACK;
 SET p_message = CONCAT('Error: ', v_msg);
 END;

 SET v_found = 1;
 SELECT Booking_Status, VehicleType_ID, Passenger_Count, Customer_ID
 INTO v_status, v_ride_type, v_pax, v_cust
 FROM RideBooking WHERE RideBooking_ID = p_ride_id;
 IF v_found = 0 THEN
 SET p_message = 'Ride booking not found'; LEAVE main_block;
 END IF;
 IF v_status <> 'Requested' THEN
 SET p_message = 'Ride is not in Requested status'; LEAVE main_block;
 END IF;

 SELECT Account_Status INTO v_cstatus FROM Customer WHERE Customer_ID = v_cust;
 IF v_cstatus <> 'Active' THEN
 SET p_message = 'Customer account is not Active'; LEAVE main_block;
 END IF;

 SET v_found = 1;
 SELECT Verification_Status, Driver_Status INTO v_verif, v_dstatus
 FROM Driver WHERE Driver_ID = p_driver_id;
 IF v_found = 0 THEN
 SET p_message = 'Driver not found'; LEAVE main_block;
 END IF;
 IF v_verif <> 'Verified' OR v_dstatus <> 'Active' THEN
 SET p_message = 'Driver must be Verified and Active'; LEAVE main_block;
 END IF;

 SET v_found = 1;
 SELECT VehicleType_ID, Current_Status, Seat_Count INTO v_veh_type, v_vstatus, v_seats
 FROM Vehicle WHERE Vehicle_ID = p_vehicle_id;
 IF v_found = 0 THEN
 SET p_message = 'Vehicle not found'; LEAVE main_block;
 END IF;
 IF v_vstatus <> 'Available' THEN
 SET p_message = 'Vehicle is not Available'; LEAVE main_block;
 END IF;
 IF v_veh_type <> v_ride_type OR v_seats < v_pax THEN
 SET p_message = 'Vehicle type or seats do not match the ride'; LEAVE main_block;
 END IF;

 START TRANSACTION;
 UPDATE RideBooking
 SET Driver_ID = p_driver_id, Vehicle_ID = p_vehicle_id,
 Booking_Status = 'Driver_Assigned'
 WHERE RideBooking_ID = p_ride_id;
 UPDATE Vehicle SET Current_Status = 'Assigned' WHERE Vehicle_ID = p_vehicle_id;
 COMMIT;
 SET p_message = 'Driver and vehicle assigned successfully';
END$$
DELIMITER ;

-- =====================================================================
-- B2 sp_create_rental_booking
-- =====================================================================
DROP PROCEDURE IF EXISTS sp_create_rental_booking;
DELIMITER $$
CREATE PROCEDURE sp_create_rental_booking(
 IN p_customer_id INT,
 IN p_vehicle_id INT,
 IN p_start DATETIME,
 IN p_end DATETIME,
 IN p_pickup_loc INT,
 IN p_return_loc INT,
 IN p_deposit DECIMAL(10,2),
 OUT p_rental_id INT,
 OUT p_total DECIMAL(10,2),
 OUT p_message VARCHAR(150))
main_block: BEGIN
 DECLARE v_cstatus VARCHAR(20);
 DECLARE v_vstatus VARCHAR(20);
 DECLARE v_rate DECIMAL(10,2);
 DECLARE v_total DECIMAL(10,2);
 DECLARE v_bad_city INT DEFAULT 0;
 DECLARE v_msg TEXT;
 DECLARE v_found TINYINT DEFAULT 1;
 DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_found = 0;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION
 BEGIN
 GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
 ROLLBACK;
 SET p_rental_id = NULL;
 SET p_total = NULL;
 SET p_message = CONCAT('Error: ', v_msg);
 END;

 SET p_rental_id = NULL;
 SET p_total = NULL;

 SELECT Account_Status INTO v_cstatus FROM Customer WHERE Customer_ID = p_customer_id;
 IF v_found = 0 THEN
 SET p_message = 'Customer not found'; LEAVE main_block;
 END IF;
 IF v_cstatus <> 'Active' THEN
 SET p_message = 'Customer account is not Active'; LEAVE main_block;
 END IF;

 SET v_found = 1;
 SELECT v.Current_Status, vt.Rental_Rate_Per_Day INTO v_vstatus, v_rate
 FROM Vehicle v JOIN VehicleType vt ON vt.VehicleType_ID = v.VehicleType_ID
 WHERE v.Vehicle_ID = p_vehicle_id;
 IF v_found = 0 THEN
 SET p_message = 'Vehicle not found'; LEAVE main_block;
 END IF;
 IF v_vstatus IN ('Maintenance', 'Inactive') THEN
 SET p_message = 'Vehicle cannot be rented now'; LEAVE main_block;
 END IF;

 IF p_deposit IS NULL OR p_deposit < 0 THEN
 SET p_message = 'Security deposit must be zero or more'; LEAVE main_block;
 END IF;

 SELECT COUNT(*) INTO v_bad_city
 FROM Location l JOIN City c ON c.City_ID = l.City_ID
 WHERE l.Location_ID IN (p_pickup_loc, p_return_loc)
 AND c.Service_Status <> 'Active';
 IF v_bad_city > 0 THEN
 SET p_message = 'Pickup or return location is not in an Active city';
 LEAVE main_block;
 END IF;

 SET v_total = fn_rental_total(p_vehicle_id, p_start, p_end);

 START TRANSACTION;
 INSERT INTO RentalBooking (Customer_ID, Vehicle_ID, Start_DateTime, End_DateTime,
 Rental_Rate, Security_Deposit, Total_Amount, Pickup_Location_ID, Return_Location_ID)
 VALUES (p_customer_id, p_vehicle_id, p_start, p_end,
 v_rate, p_deposit, v_total, p_pickup_loc, p_return_loc);
 SET p_rental_id = LAST_INSERT_ID();
 COMMIT;

 SET p_total = v_total;
 SET p_message = 'Rental booking created successfully';
END$$
DELIMITER ;

-- =====================================================================
-- A1 sp_cursor_complete_charging_billing
-- =====================================================================
DROP PROCEDURE IF EXISTS sp_cursor_complete_charging_billing;
DELIMITER $$
CREATE PROCEDURE sp_cursor_complete_charging_billing(
 IN p_rate_per_kwh DECIMAL(6,2),
 OUT p_processed INT,
 OUT p_skipped INT,
 OUT p_message VARCHAR(150))
BEGIN
 DECLARE v_id INT;
 DECLARE v_start TINYINT;
 DECLARE v_end TINYINT;
 DECLARE v_cap DECIMAL(6,2);
 DECLARE v_kwh DECIMAL(7,2);
 DECLARE v_done TINYINT DEFAULT 0;
 DECLARE v_msg TEXT;
 DECLARE cur_sessions CURSOR FOR
 SELECT cs.ChargingSession_ID, cs.Start_Battery_Percent,
 cs.End_Battery_Percent, v.Battery_Capacity
 FROM ChargingSession cs
 JOIN Vehicle v ON v.Vehicle_ID = cs.Vehicle_ID
 WHERE cs.Session_Status = 'Completed'
 AND cs.Ended_At IS NOT NULL
 AND cs.End_Battery_Percent IS NOT NULL
 AND cs.Energy_KWh IS NULL;
 DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION
 BEGIN
 GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
 ROLLBACK;
 SET p_processed = -1;
 SET p_skipped = -1;
 SET p_message = v_msg;
 END;

 SET p_processed = 0;
 SET p_skipped = 0;

 IF p_rate_per_kwh IS NULL OR p_rate_per_kwh <= 0 THEN
 SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Rate per kWh must be greater than zero';
 END IF;

 START TRANSACTION;
 OPEN cur_sessions;
 read_loop: LOOP
 FETCH cur_sessions INTO v_id, v_start, v_end, v_cap;
 IF v_done = 1 THEN
 LEAVE read_loop;
 END IF;
 IF v_end < v_start THEN
 SET p_skipped = p_skipped + 1;
 ELSE
 SET v_kwh = ROUND(v_cap * (v_end - v_start) / 100, 2);
 UPDATE ChargingSession
 SET Energy_KWh = v_kwh,
 Session_Charge = ROUND(v_kwh * p_rate_per_kwh, 2)
 WHERE ChargingSession_ID = v_id;
 SET p_processed = p_processed + 1;
 END IF;
 END LOOP;
 CLOSE cur_sessions;
 COMMIT;

 SET p_message = CONCAT(p_processed, ' session(s) billed, ', p_skipped, ' skipped');
END$$
DELIMITER ;

-- =====================================================================
-- A2 sp_cursor_cancel_unverified_rentals
-- =====================================================================
DROP PROCEDURE IF EXISTS sp_cursor_cancel_unverified_rentals;
DELIMITER $$
CREATE PROCEDURE sp_cursor_cancel_unverified_rentals(
 IN p_as_of DATETIME,
 OUT p_cancelled INT,
 OUT p_message VARCHAR(150))
BEGIN
 DECLARE v_rental_id INT;
 DECLARE v_done TINYINT DEFAULT 0;
 DECLARE v_msg TEXT;
 DECLARE cur_rentals CURSOR FOR
 SELECT RentalBooking_ID
 FROM RentalBooking
 WHERE Booking_Status = 'Requested'
 AND Verification_Status <> 'Verified'
 AND Start_DateTime < p_as_of;
 DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION
 BEGIN
 GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
 ROLLBACK;
 SET p_cancelled = -1;
 SET p_message = v_msg;
 END;

 SET p_cancelled = 0;

 IF p_as_of IS NULL THEN
 SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Date and time must not be NULL';
 END IF;

 START TRANSACTION;
 OPEN cur_rentals;
 cancel_loop: LOOP
 FETCH cur_rentals INTO v_rental_id;
 IF v_done = 1 THEN
 LEAVE cancel_loop;
 END IF;
 UPDATE RentalBooking
 SET Booking_Status = 'Cancelled'
 WHERE RentalBooking_ID = v_rental_id;
 UPDATE Payment
 SET Payment_Status = 'Failed'
 WHERE RentalBooking_ID = v_rental_id
 AND Payment_Status = 'Initiated';
 SET p_cancelled = p_cancelled + 1;
 END LOOP;
 CLOSE cur_rentals;
 COMMIT;

 SET p_message = CONCAT(p_cancelled, ' rental(s) cancelled');
END$$
DELIMITER ;

-- =====================================================================
-- Check that everything was created
-- =====================================================================
SHOW FUNCTION STATUS WHERE Db = 'margway_db';
SHOW PROCEDURE STATUS WHERE Db = 'margway_db';
SHOW TRIGGERS;
