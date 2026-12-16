-- =====================================================================
-- Margway - Phase 3: CREATE DATABASE and CREATE TABLE statements
-- MySQL 8.0.16 or later
-- =====================================================================
CREATE DATABASE IF NOT EXISTS margway_db;
USE margway_db;

CREATE TABLE City (
 City_ID INT AUTO_INCREMENT PRIMARY KEY,
 City_Name VARCHAR(80) NOT NULL,
 State VARCHAR(80) NOT NULL,
 Country VARCHAR(60) NOT NULL DEFAULT 'India',
 Service_Status ENUM('Active','Paused','Planned') NOT NULL DEFAULT 'Planned',
 CONSTRAINT uq_city UNIQUE (City_Name, State)
);

CREATE TABLE Location (
 Location_ID INT AUTO_INCREMENT PRIMARY KEY,
 Location_Name VARCHAR(120) NOT NULL,
 Address_Line VARCHAR(200) NOT NULL,
 Area VARCHAR(80) NULL,
 City_ID INT NOT NULL,
 Pincode CHAR(6) NULL,
 Latitude DECIMAL(9,6) NULL,
 Longitude DECIMAL(9,6) NULL,
 Location_Type ENUM('Ride Point','Rental Pickup','Rental Return','Other') NOT NULL,
 CONSTRAINT chk_lat CHECK (Latitude IS NULL OR Latitude BETWEEN -90 AND 90),
 CONSTRAINT chk_lon CHECK (Longitude IS NULL OR Longitude BETWEEN -180 AND 180),
 CONSTRAINT fk_loc_city FOREIGN KEY (City_ID) REFERENCES City(City_ID)
);

CREATE TABLE Customer (
 Customer_ID INT AUTO_INCREMENT PRIMARY KEY,
 First_Name VARCHAR(50) NOT NULL,
 Last_Name VARCHAR(50) NOT NULL,
 Email VARCHAR(120) UNIQUE,
 Phone VARCHAR(15) UNIQUE,
 Date_of_Birth DATE NOT NULL,
 Address_Line VARCHAR(200) NULL,
 Area VARCHAR(80) NULL,
 City_ID INT NOT NULL,
 Pincode CHAR(6) NULL,
 Account_Status ENUM('Active','Suspended','Closed') NOT NULL DEFAULT 'Active',
 Created_At DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
 CONSTRAINT chk_cust_contact CHECK (Email IS NOT NULL OR Phone IS NOT NULL),
 CONSTRAINT fk_cust_city FOREIGN KEY (City_ID) REFERENCES City(City_ID)
);

CREATE TABLE Driver (
 Driver_ID INT AUTO_INCREMENT PRIMARY KEY,
 First_Name VARCHAR(50) NOT NULL,
 Last_Name VARCHAR(50) NOT NULL,
 Phone VARCHAR(15) NOT NULL UNIQUE,
 Licence_Number VARCHAR(20) NOT NULL UNIQUE,
 Verification_Status ENUM('Pending','Verified','Rejected') NOT NULL DEFAULT 'Pending',
 Driver_Status ENUM('Active','Inactive','Suspended') NOT NULL DEFAULT 'Inactive',
 Joined_At DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE VehicleType (
 VehicleType_ID INT AUTO_INCREMENT PRIMARY KEY,
 Type_Name VARCHAR(50) NOT NULL UNIQUE,
 Category ENUM('Car','Bike') NOT NULL,
 Fuel_Type VARCHAR(20) NOT NULL DEFAULT 'Electric',
 Base_Fare_Rate DECIMAL(8,2) NOT NULL,
 Rental_Rate_Per_Day DECIMAL(10,2) NOT NULL,
 Passenger_Limit TINYINT NOT NULL,
 CONSTRAINT chk_vt_fuel CHECK (Fuel_Type = 'Electric'),
 CONSTRAINT chk_vt_fare CHECK (Base_Fare_Rate >= 0),
 CONSTRAINT chk_vt_rent CHECK (Rental_Rate_Per_Day >= 0),
 CONSTRAINT chk_vt_pax CHECK (Passenger_Limit > 0)
);

CREATE TABLE Vehicle (
 Vehicle_ID INT AUTO_INCREMENT PRIMARY KEY,
 Registration_No VARCHAR(15) NOT NULL UNIQUE,
 VehicleType_ID INT NOT NULL,
 Make VARCHAR(50) NOT NULL,
 Model VARCHAR(50) NOT NULL,
 Variant VARCHAR(50) NULL,
 Seat_Count TINYINT NOT NULL,
 Battery_Capacity DECIMAL(6,2) NOT NULL,
 Range_KM SMALLINT NOT NULL,
 Current_Status ENUM('Available','Assigned','Rented','Charging','Maintenance','Inactive') NOT NULL DEFAULT 'Available',
 Current_Odometer DECIMAL(9,1) NOT NULL DEFAULT 0,
 CONSTRAINT chk_veh_seat CHECK (Seat_Count > 0),
 CONSTRAINT chk_veh_batt CHECK (Battery_Capacity > 0),
 CONSTRAINT chk_veh_range CHECK (Range_KM > 0),
 CONSTRAINT chk_veh_odo CHECK (Current_Odometer >= 0),
 CONSTRAINT fk_veh_type FOREIGN KEY (VehicleType_ID) REFERENCES VehicleType(VehicleType_ID)
);

CREATE TABLE RideBooking (
 RideBooking_ID INT AUTO_INCREMENT PRIMARY KEY,
 Customer_ID INT NOT NULL,
 Pickup_Location_ID INT NOT NULL,
 Drop_Location_ID INT NOT NULL,
 Requested_Date DATE NOT NULL,
 Requested_Time TIME NOT NULL,
 Passenger_Count TINYINT NOT NULL,
 VehicleType_ID INT NOT NULL,
 Estimated_Distance_KM DECIMAL(7,2) NOT NULL,
 Estimated_Fare DECIMAL(10,2) NOT NULL,
 Driver_ID INT NULL,
 Vehicle_ID INT NULL,
 Booking_Status ENUM('Requested','Driver_Assigned','Confirmed','In_Progress','Completed','Cancelled') NOT NULL DEFAULT 'Requested',
 Final_Fare DECIMAL(10,2) NULL,
 Created_At DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
 Cancelled_At DATETIME NULL,
 CONSTRAINT chk_ride_pax CHECK (Passenger_Count > 0),
 CONSTRAINT chk_ride_dist CHECK (Estimated_Distance_KM >= 0),
 CONSTRAINT chk_ride_est CHECK (Estimated_Fare >= 0),
 CONSTRAINT chk_ride_final CHECK (Final_Fare IS NULL OR Final_Fare >= 0),
 CONSTRAINT chk_ride_loc CHECK (Pickup_Location_ID <> Drop_Location_ID),
 CONSTRAINT chk_ride_assign CHECK (Booking_Status NOT IN ('In_Progress','Completed') OR (Driver_ID IS NOT NULL AND Vehicle_ID IS NOT NULL)),
 CONSTRAINT chk_ride_cancel CHECK (Cancelled_At IS NULL OR Booking_Status = 'Cancelled'),
 CONSTRAINT fk_ride_cust FOREIGN KEY (Customer_ID) REFERENCES Customer(Customer_ID),
 CONSTRAINT fk_ride_pick FOREIGN KEY (Pickup_Location_ID) REFERENCES Location(Location_ID),
 CONSTRAINT fk_ride_drop FOREIGN KEY (Drop_Location_ID) REFERENCES Location(Location_ID),
 CONSTRAINT fk_ride_type FOREIGN KEY (VehicleType_ID) REFERENCES VehicleType(VehicleType_ID),
 CONSTRAINT fk_ride_drv FOREIGN KEY (Driver_ID) REFERENCES Driver(Driver_ID),
 CONSTRAINT fk_ride_veh FOREIGN KEY (Vehicle_ID) REFERENCES Vehicle(Vehicle_ID)
);

CREATE TABLE RentalBooking (
 RentalBooking_ID INT AUTO_INCREMENT PRIMARY KEY,
 Customer_ID INT NOT NULL,
 Vehicle_ID INT NOT NULL,
 Start_DateTime DATETIME NOT NULL,
 End_DateTime DATETIME NOT NULL,
 Rental_Rate DECIMAL(10,2) NOT NULL,
 Security_Deposit DECIMAL(10,2) NOT NULL,
 Deposit_Status ENUM('Pending','Held','Refunded','Forfeited') NOT NULL DEFAULT 'Pending',
 Total_Amount DECIMAL(10,2) NOT NULL,
 Pickup_Location_ID INT NOT NULL,
 Return_Location_ID INT NOT NULL,
 Verification_Status ENUM('Pending','Verified','Rejected') NOT NULL DEFAULT 'Pending',
 Booking_Status ENUM('Requested','Verified','Confirmed','Active','Returned','Cancelled') NOT NULL DEFAULT 'Requested',
 Pickup_Condition VARCHAR(255) NULL,
 Return_Condition VARCHAR(255) NULL,
 Created_At DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
 CONSTRAINT chk_rent_dates CHECK (End_DateTime > Start_DateTime),
 CONSTRAINT chk_rent_rate CHECK (Rental_Rate >= 0),
 CONSTRAINT chk_rent_dep CHECK (Security_Deposit >= 0),
 CONSTRAINT chk_rent_total CHECK (Total_Amount >= 0),
 CONSTRAINT chk_rent_verif CHECK (Booking_Status NOT IN ('Confirmed','Active') OR Verification_Status = 'Verified'),
 CONSTRAINT fk_rent_cust FOREIGN KEY (Customer_ID) REFERENCES Customer(Customer_ID),
 CONSTRAINT fk_rent_veh FOREIGN KEY (Vehicle_ID) REFERENCES Vehicle(Vehicle_ID),
 CONSTRAINT fk_rent_pick FOREIGN KEY (Pickup_Location_ID) REFERENCES Location(Location_ID),
 CONSTRAINT fk_rent_ret FOREIGN KEY (Return_Location_ID) REFERENCES Location(Location_ID)
);

CREATE TABLE Payment (
 Payment_ID INT AUTO_INCREMENT PRIMARY KEY,
 Customer_ID INT NOT NULL,
 RideBooking_ID INT NULL,
 RentalBooking_ID INT NULL,
 Amount DECIMAL(10,2) NOT NULL,
 Payment_Method ENUM('UPI','Card','NetBanking','Wallet','Cash') NOT NULL,
 Payment_Status ENUM('Initiated','Successful','Failed','Refunded','Partially_Refunded') NOT NULL DEFAULT 'Initiated',
 Transaction_Reference VARCHAR(60) UNIQUE,
 Paid_At DATETIME NULL,
 CONSTRAINT chk_pay_amt CHECK (Amount > 0),
 CONSTRAINT chk_pay_one CHECK ((RideBooking_ID IS NULL) <> (RentalBooking_ID IS NULL)),
 CONSTRAINT fk_pay_cust FOREIGN KEY (Customer_ID) REFERENCES Customer(Customer_ID),
 CONSTRAINT fk_pay_ride FOREIGN KEY (RideBooking_ID) REFERENCES RideBooking(RideBooking_ID),
 CONSTRAINT fk_pay_rent FOREIGN KEY (RentalBooking_ID) REFERENCES RentalBooking(RentalBooking_ID)
);

CREATE TABLE ChargingStation (
 Station_ID INT AUTO_INCREMENT PRIMARY KEY,
 Station_Name VARCHAR(100) NOT NULL,
 Location_ID INT NOT NULL,
 Operator_Name VARCHAR(100) NOT NULL,
 Charging_Speed DECIMAL(6,1) NOT NULL,
 Availability_Status ENUM('Available','Occupied','Offline','Maintenance') NOT NULL DEFAULT 'Available',
 Contact_Info VARCHAR(100) NULL,
 CONSTRAINT chk_stn_speed CHECK (Charging_Speed > 0),
 CONSTRAINT fk_stn_loc FOREIGN KEY (Location_ID) REFERENCES Location(Location_ID)
);

CREATE TABLE ChargingStation_Connector (
 Station_ID INT NOT NULL,
 Connector_Type VARCHAR(30) NOT NULL,
 PRIMARY KEY (Station_ID, Connector_Type),
 CONSTRAINT fk_conn_stn FOREIGN KEY (Station_ID) REFERENCES ChargingStation(Station_ID)
);

CREATE TABLE ChargingSession (
 ChargingSession_ID INT AUTO_INCREMENT PRIMARY KEY,
 Station_ID INT NOT NULL,
 Vehicle_ID INT NOT NULL,
 Started_At DATETIME NOT NULL,
 Ended_At DATETIME NULL,
 Start_Battery_Percent TINYINT NOT NULL,
 End_Battery_Percent TINYINT NULL,
 Energy_KWh DECIMAL(7,2) NULL,
 Session_Charge DECIMAL(10,2) NULL,
 Session_Status ENUM('Active','Completed','Interrupted','Cancelled') NOT NULL DEFAULT 'Active',
 CONSTRAINT chk_ses_start CHECK (Start_Battery_Percent BETWEEN 0 AND 100),
 CONSTRAINT chk_ses_end CHECK (End_Battery_Percent IS NULL OR End_Battery_Percent BETWEEN 0 AND 100),
 CONSTRAINT chk_ses_kwh CHECK (Energy_KWh IS NULL OR Energy_KWh >= 0),
 CONSTRAINT chk_ses_chg CHECK (Session_Charge IS NULL OR Session_Charge >= 0),
 CONSTRAINT chk_ses_time CHECK (Ended_At IS NULL OR Ended_At > Started_At),
 CONSTRAINT fk_ses_stn FOREIGN KEY (Station_ID) REFERENCES ChargingStation(Station_ID),
 CONSTRAINT fk_ses_veh FOREIGN KEY (Vehicle_ID) REFERENCES Vehicle(Vehicle_ID)
);

CREATE TABLE Review (
 Review_ID INT AUTO_INCREMENT PRIMARY KEY,
 Customer_ID INT NOT NULL,
 RideBooking_ID INT NOT NULL UNIQUE,
 Rating TINYINT NOT NULL,
 Review_Text VARCHAR(500) NULL,
 Submitted_At DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
 CONSTRAINT chk_rev_rating CHECK (Rating BETWEEN 1 AND 5),
 CONSTRAINT fk_rev_cust FOREIGN KEY (Customer_ID) REFERENCES Customer(Customer_ID),
 CONSTRAINT fk_rev_ride FOREIGN KEY (RideBooking_ID) REFERENCES RideBooking(RideBooking_ID)
);
