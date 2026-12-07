-- ============================================================
-- HOTEL ROOM RESERVATION SYSTEM
-- Includes:
-- 11 tables
-- 7 indexes 
-- 2 functions
-- 7 triggers
-- 8 views
-- 10 stored procedures
-- 12 required SQL questions/queries
-- Success and failure test cases
--
-- Business rules:
-- Check-in time: 12:00 PM
-- Check-out time: 11:00 AM
-- Weekend rate increase: 20%
-- Cancellation within 24 hours: first-night penalty
-- Maintenance rooms cannot be booked
-- Reservation dates use [check_in, check_out)
-- Seasonal rate valid_to is exclusive
-- Tax rate: illustrative 10%
-- ============================================================


-- ============================================================
-- 1. DATABASE CREATION
-- ============================================================

DROP DATABASE IF EXISTS hotel_reservation_db;

CREATE DATABASE hotel_reservation_db
CHARACTER SET utf8mb4
COLLATE utf8mb4_unicode_ci;

USE hotel_reservation_db;


-- ============================================================
-- 2. TABLE CREATION
-- ============================================================


-- 2.1 ROOM TYPES

CREATE TABLE room_types (
    type_id INT PRIMARY KEY AUTO_INCREMENT,
    type_name VARCHAR(50) NOT NULL UNIQUE,
    description VARCHAR(200),
    base_rate DECIMAL(10,2) NOT NULL,
    capacity INT NOT NULL,

    CONSTRAINT chk_room_type_rate
        CHECK (base_rate >= 0),

    CONSTRAINT chk_room_type_capacity
        CHECK (capacity > 0)
) ENGINE=InnoDB;


-- 2.2 ROOMS

CREATE TABLE rooms (
    room_id INT PRIMARY KEY AUTO_INCREMENT,
    room_number VARCHAR(10) NOT NULL UNIQUE,
    type_id INT NOT NULL,
    floor_number INT,

    status ENUM(
        'Available',
        'Occupied',
        'Cleaning',
        'Maintenance'
    ) NOT NULL DEFAULT 'Available',

    CONSTRAINT fk_rooms_type
        FOREIGN KEY (type_id)
        REFERENCES room_types(type_id),

    INDEX idx_room_type_status (type_id, status)
) ENGINE=InnoDB;


-- 2.3 GUESTS

CREATE TABLE guests (
    guest_id INT PRIMARY KEY AUTO_INCREMENT,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50),
    email VARCHAR(100) UNIQUE,
    phone VARCHAR(20),
    address VARCHAR(200),

    registration_date DATE NOT NULL DEFAULT (CURRENT_DATE)
) ENGINE=InnoDB;


-- 2.4 RESERVATIONS

CREATE TABLE reservations (
    reservation_id INT PRIMARY KEY AUTO_INCREMENT,
    guest_id INT NOT NULL,
    room_id INT NOT NULL,

    check_in DATE NOT NULL,
    check_out DATE NOT NULL,

    booking_date DATE NOT NULL DEFAULT (CURRENT_DATE),
    guests_count INT NOT NULL DEFAULT 1,

    status ENUM(
        'Pending',
        'Confirmed',
        'Checked-In',
        'Completed',
        'Cancelled'
    ) NOT NULL DEFAULT 'Pending',

    cancelled_at DATETIME NULL,
    cancellation_penalty DECIMAL(10,2) NOT NULL DEFAULT 0,

    CONSTRAINT fk_res_guest
        FOREIGN KEY (guest_id)
        REFERENCES guests(guest_id),

    CONSTRAINT fk_res_room
        FOREIGN KEY (room_id)
        REFERENCES rooms(room_id),

    CONSTRAINT chk_res_dates
        CHECK (check_out > check_in),

    CONSTRAINT chk_res_guests
        CHECK (guests_count > 0),

    CONSTRAINT chk_res_penalty
        CHECK (cancellation_penalty >= 0),

    INDEX idx_reservation_room_dates
        (room_id, check_in, check_out),

    INDEX idx_reservation_guest_status
        (guest_id, status)
) ENGINE=InnoDB;


-- 2.5 CHECK-INS AND CHECK-OUTS

CREATE TABLE check_ins (
    checkin_id INT PRIMARY KEY AUTO_INCREMENT,

    reservation_id INT NOT NULL UNIQUE,

    actual_checkin DATETIME NULL,
    actual_checkout DATETIME NULL,

    status ENUM(
        'Checked-In',
        'Checked-Out'
    ) NOT NULL DEFAULT 'Checked-In',

    CONSTRAINT fk_checkin_res
        FOREIGN KEY (reservation_id)
        REFERENCES reservations(reservation_id)
) ENGINE=InnoDB;


-- 2.6 SERVICES

CREATE TABLE services (
    service_id INT PRIMARY KEY AUTO_INCREMENT,
    service_name VARCHAR(100) NOT NULL UNIQUE,
    price DECIMAL(10,2) NOT NULL,

    CONSTRAINT chk_service_price
        CHECK (price >= 0)
) ENGINE=InnoDB;


-- 2.7 INVOICES

CREATE TABLE invoices (
    invoice_id INT PRIMARY KEY AUTO_INCREMENT,

    reservation_id INT NOT NULL UNIQUE,
    guest_id INT NOT NULL,

    room_charge DECIMAL(10,2) NOT NULL DEFAULT 0,
    service_charge DECIMAL(10,2) NOT NULL DEFAULT 0,
    tax_amount DECIMAL(10,2) NOT NULL DEFAULT 0,
    discount DECIMAL(10,2) NOT NULL DEFAULT 0,

    total_amount DECIMAL(10,2) NOT NULL DEFAULT 0,
    paid_amount DECIMAL(10,2) NOT NULL DEFAULT 0,

    status ENUM(
        'Unpaid',
        'Partially Paid',
        'Paid'
    ) NOT NULL DEFAULT 'Unpaid',

    invoice_date DATE NOT NULL DEFAULT (CURRENT_DATE),

    CONSTRAINT fk_invoice_res
        FOREIGN KEY (reservation_id)
        REFERENCES reservations(reservation_id),

    CONSTRAINT fk_invoice_guest
        FOREIGN KEY (guest_id)
        REFERENCES guests(guest_id),

    CONSTRAINT chk_invoice_charges
        CHECK (
            room_charge >= 0
            AND service_charge >= 0
            AND tax_amount >= 0
            AND discount >= 0
        ),

    CONSTRAINT chk_invoice_amounts
        CHECK (
            total_amount >= 0
            AND paid_amount >= 0
        ),

    INDEX idx_invoice_guest_status
        (guest_id, status)
) ENGINE=InnoDB;


-- 2.8 SERVICE ORDERS

CREATE TABLE service_orders (
    order_id INT PRIMARY KEY AUTO_INCREMENT,

    reservation_id INT NOT NULL,
    service_id INT NOT NULL,

    quantity INT NOT NULL DEFAULT 1,
    unit_price DECIMAL(10,2) NOT NULL,

    order_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

    amount DECIMAL(10,2)
        GENERATED ALWAYS AS (quantity * unit_price) STORED,

    CONSTRAINT fk_service_order_res
        FOREIGN KEY (reservation_id)
        REFERENCES reservations(reservation_id),

    CONSTRAINT fk_service_order_service
        FOREIGN KEY (service_id)
        REFERENCES services(service_id),

    CONSTRAINT chk_service_order_values
        CHECK (quantity > 0 AND unit_price >= 0),

    INDEX idx_service_reservation (reservation_id)
) ENGINE=InnoDB;


-- 2.9 PAYMENTS

CREATE TABLE payments (
    payment_id INT PRIMARY KEY AUTO_INCREMENT,

    invoice_id INT NOT NULL,

    payment_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

    amount DECIMAL(10,2) NOT NULL,

    payment_method ENUM(
        'Cash',
        'Card',
        'UPI',
        'Net Banking'
    ) NOT NULL,

    payment_type ENUM(
        'Payment',
        'Refund'
    ) NOT NULL DEFAULT 'Payment',

    status ENUM(
        'Successful',
        'Failed',
        'Pending'
    ) NOT NULL DEFAULT 'Successful',

    CONSTRAINT fk_payment_invoice
        FOREIGN KEY (invoice_id)
        REFERENCES invoices(invoice_id),

    CONSTRAINT chk_payment_amount
        CHECK (amount > 0),

    INDEX idx_payment_invoice_date
        (invoice_id, payment_date)
) ENGINE=InnoDB;


-- 2.10 SEASONAL RATES

CREATE TABLE rates (
    rate_id INT PRIMARY KEY AUTO_INCREMENT,

    room_type_id INT NOT NULL,

    valid_from DATE NOT NULL,
    valid_to DATE NOT NULL,

    nightly_rate DECIMAL(10,2) NOT NULL,

    rate_description VARCHAR(100),

    CONSTRAINT fk_rate_type
        FOREIGN KEY (room_type_id)
        REFERENCES room_types(type_id),

    CONSTRAINT chk_rate_dates
        CHECK (valid_to > valid_from),

    CONSTRAINT chk_nightly_rate
        CHECK (nightly_rate >= 0),

    INDEX idx_rate_type_dates
        (room_type_id, valid_from, valid_to)
) ENGINE=InnoDB;


-- 2.11 HOUSEKEEPING TASKS

CREATE TABLE housekeeping_tasks (
    task_id INT PRIMARY KEY AUTO_INCREMENT,

    room_id INT NOT NULL,

    task_date DATE NOT NULL,

    priority ENUM(
        'Low',
        'Medium',
        'High'
    ) NOT NULL DEFAULT 'Medium',

    status ENUM(
        'Pending',
        'In Progress',
        'Completed'
    ) NOT NULL DEFAULT 'Pending',

    assigned_staff VARCHAR(100),

    CONSTRAINT fk_housekeeping_room
        FOREIGN KEY (room_id)
        REFERENCES rooms(room_id),

    INDEX idx_housekeeping_status_room
        (status, room_id)
) ENGINE=InnoDB;


-- ============================================================
-- 3. SAMPLE DATA
-- ============================================================


-- 3.1 ROOM TYPES

INSERT INTO room_types
(type_id, type_name, description, base_rate, capacity)
VALUES
(1, 'Standard', 'Comfortable standard room', 2000, 2),
(2, 'Deluxe', 'Deluxe room with extra facilities', 3500, 3),
(3, 'Suite', 'Large luxury suite', 6000, 4);


-- 3.2 ROOMS

INSERT INTO rooms
(room_id, room_number, type_id, floor_number, status)
VALUES
(101, '101', 1, 1, 'Available'),
(102, '102', 1, 1, 'Available'),
(103, '201', 2, 2, 'Available'),
(104, '202', 2, 2, 'Available'),
(105, '301', 3, 3, 'Available'),
(106, '302', 3, 3, 'Maintenance');


-- 3.3 GUESTS

INSERT INTO guests
(guest_id, first_name, last_name, email, phone, address)
VALUES
(1, 'Rahul', 'Kumar', 'rahul@example.com', '9876543210', 'Hyderabad'),
(2, 'Priya', 'Sharma', 'priya@example.com', '9876543211', 'Vijayawada'),
(3, 'Arjun', 'Reddy', 'arjun@example.com', '9876543212', 'Bhimavaram'),
(4, 'Sneha', 'Patel', 'sneha@example.com', '9876543213', 'Bengaluru'),
(5, 'Kiran', 'Rao', 'kiran@example.com', '9876543214', 'Chennai'),
(6, 'Ananya', 'Das', 'ananya@example.com', '9876543215', 'Visakhapatnam');


-- 3.4 RESERVATIONS

INSERT INTO reservations
(
    reservation_id,
    guest_id,
    room_id,
    check_in,
    check_out,
    booking_date,
    guests_count,
    status
)
VALUES
(1001, 1, 101, '2026-10-20', '2026-10-22', '2026-10-01', 2, 'Completed'),
(1002, 1, 102, '2026-10-25', '2026-10-27', '2026-10-05', 2, 'Completed'),
(1003, 1, 103, '2026-11-01', '2026-11-03', '2026-10-15', 2, 'Completed'),
(1004, 1, 101, '2026-11-05', '2026-11-07', '2026-10-20', 2, 'Completed'),
(1005, 1, 104, '2026-11-10', '2026-11-12', '2026-10-25', 2, 'Completed'),
(1006, 2, 102, '2026-11-03', '2026-11-05', '2026-10-22', 2, 'Completed'),
(1007, 2, 102, '2026-11-06', '2026-11-08', '2026-10-25', 2, 'Completed'),
(1008, 3, 105, '2026-11-12', '2026-11-14', '2026-10-30', 3, 'Completed'),
(1009, 3, 105, '2026-11-17', '2026-11-19', '2026-11-01', 3, 'Confirmed'),
(1010, 4, 103, '2026-11-18', '2026-11-21', '2026-11-05', 2, 'Confirmed'),
(1011, 5, 104, '2026-11-20', '2026-11-23', '2026-11-06', 2, 'Confirmed'),
(1012, 6, 105, '2026-11-22', '2026-11-25', '2026-11-08', 3, 'Confirmed'),
(1013, 6, 101, '2026-11-17', '2026-11-19', '2026-11-10', 2, 'Cancelled'),
(1014, 4, 102, '2026-11-18', '2026-11-20', '2026-11-10', 2, 'Confirmed'),
(1015, 5, 104, '2026-11-24', '2026-11-26', '2026-11-10', 2, 'Confirmed'),
(1016, 6, 101, '2026-11-20', '2026-11-23', '2026-11-10', 2, 'Confirmed'),
(1017, 2, 103, '2026-11-24', '2026-11-26', '2026-11-10', 2, 'Confirmed'),
(1018, 3, 103, '2026-11-27', '2026-11-29', '2026-11-12', 2, 'Confirmed');


-- 3.5 CHECK-IN RECORDS

INSERT INTO check_ins
(
    checkin_id,
    reservation_id,
    actual_checkin,
    actual_checkout,
    status
)
VALUES
(1, 1001, '2026-10-20 12:00:00', '2026-10-22 11:00:00', 'Checked-Out'),
(2, 1002, '2026-10-25 12:00:00', '2026-10-27 11:00:00', 'Checked-Out'),
(3, 1003, '2026-11-01 12:00:00', '2026-11-03 11:00:00', 'Checked-Out'),
(4, 1004, '2026-11-05 12:00:00', '2026-11-07 11:00:00', 'Checked-Out'),
(5, 1005, '2026-11-10 12:00:00', '2026-11-12 11:00:00', 'Checked-Out'),
(6, 1006, '2026-11-03 12:00:00', '2026-11-05 11:00:00', 'Checked-Out'),
(7, 1007, '2026-11-08 12:00:00', '2026-11-10 11:00:00', 'Checked-Out'),
(8, 1008, '2026-11-12 12:00:00', '2026-11-14 11:00:00', 'Checked-Out');


-- 3.6 SERVICES

INSERT INTO services
(service_id, service_name, price)
VALUES
(1, 'Room Service', 300),
(2, 'Laundry', 200),
(3, 'Breakfast', 250),
(4, 'Airport Pickup', 800),
(5, 'Extra Bed', 500);


-- 3.7 SERVICE ORDERS

INSERT INTO service_orders
(order_id, reservation_id, service_id, quantity, unit_price)
VALUES
(1, 1001, 1, 2, 300),
(2, 1001, 3, 2, 250),
(3, 1002, 2, 3, 200),
(4, 1003, 1, 1, 300),
(5, 1003, 4, 1, 800),
(6, 1004, 3, 2, 250),
(7, 1005, 2, 2, 200),
(8, 1006, 1, 2, 300),
(9, 1007, 5, 1, 500),
(10, 1008, 4, 1, 800);


-- 3.8 INVOICES

INSERT INTO invoices
(
    invoice_id,
    reservation_id,
    guest_id,
    room_charge,
    service_charge,
    tax_amount,
    discount,
    total_amount,
    paid_amount,
    status,
    invoice_date
)
VALUES
(1, 1001, 1, 4000, 1100, 510, 0, 5610, 5610, 'Paid', '2026-10-22'),
(2, 1002, 1, 4400, 600, 500, 0, 5500, 5500, 'Paid', '2026-10-27'),
(3, 1003, 1, 8360, 1100, 946, 0, 10406, 10406, 'Paid', '2026-11-03'),
(4, 1004, 1, 4400, 500, 490, 0, 5390, 5390, 'Paid', '2026-11-07'),
(5, 1005, 1, 7600, 400, 800, 0, 8800, 8800, 'Paid', '2026-11-12'),
(6, 1006, 2, 4400, 600, 500, 0, 5500, 5500, 'Paid', '2026-11-05'),
(7, 1007, 2, 4840, 500, 534, 0, 5874, 5874, 'Paid', '2026-11-10'),
(8, 1008, 3, 13000, 800, 1380, 0, 15180, 15180, 'Paid', '2026-11-14'),
(9, 1014, 4, 5200, 0, 520, 0, 5720, 5720, 'Paid', '2026-11-17');


-- 3.9 PAYMENTS

INSERT INTO payments
(
    payment_id,
    invoice_id,
    amount,
    payment_method,
    payment_type,
    status,
    payment_date
)
VALUES
(1, 1, 5610, 'UPI', 'Payment', 'Successful', '2026-10-22 11:00:00'),
(2, 2, 5500, 'Card', 'Payment', 'Successful', '2026-10-27 11:00:00'),
(3, 3, 10406, 'Cash', 'Payment', 'Successful', '2026-11-03 11:00:00'),
(4, 4, 5390, 'UPI', 'Payment', 'Successful', '2026-11-07 11:00:00'),
(5, 5, 8800, 'Card', 'Payment', 'Successful', '2026-11-12 11:00:00'),
(6, 6, 5500, 'UPI', 'Payment', 'Successful', '2026-11-05 11:00:00'),
(7, 7, 5874, 'Cash', 'Payment', 'Successful', '2026-11-10 11:00:00'),
(8, 8, 15180, 'Card', 'Payment', 'Successful', '2026-11-14 11:00:00'),
(9, 9, 5720, 'UPI', 'Payment', 'Successful', '2026-11-17 10:00:00');


-- 3.10 SEASONAL RATES

INSERT INTO rates
(
    rate_id,
    room_type_id,
    valid_from,
    valid_to,
    nightly_rate,
    rate_description
)
VALUES
(1, 1, '2026-10-01', '2026-11-01', 2000, 'October Standard'),
(2, 1, '2026-11-01', '2026-11-18', 2200, 'November Standard - first period'),
(3, 1, '2026-11-18', '2026-12-01', 2600, 'November Standard - revised rate'),
(4, 2, '2026-10-01', '2026-11-01', 3500, 'October Deluxe'),
(5, 2, '2026-11-01', '2026-12-01', 3800, 'November Deluxe'),
(6, 3, '2026-10-01', '2026-11-01', 6000, 'October Suite'),
(7, 3, '2026-11-01', '2026-12-01', 6500, 'November Suite');


-- 3.11 HOUSEKEEPING TASKS

INSERT INTO housekeeping_tasks
(
    task_id,
    room_id,
    task_date,
    priority,
    status,
    assigned_staff
)
VALUES
(1, 101, '2026-11-07', 'High', 'Completed', 'Ramesh'),
(2, 102, '2026-11-05', 'Medium', 'Completed', 'Suresh'),
(3, 103, '2026-11-03', 'High', 'Completed', 'Ravi'),
(4, 104, '2026-11-12', 'High', 'Pending', 'Kiran'),
(5, 105, '2026-11-14', 'Medium', 'Pending', 'Anil');


-- ============================================================
-- 4. FUNCTIONS
-- ============================================================

DELIMITER $$


-- FUNCTION 1: CALCULATE NUMBER OF NIGHTS

CREATE FUNCTION fn_nights(
    p_check_in DATE,
    p_check_out DATE
)
RETURNS INT
DETERMINISTIC
NO SQL
BEGIN
    RETURN DATEDIFF(p_check_out, p_check_in);
END$$


-- FUNCTION 2: CALCULATE BASE ROOM CHARGE

DELIMITER $$

DROP FUNCTION IF EXISTS fn_room_charge$$

CREATE FUNCTION fn_room_charge(
    p_room_id INT,
    p_nights INT
)
RETURNS DECIMAL(10,2)
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_rate DECIMAL(10,2) DEFAULT 0.00;

    SELECT COALESCE(rt.base_rate, 0.00)
    INTO v_rate
    FROM rooms AS rm
    INNER JOIN room_types AS rt
        ON rm.type_id = rt.type_id
    WHERE rm.room_id = p_room_id
    LIMIT 1;

    RETURN v_rate * GREATEST(COALESCE(p_nights, 0), 0);
END$$

DELIMITER ;


-- ============================================================
-- 5. SEVEN TRIGGERS
-- ============================================================

DELIMITER $$


-- TRIGGER 1: VALIDATE RESERVATION INSERT

CREATE TRIGGER trg_reservation_validate_insert
BEFORE INSERT ON reservations
FOR EACH ROW
BEGIN
    DECLARE v_capacity INT DEFAULT 0;
    DECLARE v_room_status VARCHAR(30);

    SELECT rt.capacity, rm.status
    INTO v_capacity, v_room_status
    FROM rooms rm
    INNER JOIN room_types rt
        ON rt.type_id = rm.type_id
    WHERE rm.room_id = NEW.room_id;

    IF NEW.check_out <= NEW.check_in THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Invalid reservation dates';
    END IF;

    IF NEW.guests_count > v_capacity THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Guest count exceeds room capacity';
    END IF;

    IF NEW.status <> 'Cancelled' THEN

        IF v_room_status = 'Maintenance' THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Room is under maintenance';
        END IF;

        IF EXISTS (
            SELECT 1
            FROM reservations r
            WHERE r.room_id = NEW.room_id
              AND r.status <> 'Cancelled'
              AND NEW.check_in < r.check_out
              AND NEW.check_out > r.check_in
        ) THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Room is already reserved for these dates';
        END IF;

    END IF;
END$$


-- TRIGGER 2: VALIDATE RESERVATION UPDATE

USE hotel_reservation_db;

DELIMITER $$

DROP TRIGGER IF EXISTS trg_reservation_validate_insert$$

CREATE TRIGGER trg_reservation_validate_insert
BEFORE INSERT ON reservations
FOR EACH ROW
BEGIN
    DECLARE v_capacity INT DEFAULT 0;
    DECLARE v_room_status VARCHAR(30);

    -- Validate that the room exists and retrieve its capacity and status
    SELECT rt.capacity, rm.status
    INTO v_capacity, v_room_status
    FROM rooms AS rm
    INNER JOIN room_types AS rt
        ON rt.type_id = rm.type_id
    WHERE rm.room_id = NEW.room_id;

    -- Validate reservation dates
    IF NEW.check_in IS NULL
       OR NEW.check_out IS NULL
       OR NEW.check_out <= NEW.check_in THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Invalid reservation dates';
    END IF;

    -- Validate guest count
    IF NEW.guests_count IS NULL
       OR NEW.guests_count <= 0
       OR NEW.guests_count > v_capacity THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Invalid guest count or room capacity exceeded';
    END IF;

    -- Validate room availability
    IF NEW.status IS NULL OR NEW.status <> 'Cancelled' THEN

        IF v_room_status = 'Maintenance' THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Room is under maintenance';
        END IF;

        -- Prevent overlapping reservations
        IF EXISTS (
            SELECT 1
            FROM reservations AS r
            WHERE r.room_id = NEW.room_id
              AND r.status <> 'Cancelled'
              AND NEW.check_in < r.check_out
              AND NEW.check_out > r.check_in
        ) THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Room is already reserved for these dates';
        END IF;

    END IF;
END$$

DELIMITER ;
-- TRIGGER 3: UPDATE ROOM STATUS AFTER CHECK-IN

USE hotel_reservation_db;

DELIMITER $$

DROP TRIGGER IF EXISTS trg_checkin_room_occupied$$

CREATE TRIGGER trg_checkin_room_occupied
AFTER INSERT ON check_ins
FOR EACH ROW
BEGIN
    IF NEW.status = 'Checked-In' THEN

        -- Update the room status to Occupied
        UPDATE rooms AS rm
        INNER JOIN reservations AS r
            ON r.room_id = rm.room_id
        SET rm.status = 'Occupied'
        WHERE r.reservation_id = NEW.reservation_id;

        -- Update the reservation status
        UPDATE reservations
        SET status = 'Checked-In'
        WHERE reservation_id = NEW.reservation_id;

    END IF;
END$$

DELIMITER ;

-- TRIGGER 4: UPDATE ROOM STATUS AFTER CHECK-OUT

USE hotel_reservation_db;

DELIMITER $$

-- TRIGGER 4: UPDATE ROOM STATUS AFTER CHECKOUT

USE hotel_reservation_db;

DELIMITER $$

DROP TRIGGER IF EXISTS trg_checkout_room_cleaning$$

CREATE TRIGGER trg_checkout_room_cleaning
AFTER UPDATE ON check_ins
FOR EACH ROW
BEGIN
    IF NEW.status = 'Checked-Out'
       AND OLD.status <> 'Checked-Out' THEN

        -- Change room status to Cleaning
        UPDATE rooms AS rm
        INNER JOIN reservations AS r
            ON r.room_id = rm.room_id
        SET rm.status = 'Cleaning'
        WHERE r.reservation_id = NEW.reservation_id;

        -- Change reservation status to Completed
        UPDATE reservations
        SET status = 'Completed'
        WHERE reservation_id = NEW.reservation_id;

    END IF;
END$$

DELIMITER ;

-- TRIGGER 5: CREATE HOUSEKEEPING TASK WHEN ROOM BECOMES CLEANING

USE hotel_reservation_db;

DELIMITER $$

DROP TRIGGER IF EXISTS trg_room_create_housekeeping$$

CREATE TRIGGER trg_room_create_housekeeping
AFTER UPDATE ON rooms
FOR EACH ROW
BEGIN
    IF NEW.status = 'Cleaning'
       AND OLD.status <> 'Cleaning' THEN

        -- Check whether an active housekeeping task already exists
        IF NOT EXISTS (
            SELECT 1
            FROM housekeeping_tasks AS ht
            WHERE ht.room_id = NEW.room_id
              AND ht.task_date = CURDATE()
              AND ht.status IN ('Pending', 'In Progress')
        ) THEN

            -- Create a new housekeeping task
            INSERT INTO housekeeping_tasks (
                room_id,
                task_date,
                priority,
                status
            )
            VALUES (
                NEW.room_id,
                CURDATE(),
                'High',
                'Pending'
            );

        END IF;

    END IF;
END$$

DELIMITER ;

-- TRIGGER 6: UPDATE INVOICE AFTER SERVICE ORDER
USE hotel_reservation_db;

DELIMITER $$

DROP TRIGGER IF EXISTS trg_service_order_invoice$$

CREATE TRIGGER trg_service_order_invoice
AFTER INSERT ON service_orders
FOR EACH ROW
BEGIN

    -- Validate service order amount
    IF NEW.amount IS NULL OR NEW.amount <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Service order amount must be greater than zero';
    END IF;

    -- Update the corresponding invoice
    UPDATE invoices
    SET
        service_charge = COALESCE(service_charge, 0) + NEW.amount,

        tax_amount = COALESCE(tax_amount, 0)
                     + ROUND(NEW.amount * 0.10, 2),

        total_amount = COALESCE(total_amount, 0)
                       + NEW.amount
                       + ROUND(NEW.amount * 0.10, 2)

    WHERE reservation_id = NEW.reservation_id;

    -- Check whether an invoice exists
    IF ROW_COUNT() = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'No invoice found for this reservation';
    END IF;

END$$

DELIMITER ;

-- TRIGGER 7: UPDATE INVOICE AFTER PAYMENT OR REFUND
USE hotel_reservation_db;

DELIMITER $$

DROP TRIGGER IF EXISTS trg_payment_update_invoice$$

CREATE TRIGGER trg_payment_update_invoice
AFTER INSERT ON payments
FOR EACH ROW
BEGIN

    IF NEW.status = 'Successful' THEN

        -- Validate payment amount
        IF NEW.amount IS NULL OR NEW.amount <= 0 THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Payment or refund amount must be positive';
        END IF;

        -- Validate payment type
        IF NEW.payment_type NOT IN ('Payment', 'Refund') THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Invalid payment type';
        END IF;

        -- Process payment
        IF NEW.payment_type = 'Payment' THEN

            UPDATE invoices
            SET
                paid_amount = COALESCE(paid_amount, 0) + NEW.amount,

                status = CASE
                    WHEN COALESCE(paid_amount, 0) + NEW.amount >= total_amount
                        THEN 'Paid'
                    WHEN COALESCE(paid_amount, 0) + NEW.amount > 0
                        THEN 'Partially Paid'
                    ELSE 'Unpaid'
                END

            WHERE invoice_id = NEW.invoice_id;

        -- Process refund
        ELSEIF NEW.payment_type = 'Refund' THEN

            UPDATE invoices
            SET
                paid_amount = GREATEST(
                    COALESCE(paid_amount, 0) - NEW.amount,
                    0
                ),

                status = CASE
                    WHEN GREATEST(
                        COALESCE(paid_amount, 0) - NEW.amount,
                        0
                    ) = 0
                        THEN 'Unpaid'
                    WHEN GREATEST(
                        COALESCE(paid_amount, 0) - NEW.amount,
                        0
                    ) < total_amount
                        THEN 'Partially Paid'
                    ELSE 'Paid'
                END

            WHERE invoice_id = NEW.invoice_id;

        END IF;

        -- Verify invoice exists
        IF ROW_COUNT() = 0 THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Invoice not found or invoice was not updated';
        END IF;

    END IF;

END$$

DELIMITER ;

-- ============================================================
-- 6. EIGHT VIEWS
-- ============================================================


-- VIEW 1: AVAILABLE ROOMS TODAY

CREATE OR REPLACE VIEW v_available_rooms_today AS
SELECT
    rm.room_id,
    rm.room_number,
    rt.type_name,
    rt.base_rate
FROM rooms rm
INNER JOIN room_types rt
    ON rt.type_id = rm.type_id
WHERE rm.status NOT IN ('Maintenance', 'Occupied', 'Cleaning')
  AND NOT EXISTS (
      SELECT 1
      FROM reservations r
      WHERE r.room_id = rm.room_id
        AND r.status IN ('Confirmed', 'Checked-In')
        AND CURRENT_DATE >= r.check_in
        AND CURRENT_DATE < r.check_out
  );


-- VIEW 2: OCCUPANCY BY ROOM TYPE

CREATE OR REPLACE VIEW v_occupancy_by_type AS
SELECT
    rt.type_id,
    rt.type_name,

    COUNT(rm.room_id) AS total_rooms,

    SUM(rm.status = 'Occupied') AS occupied_rooms,

    ROUND(
        100.0 * SUM(rm.status = 'Occupied')
        / NULLIF(COUNT(rm.room_id), 0),
        2
    ) AS occupancy_percentage

FROM room_types rt
LEFT JOIN rooms rm
    ON rm.type_id = rt.type_id

GROUP BY rt.type_id, rt.type_name;


-- VIEW 3: GUEST INVOICE DETAILS

CREATE OR REPLACE VIEW v_guest_invoice AS
SELECT
    g.guest_id,

    CONCAT(
        g.first_name,
        ' ',
        COALESCE(g.last_name, '')
    ) AS guest_name,

    i.invoice_id,
    i.reservation_id,
    i.total_amount,
    i.paid_amount,
    i.status AS invoice_status

FROM guests g
INNER JOIN invoices i
    ON i.guest_id = g.guest_id;


-- VIEW 4: UPCOMING ARRIVALS

CREATE OR REPLACE VIEW v_upcoming_arrivals AS
SELECT
    r.reservation_id,
    g.guest_id,

    CONCAT(
        g.first_name,
        ' ',
        COALESCE(g.last_name, '')
    ) AS guest_name,

    rm.room_number,
    r.check_in,
    r.check_out

FROM reservations r
INNER JOIN guests g
    ON g.guest_id = r.guest_id
INNER JOIN rooms rm
    ON rm.room_id = r.room_id

WHERE r.status = 'Confirmed'
  AND r.check_in >= CURRENT_DATE;


-- VIEW 5: HOUSEKEEPING QUEUE

CREATE OR REPLACE VIEW v_housekeeping_queue AS
SELECT
    ht.task_id,
    ht.room_id,
    rm.room_number,
    ht.task_date,
    ht.priority,
    ht.status,
    ht.assigned_staff

FROM housekeeping_tasks ht
INNER JOIN rooms rm
    ON rm.room_id = ht.room_id

WHERE ht.status IN ('Pending', 'In Progress');


-- VIEW 6: REVENUE BY ROOM TYPE

CREATE OR REPLACE VIEW v_revenue_by_room_type AS
SELECT
    rt.type_id,
    rt.type_name,

    DATE_FORMAT(r.check_out, '%Y-%m') AS stay_month,

    SUM(i.room_charge) AS room_revenue

FROM invoices i
INNER JOIN reservations r
    ON r.reservation_id = i.reservation_id
INNER JOIN rooms rm
    ON rm.room_id = r.room_id
INNER JOIN room_types rt
    ON rt.type_id = rm.type_id

GROUP BY
    rt.type_id,
    rt.type_name,
    DATE_FORMAT(r.check_out, '%Y-%m');


-- VIEW 7: GUEST LOYALTY

CREATE OR REPLACE VIEW v_guest_loyalty AS
SELECT
    g.guest_id,

    CONCAT(
        g.first_name,
        ' ',
        COALESCE(g.last_name, '')
    ) AS guest_name,

    COUNT(DISTINCT r.reservation_id) AS completed_stays,

    FLOOR(
        COALESCE(SUM(i.total_amount), 0) / 100
    ) AS loyalty_points

FROM guests g

LEFT JOIN reservations r
    ON r.guest_id = g.guest_id
   AND r.status = 'Completed'

LEFT JOIN invoices i
    ON i.reservation_id = r.reservation_id

GROUP BY
    g.guest_id,
    g.first_name,
    g.last_name;


-- VIEW 8: CANCELLATION REPORT

CREATE OR REPLACE VIEW v_cancellation_report AS
SELECT
    reservation_id,
    guest_id,
    room_id,
    check_in,
    check_out,
    cancelled_at,
    cancellation_penalty

FROM reservations

WHERE status = 'Cancelled';


-- ============================================================
-- 7. STORED PROCEDURES
-- 8 MAIN PROCEDURES + 2 ADDITIONAL SCENARIO PROCEDURES
-- ============================================================

DELIMITER $$


-- PROCEDURE 1: FIND AVAILABLE ROOMS

CREATE PROCEDURE sp_find_available_rooms(
    IN p_from DATE,
    IN p_to DATE,
    IN p_type INT
)
BEGIN
    IF p_from IS NULL
       OR p_to IS NULL
       OR p_to <= p_from THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Invalid stay dates';

    END IF;

    SELECT
        rm.room_id,
        rm.room_number,
        rt.type_name,
        rt.base_rate

    FROM rooms rm
    INNER JOIN room_types rt
        ON rt.type_id = rm.type_id

    WHERE (p_type IS NULL OR rm.type_id = p_type)

      AND rm.status <> 'Maintenance'

      AND NOT EXISTS (
          SELECT 1
          FROM reservations r
          WHERE r.room_id = rm.room_id
            AND r.status <> 'Cancelled'
            AND p_from < r.check_out
            AND p_to > r.check_in
      )

    ORDER BY rm.room_number;
END$$


-- PROCEDURE 2: CREATE RESERVATION

USE hotel_reservation_db;

DELIMITER $$

DROP PROCEDURE IF EXISTS sp_create_reservation$$

CREATE PROCEDURE sp_create_reservation(
    IN p_guest INT,
    IN p_room INT,
    IN p_from DATE,
    IN p_to DATE,
    IN p_guest_count INT
)
BEGIN
    DECLARE v_room_status VARCHAR(30) DEFAULT NULL;
    DECLARE v_capacity INT DEFAULT NULL;
    DECLARE v_reservation_id INT DEFAULT NULL;

    -- Handle SQL errors
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    -- Validate input values
    IF p_guest IS NULL
       OR p_room IS NULL
       OR p_from IS NULL
       OR p_to IS NULL
       OR p_to <= p_from
       OR p_guest_count IS NULL
       OR p_guest_count < 1 THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Invalid guest, room, dates or guest count';

    END IF;

    -- Validate guest
    IF NOT EXISTS (
        SELECT 1
        FROM guests
        WHERE guest_id = p_guest
    ) THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Guest does not exist';

    END IF;

    START TRANSACTION;

    -- Lock and retrieve room details
    SELECT
        rm.status,
        rt.capacity
    INTO
        v_room_status,
        v_capacity
    FROM rooms AS rm
    INNER JOIN room_types AS rt
        ON rt.type_id = rm.type_id
    WHERE rm.room_id = p_room
    FOR UPDATE;

    -- Validate room existence
    IF v_room_status IS NULL THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Room does not exist';

    END IF;

    -- Validate room status
    IF v_room_status = 'Maintenance' THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Room is under maintenance';

    END IF;

    -- Validate room capacity
    IF p_guest_count > v_capacity THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Guest count exceeds room capacity';

    END IF;

    -- Check overlapping reservations
    IF EXISTS (
        SELECT 1
        FROM reservations AS r
        WHERE r.room_id = p_room
          AND r.status <> 'Cancelled'
          AND p_from < r.check_out
          AND p_to > r.check_in
    ) THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Room is not available for selected dates';

    END IF;

    -- Insert reservation
    INSERT INTO reservations (
        guest_id,
        room_id,
        check_in,
        check_out,
        booking_date,
        guests_count,
        status
    )
    VALUES (
        p_guest,
        p_room,
        p_from,
        p_to,
        CURRENT_DATE,
        p_guest_count,
        'Confirmed'
    );

    -- Capture generated reservation ID
    SET v_reservation_id = LAST_INSERT_ID();

    COMMIT;

    -- Return confirmation
    SELECT
        v_reservation_id AS reservation_id,
        'Reservation created successfully' AS message;

END$$

DELIMITER ;

-- PROCEDURE 3: CHECKOUT AND GENERATE BILL

USE hotel_reservation_db;

DELIMITER $$

DROP PROCEDURE IF EXISTS sp_checkout_and_bill$$

CREATE PROCEDURE sp_checkout_and_bill(
    IN p_reservation INT
)
BEGIN
    DECLARE v_guest INT DEFAULT NULL;
    DECLARE v_room INT DEFAULT NULL;

    DECLARE v_start DATE DEFAULT NULL;
    DECLARE v_end DATE DEFAULT NULL;

    DECLARE v_reservation_status VARCHAR(30) DEFAULT NULL;

    DECLARE v_room_charge DECIMAL(10,2) DEFAULT 0.00;
    DECLARE v_service_charge DECIMAL(10,2) DEFAULT 0.00;
    DECLARE v_tax DECIMAL(10,2) DEFAULT 0.00;
    DECLARE v_total DECIMAL(10,2) DEFAULT 0.00;

    DECLARE v_invoice_id INT DEFAULT NULL;
    DECLARE v_checkin_status VARCHAR(30) DEFAULT NULL;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    -- Validate reservation existence and lock reservation
    SELECT
        guest_id,
        room_id,
        check_in,
        check_out,
        status
    INTO
        v_guest,
        v_room,
        v_start,
        v_end,
        v_reservation_status
    FROM reservations
    WHERE reservation_id = p_reservation
    FOR UPDATE;

    IF v_guest IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Reservation does not exist';
    END IF;

    -- Validate reservation dates
    IF v_start IS NULL
       OR v_end IS NULL
       OR v_end <= v_start THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Invalid reservation dates';

    END IF;

    -- Prevent repeated checkout
    IF v_reservation_status = 'Completed' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Reservation is already checked out';
    END IF;

    -- Validate active check-in
    SELECT status
    INTO v_checkin_status
    FROM check_ins
    WHERE reservation_id = p_reservation
      AND status = 'Checked-In'
    LIMIT 1
    FOR UPDATE;

    IF v_checkin_status IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Active check-in record not found';
    END IF;

    -- Calculate room charges using seasonal rates and weekend pricing
    WITH RECURSIVE stay_days AS (

        SELECT v_start AS stay_date

        UNION ALL

        SELECT DATE_ADD(stay_date, INTERVAL 1 DAY)
        FROM stay_days
        WHERE DATE_ADD(stay_date, INTERVAL 1 DAY) < v_end

    )

    SELECT COALESCE(
        SUM(
            COALESCE(rt_rate.nightly_rate, rt.base_rate)
            *
            CASE
                WHEN DAYOFWEEK(d.stay_date) IN (1, 7)
                    THEN 1.20
                ELSE 1.00
            END
        ),
        0
    )
    INTO v_room_charge

    FROM stay_days AS d

    INNER JOIN rooms AS rm
        ON rm.room_id = v_room

    INNER JOIN room_types AS rt
        ON rt.type_id = rm.type_id

    LEFT JOIN rates AS rt_rate
        ON rt_rate.room_type_id = rt.type_id
       AND d.stay_date >= rt_rate.valid_from
       AND d.stay_date < rt_rate.valid_to;

    -- Calculate service charges
    SELECT COALESCE(SUM(amount), 0)
    INTO v_service_charge
    FROM service_orders
    WHERE reservation_id = p_reservation;

    -- Calculate tax and total bill
    SET v_tax = ROUND(
        (v_room_charge + v_service_charge) * 0.10,
        2
    );

    SET v_total = v_room_charge + v_service_charge + v_tax;

    -- Find existing invoice
    SELECT MAX(invoice_id)
    INTO v_invoice_id
    FROM invoices
    WHERE reservation_id = p_reservation;

    -- Create invoice if it does not exist
    IF v_invoice_id IS NULL THEN

        INSERT INTO invoices (
            reservation_id,
            guest_id,
            room_charge,
            service_charge,
            tax_amount,
            total_amount,
            paid_amount,
            status
        )
        VALUES (
            p_reservation,
            v_guest,
            v_room_charge,
            v_service_charge,
            v_tax,
            v_total,
            0.00,
            'Unpaid'
        );

        SET v_invoice_id = LAST_INSERT_ID();

    ELSE

        -- Update existing invoice
        UPDATE invoices
        SET
            room_charge = v_room_charge,
            service_charge = v_service_charge,
            tax_amount = v_tax,
            total_amount = v_total,

            status = CASE
                WHEN paid_amount >= v_total THEN 'Paid'
                WHEN paid_amount > 0 THEN 'Partially Paid'
                ELSE 'Unpaid'
            END

        WHERE invoice_id = v_invoice_id;

    END IF;

    -- Update check-in status
    UPDATE check_ins
    SET
        status = 'Checked-Out',
        actual_checkout = COALESCE(
            actual_checkout,
            CURRENT_TIMESTAMP
        )
    WHERE reservation_id = p_reservation
      AND status = 'Checked-In';

    -- Trigger 4 updates room and reservation status

    COMMIT;

    -- Display generated invoice
    SELECT
        invoice_id,
        reservation_id,
        guest_id,
        room_charge,
        service_charge,
        tax_amount,
        total_amount,
        paid_amount,
        status
    FROM invoices
    WHERE invoice_id = v_invoice_id;

END$$

DELIMITER ;

-- PROCEDURE 4: OCCUPANCY REPORT

USE hotel_reservation_db;

DELIMITER $$

DROP PROCEDURE IF EXISTS sp_occupancy_report$$

CREATE PROCEDURE sp_occupancy_report()
BEGIN

    SELECT
        COUNT(*) AS operational_rooms,

        COALESCE(
            SUM(CASE
                WHEN status = 'Occupied' THEN 1
                ELSE 0
            END),
            0
        ) AS occupied_rooms,

        COALESCE(
            ROUND(
                100.0 *
                SUM(CASE
                    WHEN status = 'Occupied' THEN 1
                    ELSE 0
                END)
                / NULLIF(COUNT(*), 0),
                2
            ),
            0.00
        ) AS occupancy_percentage

    FROM rooms
    WHERE status <> 'Maintenance';

END$$

DELIMITER ;

-- PROCEDURE 5: APPLY SEASONAL RATE

USE hotel_reservation_db;

DELIMITER $$

DROP PROCEDURE IF EXISTS sp_apply_seasonal_rate$$

CREATE PROCEDURE sp_apply_seasonal_rate(
    IN p_type INT,
    IN p_from DATE,
    IN p_to DATE,
    IN p_percent DECIMAL(6,2)
)
BEGIN
    DECLARE v_base DECIMAL(10,2) DEFAULT NULL;
    DECLARE v_new_rate DECIMAL(10,2) DEFAULT 0.00;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    -- Validate input values
    IF p_type IS NULL
       OR p_from IS NULL
       OR p_to IS NULL
       OR p_to <= p_from
       OR p_percent IS NULL
       OR p_percent < 0 THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Invalid room type, rate period or percentage';

    END IF;

    START TRANSACTION;

    -- Lock and retrieve the room type base rate
    SELECT base_rate
    INTO v_base
    FROM room_types
    WHERE type_id = p_type
    FOR UPDATE;

    -- Validate room type
    IF v_base IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Room type does not exist';
    END IF;

    -- Calculate seasonal rate
    SET v_new_rate = ROUND(
        v_base * (1 + p_percent / 100),
        2
    );

    -- Prevent overlapping seasonal rates
    IF EXISTS (
        SELECT 1
        FROM rates
        WHERE room_type_id = p_type
          AND p_from < valid_to
          AND p_to > valid_from
    ) THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Seasonal rate overlaps an existing rate';

    END IF;

    -- Insert seasonal rate
    INSERT INTO rates (
        room_type_id,
        valid_from,
        valid_to,
        nightly_rate,
        rate_description
    )
    VALUES (
        p_type,
        p_from,
        p_to,
        v_new_rate,
        'Seasonal rate'
    );

    COMMIT;

    -- Display confirmation
    SELECT
        p_type AS room_type_id,
        v_base AS original_base_rate,
        p_percent AS increase_percentage,
        v_new_rate AS seasonal_nightly_rate,
        p_from AS valid_from,
        p_to AS valid_to,
        'Seasonal rate applied successfully' AS message;

END$$

DELIMITER ;

-- PROCEDURE 6: CANCEL RESERVATION
USE hotel_reservation_db;

DELIMITER $$

DROP PROCEDURE IF EXISTS sp_cancel_reservation$$

CREATE PROCEDURE sp_cancel_reservation(
    IN p_reservation INT
)
BEGIN
    DECLARE v_checkin DATE DEFAULT NULL;
    DECLARE v_type INT DEFAULT NULL;
    DECLARE v_status VARCHAR(30) DEFAULT NULL;

    DECLARE v_invoice INT DEFAULT NULL;
    DECLARE v_paid DECIMAL(10,2) DEFAULT 0.00;

    DECLARE v_penalty DECIMAL(10,2) DEFAULT 0.00;
    DECLARE v_refund DECIMAL(10,2) DEFAULT 0.00;
    DECLARE v_final_total DECIMAL(10,2) DEFAULT 0.00;

    DECLARE v_method VARCHAR(20) DEFAULT 'UPI';

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    -- Validate input
    IF p_reservation IS NULL OR p_reservation <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Invalid reservation ID';
    END IF;

    START TRANSACTION;

    -- Get and lock reservation details
    SELECT
        r.check_in,
        rm.type_id,
        r.status
    INTO
        v_checkin,
        v_type,
        v_status
    FROM reservations AS r
    INNER JOIN rooms AS rm
        ON rm.room_id = r.room_id
    WHERE r.reservation_id = p_reservation
    FOR UPDATE;

    -- Validate reservation
    IF v_status IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Reservation does not exist';
    END IF;

    IF v_status NOT IN ('Pending', 'Confirmed') THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Reservation cannot be cancelled';
    END IF;

    -- Calculate cancellation penalty
    -- Penalty applies within 24 hours before check-in at 12 PM
    IF CURRENT_TIMESTAMP BETWEEN
        DATE_SUB(TIMESTAMP(v_checkin, '12:00:00'), INTERVAL 24 HOUR)
        AND TIMESTAMP(v_checkin, '12:00:00') THEN

        SELECT COALESCE(
            (
                SELECT rt.nightly_rate
                FROM rates AS rt
                WHERE rt.room_type_id = v_type
                  AND v_checkin >= rt.valid_from
                  AND v_checkin < rt.valid_to
                ORDER BY rt.valid_from DESC
                LIMIT 1
            ),
            (
                SELECT rm.base_rate
                FROM room_types AS rm
                WHERE rm.type_id = v_type
            ),
            0.00
        )
        INTO v_penalty;

        -- Apply 20% weekend surcharge
        IF DAYOFWEEK(v_checkin) IN (1, 7) THEN
            SET v_penalty = ROUND(v_penalty * 1.20, 2);
        END IF;

    END IF;

    -- Get the latest invoice, if one exists
    SELECT
        invoice_id,
        COALESCE(paid_amount, 0.00)
    INTO
        v_invoice,
        v_paid
    FROM invoices
    WHERE reservation_id = p_reservation
    ORDER BY invoice_id DESC
    LIMIT 1
    FOR UPDATE;

    -- Get the most recent successful payment method
    IF v_invoice IS NOT NULL THEN

        SELECT COALESCE(
            (
                SELECT payment_method
                FROM payments
                WHERE invoice_id = v_invoice
                  AND payment_type = 'Payment'
                  AND status = 'Successful'
                ORDER BY payment_date DESC, payment_id DESC
                LIMIT 1
            ),
            'UPI'
        )
        INTO v_method;

    END IF;

    -- Cancel reservation
    UPDATE reservations
    SET
        status = 'Cancelled',
        cancelled_at = CURRENT_TIMESTAMP,
        cancellation_penalty = v_penalty
    WHERE reservation_id = p_reservation;

    -- Update invoice and process refund
    IF v_invoice IS NOT NULL THEN

        SET v_final_total = ROUND(v_penalty * 1.10, 2);

        UPDATE invoices
        SET
            room_charge = v_penalty,
            service_charge = 0.00,
            tax_amount = ROUND(v_penalty * 0.10, 2),
            discount = 0.00,
            total_amount = v_final_total
        WHERE invoice_id = v_invoice;

        -- Calculate refundable amount
        SET v_refund = GREATEST(
            v_paid - v_final_total,
            0.00
        );

        IF v_refund > 0 THEN

            -- Successful refund
            -- The payment trigger should update invoice.paid_amount
            INSERT INTO payments (
                invoice_id,
                amount,
                payment_method,
                payment_type,
                status
            )
            VALUES (
                v_invoice,
                v_refund,
                v_method,
                'Refund',
                'Successful'
            );

        ELSE

            -- Update invoice payment status
            UPDATE invoices
            SET status = CASE
                WHEN paid_amount >= total_amount THEN 'Paid'
                WHEN paid_amount > 0 THEN 'Partially Paid'
                ELSE 'Unpaid'
            END
            WHERE invoice_id = v_invoice;

        END IF;

    END IF;

    COMMIT;

    -- Return cancellation details
    SELECT
        p_reservation AS reservation_id,
        v_penalty AS cancellation_penalty,
        v_refund AS refund_amount,
        'Reservation cancelled successfully' AS message;

END$$

DELIMITER ;

-- PROCEDURE 7: ASSIGN HOUSEKEEPING

USE hotel_reservation_db;

DELIMITER $$

DROP PROCEDURE IF EXISTS sp_assign_housekeeping$$

CREATE PROCEDURE sp_assign_housekeeping(
    IN p_task INT,
    IN p_staff VARCHAR(100)
)
BEGIN
    -- Validate inputs
    IF p_task IS NULL OR p_task <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Invalid housekeeping task ID';
    END IF;

    IF p_staff IS NULL OR TRIM(p_staff) = '' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Staff name cannot be empty';
    END IF;

    -- Check whether task exists
    IF NOT EXISTS (
        SELECT 1
        FROM housekeeping_tasks
        WHERE task_id = p_task
    ) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Housekeeping task not found';
    END IF;

    -- Assign staff and update task status
    UPDATE housekeeping_tasks
    SET
        assigned_staff = TRIM(p_staff),
        status = 'In Progress'
    WHERE task_id = p_task;

    -- Return confirmation
    SELECT
        task_id,
        assigned_staff,
        status,
        'Housekeeping staff assigned successfully' AS message
    FROM housekeeping_tasks
    WHERE task_id = p_task;

END$$

DELIMITER ;

-- PROCEDURE 8: ADD SERVICE CHARGE

USE hotel_reservation_db;

DELIMITER $$

DROP PROCEDURE IF EXISTS sp_add_service_charge$$

CREATE PROCEDURE sp_add_service_charge(
    IN p_reservation INT,
    IN p_service INT,
    IN p_quantity INT
)
BEGIN
    DECLARE v_price DECIMAL(10,2) DEFAULT NULL;
    DECLARE v_reservation_status VARCHAR(30) DEFAULT NULL;
    DECLARE v_order_id INT DEFAULT NULL;
    DECLARE v_amount DECIMAL(10,2) DEFAULT 0.00;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    -- Validate inputs
    IF p_reservation IS NULL OR p_reservation <= 0
       OR p_service IS NULL OR p_service <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Invalid reservation or service ID';
    END IF;

    IF p_quantity IS NULL OR p_quantity <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Quantity must be positive';
    END IF;

    START TRANSACTION;

    -- Check and lock reservation
    SELECT status
    INTO v_reservation_status
    FROM reservations
    WHERE reservation_id = p_reservation
    FOR UPDATE;

    IF v_reservation_status IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Reservation does not exist';
    END IF;

    IF v_reservation_status NOT IN ('Confirmed', 'Checked-In') THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Services cannot be added to this reservation';
    END IF;

    -- Get service price
    SELECT price
    INTO v_price
    FROM services
    WHERE service_id = p_service;

    IF v_price IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Service does not exist';
    END IF;

    -- Calculate service amount
    SET v_amount = ROUND(v_price * p_quantity, 2);

    -- Insert service order
    INSERT INTO service_orders (
        reservation_id,
        service_id,
        quantity,
        unit_price,
        amount
    )
    VALUES (
        p_reservation,
        p_service,
        p_quantity,
        v_price,
        v_amount
    );

    SET v_order_id = LAST_INSERT_ID();

    COMMIT;

    -- Return order details
    SELECT
        v_order_id AS order_id,
        p_reservation AS reservation_id,
        p_service AS service_id,
        p_quantity AS quantity,
        v_price AS unit_price,
        v_amount AS service_amount,
        'Service charge added successfully' AS message;

END$$

DELIMITER ;

-- PROCEDURE 9: EXTEND RESERVATION

USE hotel_reservation_db;

DELIMITER $$

DROP PROCEDURE IF EXISTS sp_extend_reservation$$

CREATE PROCEDURE sp_extend_reservation(
    IN p_reservation INT,
    IN p_new_checkout DATE
)
BEGIN
    DECLARE v_room_id INT DEFAULT NULL;
    DECLARE v_locked_room_id INT DEFAULT NULL;
    DECLARE v_old_checkout DATE DEFAULT NULL;
    DECLARE v_status VARCHAR(30) DEFAULT NULL;
    DECLARE v_room_status VARCHAR(30) DEFAULT NULL;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    -- Validate input
    IF p_reservation IS NULL OR p_reservation <= 0
       OR p_new_checkout IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Invalid reservation ID or checkout date';
    END IF;

    START TRANSACTION;

    -- Get the room ID for this reservation
    SELECT room_id
    INTO v_room_id
    FROM reservations
    WHERE reservation_id = p_reservation;

    IF v_room_id IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Reservation does not exist';
    END IF;

    -- Lock the room to coordinate reservation changes
    SELECT room_id, status
    INTO v_locked_room_id, v_room_status
    FROM rooms
    WHERE room_id = v_room_id
    FOR UPDATE;

    IF v_locked_room_id IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Room does not exist';
    END IF;

    IF v_room_status = 'Maintenance' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Room is under maintenance';
    END IF;

    -- Lock and retrieve reservation details
    SELECT
        room_id,
        check_out,
        status
    INTO
        v_room_id,
        v_old_checkout,
        v_status
    FROM reservations
    WHERE reservation_id = p_reservation
    FOR UPDATE;

    -- Validate reservation status
    IF v_status IS NULL THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Reservation does not exist';
    END IF;

    IF v_status NOT IN ('Confirmed', 'Checked-In') THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Reservation cannot be extended';
    END IF;

    -- Validate new checkout date
    IF p_new_checkout <= v_old_checkout THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'New checkout date must be later than existing checkout date';
    END IF;

    -- Check room availability for the extension period
    IF EXISTS (
        SELECT 1
        FROM reservations AS r
        WHERE r.room_id = v_room_id
          AND r.reservation_id <> p_reservation
          AND r.status <> 'Cancelled'
          AND r.check_in < p_new_checkout
          AND r.check_out > v_old_checkout
    ) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Extension conflicts with another reservation';
    END IF;

    -- Update reservation checkout date
    UPDATE reservations
    SET check_out = p_new_checkout
    WHERE reservation_id = p_reservation;

    COMMIT;

    -- Return confirmation
    SELECT
        p_reservation AS reservation_id,
        v_old_checkout AS previous_checkout,
        p_new_checkout AS updated_checkout,
        'Reservation extended successfully' AS message;

END$$

DELIMITER ;

-- PROCEDURE 10: HANDLE ROOM MAINTENANCE

USE hotel_reservation_db;

DELIMITER $$

DROP PROCEDURE IF EXISTS sp_handle_room_maintenance$$

CREATE PROCEDURE sp_handle_room_maintenance(
    IN p_room INT
)
BEGIN
    DECLARE v_done INT DEFAULT 0;

    DECLARE v_reservation INT DEFAULT NULL;
    DECLARE v_from DATE DEFAULT NULL;
    DECLARE v_to DATE DEFAULT NULL;

    DECLARE v_type INT DEFAULT NULL;
    DECLARE v_room_status VARCHAR(30) DEFAULT NULL;

    DECLARE v_alt_room INT DEFAULT NULL;
    DECLARE v_alt_status VARCHAR(30) DEFAULT NULL;

    DECLARE v_invoice INT DEFAULT NULL;
    DECLARE v_paid DECIMAL(10,2) DEFAULT 0.00;
    DECLARE v_refund DECIMAL(10,2) DEFAULT 0.00;
    DECLARE v_method VARCHAR(20) DEFAULT 'UPI';

    -- Cursor for future confirmed and pending reservations
    DECLARE cur CURSOR FOR
        SELECT
            reservation_id,
            check_in,
            check_out
        FROM reservations
        WHERE room_id = p_room
          AND status IN ('Confirmed', 'Pending')
          AND check_out > CURRENT_DATE
        ORDER BY check_in;

    -- Handle SQL errors
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    -- Validate room ID
    IF p_room IS NULL OR p_room <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Invalid room ID';
    END IF;

    START TRANSACTION;

    -- Check whether room exists
    IF NOT EXISTS (
        SELECT 1
        FROM rooms
        WHERE room_id = p_room
    ) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Room does not exist';
    END IF;

    -- Lock room and retrieve its details
    SELECT
        type_id,
        status
    INTO
        v_type,
        v_room_status
    FROM rooms
    WHERE room_id = p_room
    FOR UPDATE;

    -- Prevent maintenance on occupied rooms
    IF v_room_status NOT IN ('Available', 'Cleaning') THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Room is not available for maintenance';
    END IF;

    -- Mark room as under maintenance
    UPDATE rooms
    SET status = 'Maintenance'
    WHERE room_id = p_room;

    -- Open reservation cursor
    OPEN cur;

    maintenance_loop: LOOP

        BEGIN
            DECLARE CONTINUE HANDLER FOR NOT FOUND
                SET v_done = 1;

            FETCH cur
            INTO
                v_reservation,
                v_from,
                v_to;
        END;

        IF v_done = 1 THEN
            LEAVE maintenance_loop;
        END IF;

        SET v_alt_room = NULL;
        SET v_alt_status = NULL;

        -- Find an alternative room of the same type
        SELECT MIN(rm.room_id)
        INTO v_alt_room
        FROM rooms AS rm
        WHERE rm.type_id = v_type
          AND rm.room_id <> p_room
          AND rm.status = 'Available'
          AND NOT EXISTS (
              SELECT 1
              FROM reservations AS r
              WHERE r.room_id = rm.room_id
                AND r.status <> 'Cancelled'
                AND v_from < r.check_out
                AND v_to > r.check_in
          );

        -- Lock and recheck alternative room
        IF v_alt_room IS NOT NULL THEN

            SELECT status
            INTO v_alt_status
            FROM rooms
            WHERE room_id = v_alt_room
            FOR UPDATE;

            IF v_alt_status = 'Available'
               AND NOT EXISTS (
                   SELECT 1
                   FROM reservations AS r
                   WHERE r.room_id = v_alt_room
                     AND r.status <> 'Cancelled'
                     AND v_from < r.check_out
                     AND v_to > r.check_in
               ) THEN

                -- Transfer reservation
                UPDATE reservations
                SET room_id = v_alt_room
                WHERE reservation_id = v_reservation;

            ELSE
                SET v_alt_room = NULL;
            END IF;

        END IF;

        -- If no alternative room is available
        IF v_alt_room IS NULL THEN

            SET v_invoice = NULL;
            SET v_paid = 0.00;
            SET v_refund = 0.00;
            SET v_method = 'UPI';

            -- Check whether an invoice exists
            IF EXISTS (
                SELECT 1
                FROM invoices
                WHERE reservation_id = v_reservation
            ) THEN

                -- Lock and retrieve the latest invoice
                SELECT
                    invoice_id,
                    COALESCE(paid_amount, 0.00)
                INTO
                    v_invoice,
                    v_paid
                FROM invoices
                WHERE reservation_id = v_reservation
                ORDER BY invoice_id DESC
                LIMIT 1
                FOR UPDATE;

                -- Get the latest successful payment method
                SELECT COALESCE(
                    (
                        SELECT payment_method
                        FROM payments
                        WHERE invoice_id = v_invoice
                          AND payment_type = 'Payment'
                          AND status = 'Successful'
                        ORDER BY payment_date DESC, payment_id DESC
                        LIMIT 1
                    ),
                    'UPI'
                )
                INTO v_method;

                -- Calculate full refund
                SET v_refund = GREATEST(v_paid, 0.00);

                -- Reset invoice charges
                UPDATE invoices
                SET
                    room_charge = 0.00,
                    service_charge = 0.00,
                    tax_amount = 0.00,
                    discount = 0.00,
                    total_amount = 0.00
                WHERE invoice_id = v_invoice;

                -- Process refund
                IF v_refund > 0 THEN

                    INSERT INTO payments (
                        invoice_id,
                        amount,
                        payment_method,
                        payment_type,
                        status
                    )
                    VALUES (
                        v_invoice,
                        v_refund,
                        v_method,
                        'Refund',
                        'Successful'
                    );

                ELSE

                    UPDATE invoices
                    SET
                        paid_amount = 0.00,
                        status = 'Unpaid'
                    WHERE invoice_id = v_invoice;

                END IF;

            END IF;

            -- Cancel reservation because no alternative room exists
            UPDATE reservations
            SET
                status = 'Cancelled',
                cancelled_at = CURRENT_TIMESTAMP,
                cancellation_penalty = 0.00
            WHERE reservation_id = v_reservation;

        END IF;

    END LOOP;

    CLOSE cur;

    COMMIT;

    -- Return maintenance confirmation
    SELECT
        p_room AS maintenance_room_id,
        'Maintenance process completed successfully' AS message;

END$$

DELIMITER ;


-- ============================================================
-- 8. TWELVE REQUIRED SQL QUESTIONS / QUERIES
-- ============================================================


-- Q1. DAILY OCCUPANCY PERCENTAGE BY MONTH
-- Change @report_month to the month you want.

SET @report_month = '2026-11-01';

WITH RECURSIVE calendar AS (

    SELECT CAST(@report_month AS DATE) AS stay_date

    UNION ALL

    SELECT DATE_ADD(stay_date, INTERVAL 1 DAY)
    FROM calendar
    WHERE stay_date < LAST_DAY(@report_month)

),

operational_rooms AS (

    SELECT COUNT(*) AS total_rooms
    FROM rooms
    WHERE status <> 'Maintenance'

)

SELECT
    c.stay_date,

    COUNT(DISTINCT r.room_id) AS occupied_rooms,

    o.total_rooms,

    ROUND(
        100.0 * COUNT(DISTINCT r.room_id)
        / NULLIF(o.total_rooms, 0),
        2
    ) AS occupancy_percentage

FROM calendar c

CROSS JOIN operational_rooms o

LEFT JOIN reservations r
    ON c.stay_date >= r.check_in
   AND c.stay_date < r.check_out
   AND r.status IN ('Confirmed', 'Checked-In', 'Completed')

GROUP BY c.stay_date, o.total_rooms

ORDER BY c.stay_date;


-- Q2. REVPAR BY ROOM TYPE AND MONTH

WITH RECURSIVE reservation_nights AS (

    SELECT
        reservation_id,
        room_id,
        check_in AS stay_date,
        check_out

    FROM reservations
    WHERE status IN ('Confirmed', 'Checked-In', 'Completed')

    UNION ALL

    SELECT
        reservation_id,
        room_id,
        DATE_ADD(stay_date, INTERVAL 1 DAY),
        check_out

    FROM reservation_nights

    WHERE DATE_ADD(stay_date, INTERVAL 1 DAY) < check_out

),

night_revenue AS (

    SELECT
        rn.room_id,
        rn.stay_date,
        rt.type_id,
        rt.type_name,

        COALESCE(rate.nightly_rate, rt.base_rate)
        *
        CASE
            WHEN DAYOFWEEK(rn.stay_date) IN (1, 7)
                THEN 1.20
            ELSE 1.00
        END AS revenue

    FROM reservation_nights rn

    INNER JOIN rooms rm
        ON rm.room_id = rn.room_id

    INNER JOIN room_types rt
        ON rt.type_id = rm.type_id

    LEFT JOIN rates rate
        ON rate.room_type_id = rt.type_id
       AND rn.stay_date >= rate.valid_from
       AND rn.stay_date < rate.valid_to

),

monthly_revenue AS (

    SELECT
        type_id,
        type_name,

        DATE_FORMAT(stay_date, '%Y-%m') AS stay_month,

        SUM(revenue) AS room_revenue,

        COUNT(*) AS sold_room_nights

    FROM night_revenue

    GROUP BY
        type_id,
        type_name,
        DATE_FORMAT(stay_date, '%Y-%m')

),

monthly_inventory AS (

    SELECT
        rt.type_id,

        DATE_FORMAT(c.day_date, '%Y-%m') AS stay_month,

        COUNT(*) AS available_room_nights

    FROM room_types rt

    INNER JOIN rooms rm
        ON rm.type_id = rt.type_id
       AND rm.status <> 'Maintenance'

    CROSS JOIN (

        SELECT
            DATE_ADD('2026-10-01', INTERVAL seq DAY) AS day_date

        FROM (

            SELECT
                ones.n + 10 * tens.n AS seq

            FROM
                (
                    SELECT 0 n UNION ALL SELECT 1 UNION ALL
                    SELECT 2 UNION ALL SELECT 3 UNION ALL
                    SELECT 4 UNION ALL SELECT 5 UNION ALL
                    SELECT 6 UNION ALL SELECT 7 UNION ALL
                    SELECT 8 UNION ALL SELECT 9
                ) ones

            CROSS JOIN
                (
                    SELECT 0 n UNION ALL SELECT 1 UNION ALL
                    SELECT 2 UNION ALL SELECT 3 UNION ALL
                    SELECT 4 UNION ALL SELECT 5 UNION ALL
                    SELECT 6 UNION ALL SELECT 7 UNION ALL
                    SELECT 8 UNION ALL SELECT 9
                ) tens

        ) nums

        WHERE DATE_ADD('2026-10-01', INTERVAL seq DAY)
              <= '2026-11-30'

    ) c

    GROUP BY
        rt.type_id,
        DATE_FORMAT(c.day_date, '%Y-%m')

)

SELECT
    rt.type_name,
    mi.stay_month,

    COALESCE(mr.room_revenue, 0) AS room_revenue,

    mi.available_room_nights,

    ROUND(
        COALESCE(mr.room_revenue, 0)
        / NULLIF(mi.available_room_nights, 0),
        2
    ) AS RevPAR

FROM monthly_inventory mi

INNER JOIN room_types rt
    ON rt.type_id = mi.type_id

LEFT JOIN monthly_revenue mr
    ON mr.type_id = mi.type_id
   AND mr.stay_month = mi.stay_month

ORDER BY mi.stay_month, rt.type_name;


-- Q3. GUESTS WITH FIVE OR MORE COMPLETED STAYS
-- Rank guests by total spending.

SELECT
    g.guest_id,

    CONCAT(
        g.first_name,
        ' ',
        COALESCE(g.last_name, '')
    ) AS guest_name,

    COUNT(DISTINCT r.reservation_id) AS completed_stays,

    SUM(i.total_amount) AS total_spending,

    DENSE_RANK() OVER (
        ORDER BY SUM(i.total_amount) DESC
    ) AS spending_rank

FROM guests g

INNER JOIN reservations r
    ON r.guest_id = g.guest_id
   AND r.status = 'Completed'

INNER JOIN invoices i
    ON i.reservation_id = r.reservation_id

GROUP BY
    g.guest_id,
    g.first_name,
    g.last_name

HAVING COUNT(DISTINCT r.reservation_id) >= 5;


-- Q4. ROOMS NEVER BOOKED DURING THE LAST 60 DAYS

SELECT
    rm.room_id,
    rm.room_number,
    rt.type_name

FROM rooms rm

INNER JOIN room_types rt
    ON rt.type_id = rm.type_id

WHERE NOT EXISTS (

    SELECT 1
    FROM reservations r

    WHERE r.room_id = rm.room_id
      AND r.status <> 'Cancelled'
      AND r.check_in < CURRENT_DATE
      AND r.check_out > DATE_SUB(CURRENT_DATE, INTERVAL 60 DAY)

);


-- Q5. RESERVATION NIGHTS, ROOM CHARGE, SERVICE CHARGE,
-- TAX AND TOTAL AMOUNT

WITH RECURSIVE stay_dates AS (

    SELECT
        reservation_id,
        room_id,
        check_in AS stay_date,
        check_out

    FROM reservations
    WHERE status <> 'Cancelled'

    UNION ALL

    SELECT
        reservation_id,
        room_id,
        DATE_ADD(stay_date, INTERVAL 1 DAY),
        check_out

    FROM stay_dates

    WHERE DATE_ADD(stay_date, INTERVAL 1 DAY) < check_out

),

room_cost AS (

    SELECT
        sd.reservation_id,

        COUNT(*) AS nights,

        SUM(
            COALESCE(rate.nightly_rate, rt.base_rate)
            *
            CASE
                WHEN DAYOFWEEK(sd.stay_date) IN (1, 7)
                    THEN 1.20
                ELSE 1.00
            END
        ) AS room_charge

    FROM stay_dates sd

    INNER JOIN rooms rm
        ON rm.room_id = sd.room_id

    INNER JOIN room_types rt
        ON rt.type_id = rm.type_id

    LEFT JOIN rates rate
        ON rate.room_type_id = rt.type_id
       AND sd.stay_date >= rate.valid_from
       AND sd.stay_date < rate.valid_to

    GROUP BY sd.reservation_id

),

service_cost AS (

    SELECT
        reservation_id,
        SUM(amount) AS service_charge

    FROM service_orders

    GROUP BY reservation_id

)

SELECT
    r.reservation_id,

    fn_nights(r.check_in, r.check_out) AS nights,

    COALESCE(rc.room_charge, 0) AS room_charge,

    COALESCE(sc.service_charge, 0) AS service_charge,

    ROUND(
        (
            COALESCE(rc.room_charge, 0)
            + COALESCE(sc.service_charge, 0)
        ) * 0.10,
        2
    ) AS tax,

    ROUND(
        (
            COALESCE(rc.room_charge, 0)
            + COALESCE(sc.service_charge, 0)
        ) * 1.10,
        2
    ) AS invoice_total

FROM reservations r

LEFT JOIN room_cost rc
    ON rc.reservation_id = r.reservation_id

LEFT JOIN service_cost sc
    ON sc.reservation_id = r.reservation_id

WHERE r.status <> 'Cancelled';


-- Q6. ONE-NIGHT GAPS BETWEEN CONSECUTIVE BOOKINGS
-- Uses LEAD().

WITH ordered_bookings AS (

    SELECT
        room_id,
        reservation_id,
        check_in,
        check_out,

        LEAD(check_in) OVER (
            PARTITION BY room_id
            ORDER BY check_in
        ) AS next_check_in

    FROM reservations

    WHERE status <> 'Cancelled'

)

SELECT
    room_id,
    reservation_id,
    check_out,
    next_check_in,

    DATEDIFF(next_check_in, check_out) AS gap_days

FROM ordered_bookings

WHERE DATEDIFF(next_check_in, check_out) = 1;


-- Q7. CANCELLATION RATE AND PENALTY REVENUE
-- Grouped by booking month and room type.

WITH monthly_counts AS (

    SELECT
        DATE_FORMAT(r.booking_date, '%Y-%m') AS booking_month,

        rt.type_id,
        rt.type_name,

        COUNT(*) AS total_bookings,

        SUM(r.status = 'Cancelled') AS cancelled_bookings,

        SUM(
            CASE
                WHEN r.status = 'Cancelled'
                    THEN r.cancellation_penalty
                ELSE 0
            END
        ) AS penalty_revenue

    FROM reservations r

    INNER JOIN rooms rm
        ON rm.room_id = r.room_id

    INNER JOIN room_types rt
        ON rt.type_id = rm.type_id

    GROUP BY
        DATE_FORMAT(r.booking_date, '%Y-%m'),
        rt.type_id,
        rt.type_name

)

SELECT
    booking_month,
    type_name,
    total_bookings,
    cancelled_bookings,

    ROUND(
        100.0 * cancelled_bookings
        / NULLIF(total_bookings, 0),
        2
    ) AS cancellation_rate_pct,

    penalty_revenue

FROM monthly_counts

ORDER BY booking_month, type_name;



-- Q11. SEASONAL RATE CHANGE DURING A STAY

WITH RECURSIVE dates AS (

    SELECT CAST('2026-11-16' AS DATE) AS stay_date

    UNION ALL

    SELECT DATE_ADD(stay_date, INTERVAL 1 DAY)
    FROM dates
    WHERE stay_date < '2026-11-20'

)

SELECT
    d.stay_date,

    COALESCE(rate.nightly_rate, rt.base_rate) AS seasonal_rate,

    CASE
        WHEN DAYOFWEEK(d.stay_date) IN (1, 7)
            THEN 1.20
        ELSE 1.00
    END AS weekend_multiplier,

    ROUND(
        COALESCE(rate.nightly_rate, rt.base_rate)
        *
        CASE
            WHEN DAYOFWEEK(d.stay_date) IN (1, 7)
                THEN 1.20
            ELSE 1.00
        END,
        2
    ) AS final_nightly_rate

FROM dates d

INNER JOIN rooms rm
    ON rm.room_id = 101

INNER JOIN room_types rt
    ON rt.type_id = rm.type_id

LEFT JOIN rates rate
    ON rate.room_type_id = rt.type_id
   AND d.stay_date >= rate.valid_from
   AND d.stay_date < rate.valid_to

ORDER BY d.stay_date;


-- Q12. CANCELLATION WITHIN 24 HOURS
--
-- Reservation 1014 has a November 18, 2026 check-in at 12:00 PM.
-- To test the 24-hour cancellation rule, run this call only when
-- that check-in is within the next 24 hours.
--



-- ============================================================
-- 9. SUCCESS TEST CASES
-- Run these individually after the database is created.
-- ============================================================


-- SUCCESS TEST 1: FIND AVAILABLE ROOMS

CALL sp_find_available_rooms(
    '2026-12-01',
    '2026-12-03',
    NULL
);


-- SUCCESS TEST 2: OCCUPANCY REPORT

CALL sp_occupancy_report();


-- SUCCESS TEST 3: FUNCTION - NUMBER OF NIGHTS

SELECT fn_nights(
    '2026-11-17',
    '2026-11-20'
) AS nights_test;


-- SUCCESS TEST 4: FUNCTION - BASE ROOM CHARGE

SELECT fn_room_charge(
    101,
    3
) AS base_room_charge_test;


-- SUCCESS TEST 5: OCCUPANCY VIEW

SELECT *
FROM v_occupancy_by_type;


-- SUCCESS TEST 6: GUEST INVOICE VIEW

SELECT *
FROM v_guest_invoice;


-- SUCCESS TEST 7: HOUSEKEEPING VIEW

SELECT *
FROM v_housekeeping_queue;


-- SUCCESS TEST 8: GUEST LOYALTY VIEW

SELECT *
FROM v_guest_loyalty;


-- SUCCESS TEST 9: CANCELLATION VIEW

SELECT *
FROM v_cancellation_report;


-- SUCCESS TEST 10: UPCOMING ARRIVALS VIEW

SELECT *
FROM v_upcoming_arrivals;


-- ============================================================
-- 10. FAILURE TEST CASES
-- ============================================================


-- FAILURE TEST 1: INVALID DATE RANGE

 CALL sp_find_available_rooms(
 '2026-11-20',
 '2026-11-19',
 NULL
 );


-- FAILURE TEST 2: ROOM UNDER MAINTENANCE

CALL sp_create_reservation(
     1,
     106,
     '2026-12-01',
     '2026-12-03',
     2
 );


-- FAILURE TEST 3: OVERLAPPING RESERVATION

CALL sp_create_reservation(
     2,
     105,
     '2026-11-18',
     '2026-11-20',
     2
 );


-- FAILURE TEST 4: GUEST COUNT EXCEEDS ROOM CAPACITY

CALL sp_create_reservation(
     1,
     101,
     '2026-12-01',
     '2026-12-03',
     3
 );


-- FAILURE TEST 5: INVALID RESERVATION EXTENSION

CALL sp_extend_reservation(
     1009,
     '2026-11-18'
 );


-- FAILURE TEST 6: NON-POSITIVE SERVICE QUANTITY

CALL sp_add_service_charge(
     1001,
     1,
     0
 );


-- FAILURE TEST 7: INVALID SEASONAL RATE DATES

CALL sp_apply_seasonal_rate(
     1,
     '2026-12-10',
     '2026-12-01',
     10
 );


-- FAILURE TEST 8: UNKNOWN HOUSEKEEPING TASK

 CALL sp_assign_housekeeping(
     9999,
     'Test Staff'
 );


-- FAILURE TEST 9: INVALID RESERVATION DATE

 CALL sp_create_reservation(
     1,
     101,
     '2026-12-05',
     '2026-12-05',
     1
 );


-- FAILURE TEST 10: DUPLICATE INVOICE

INSERT INTO invoices (
     reservation_id,
     guest_id
 )
 VALUES (
     1001,
     1
 );


-- FAILURE TEST 11: DIRECT UPDATE CREATING OVERLAP

UPDATE reservations
 SET
     check_in = '2026-11-18',
     check_out = '2026-11-22'
 WHERE reservation_id = 1009;


-- ============================================================
-- 11. FINAL VERIFICATION
-- ============================================================


-- DISPLAY ALL TABLES

SHOW TABLES;


-- COUNT TABLES

SELECT
    COUNT(*) AS table_count

FROM information_schema.tables

WHERE table_schema = 'hotel_reservation_db'
  AND table_type = 'BASE TABLE';


-- COUNT TRIGGERS

SELECT
    COUNT(*) AS trigger_count

FROM information_schema.triggers

WHERE trigger_schema = 'hotel_reservation_db';


-- DISPLAY TRIGGERS

SELECT
    trigger_name,
    event_manipulation,
    event_object_table

FROM information_schema.triggers

WHERE trigger_schema = 'hotel_reservation_db';


-- COUNT VIEWS

SELECT
    COUNT(*) AS view_count

FROM information_schema.views

WHERE table_schema = 'hotel_reservation_db';


-- DISPLAY VIEWS

SELECT
    table_name AS view_name

FROM information_schema.views

WHERE table_schema = 'hotel_reservation_db';


-- COUNT STORED PROCEDURES

SELECT
    COUNT(*) AS procedure_count

FROM information_schema.routines

WHERE routine_schema = 'hotel_reservation_db'
  AND routine_type = 'PROCEDURE';


-- COUNT FUNCTIONS

SELECT
    COUNT(*) AS function_count

FROM information_schema.routines

WHERE routine_schema = 'hotel_reservation_db'
  AND routine_type = 'FUNCTION';


-- DISPLAY ROOMS

SELECT *
FROM rooms
ORDER BY room_number;


-- DISPLAY RESERVATIONS

SELECT *
FROM reservations
ORDER BY reservation_id;


-- DISPLAY INVOICES

SELECT *
FROM invoices
ORDER BY invoice_id;


-- DISPLAY PAYMENTS

SELECT *
FROM payments
ORDER BY payment_id;


-- ============================================================
-- END OF HOTEL ROOM RESERVATION SYSTEM
-- ============================================================