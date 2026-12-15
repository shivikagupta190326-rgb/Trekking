CREATE DATABASE IF NOT EXISTS trekking_expedition;

USE trekking_expedition;
CREATE TABLE trek_agency (
    agency_id INT AUTO_INCREMENT PRIMARY KEY,
    agency_name VARCHAR(100) NOT NULL,
    license_number VARCHAR(30) NOT NULL UNIQUE,
    contact_email VARCHAR(100) NOT NULL
);
CREATE TABLE trek_route (
    route_id INT AUTO_INCREMENT PRIMARY KEY,
    route_name VARCHAR(100) NOT NULL,
    difficulty_level VARCHAR(10) NOT NULL,
    duration_days SMALLINT NOT NULL,
    max_altitude INT NOT NULL,
    base_price DECIMAL(10,2) NOT NULL,
    agency_id INT NOT NULL,

    CHECK (duration_days > 0),
    CHECK (max_altitude > 0),
    CHECK (base_price >= 0),
    CHECK (difficulty_level IN ('Easy','Moderate','Difficult')),

    FOREIGN KEY (agency_id)
    REFERENCES trek_agency(agency_id)
);
CREATE TABLE guide (
    guide_id INT AUTO_INCREMENT PRIMARY KEY,
    guide_name VARCHAR(100) NOT NULL,
    experience_years TINYINT DEFAULT 0,
    agency_id INT NOT NULL,

    CHECK (experience_years >= 0),

    FOREIGN KEY (agency_id)
    REFERENCES trek_agency(agency_id)
);
CREATE TABLE guide_certification (
    guide_id INT NOT NULL,
    certification VARCHAR(80) NOT NULL,
    valid_until DATE NOT NULL,

    PRIMARY KEY (guide_id, certification),

    FOREIGN KEY (guide_id)
    REFERENCES guide(guide_id)
    ON DELETE CASCADE
);
CREATE TABLE trekker (
    trekker_id INT AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    age TINYINT NOT NULL,
    fitness_level VARCHAR(20),

    CHECK (age >= 12)
);
CREATE TABLE trekker_phone (
    trekker_id INT NOT NULL,
    phone VARCHAR(15) NOT NULL,

    PRIMARY KEY (trekker_id, phone),

    FOREIGN KEY (trekker_id)
    REFERENCES trekker(trekker_id)
    ON DELETE CASCADE
);
CREATE TABLE batch (
    batch_id INT AUTO_INCREMENT PRIMARY KEY,
    route_id INT NOT NULL,
    guide_id INT NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    max_participants SMALLINT NOT NULL,
    status VARCHAR(10) DEFAULT 'open',

    CHECK (start_date < end_date),
    CHECK (max_participants > 0),
    CHECK (status IN ('open','full','ongoing','completed')),

    FOREIGN KEY (route_id)
    REFERENCES trek_route(route_id),

    FOREIGN KEY (guide_id)
    REFERENCES guide(guide_id)
);
CREATE TABLE permit (
    batch_id INT NOT NULL,
    permit_id INT NOT NULL DEFAULT 1,
    issue_date DATE NOT NULL,
    forest_department_name VARCHAR(100) NOT NULL,
    validity DATE NOT NULL,

    PRIMARY KEY (batch_id, permit_id),

    UNIQUE (batch_id),

    CHECK (validity >= issue_date),

    FOREIGN KEY (batch_id)
    REFERENCES batch(batch_id)
    ON DELETE CASCADE
);
CREATE TABLE booking (
    booking_id INT AUTO_INCREMENT PRIMARY KEY,
    trekker_id INT NOT NULL,
    batch_id INT NOT NULL,
    booking_date DATE NOT NULL DEFAULT (CURRENT_DATE),
    amount_paid DECIMAL(10,2) DEFAULT 0,
    payment_status VARCHAR(10) DEFAULT 'pending',
    status VARCHAR(10) DEFAULT 'pending',

    UNIQUE (trekker_id, batch_id),

    CHECK (amount_paid >= 0),

    CHECK (payment_status IN ('pending','paid','refunded')),

    CHECK (status IN ('pending','confirmed','completed','cancelled')),

    FOREIGN KEY (trekker_id)
    REFERENCES trekker(trekker_id),

    FOREIGN KEY (batch_id)
    REFERENCES batch(batch_id)
);
CREATE TABLE gear_item (
    gear_id INT AUTO_INCREMENT PRIMARY KEY,
    gear_name VARCHAR(80) NOT NULL,
    rental_price DECIMAL(8,2) NOT NULL,
    quantity_available INT NOT NULL,

    CHECK (rental_price >= 0),
    CHECK (quantity_available >= 0)
);
CREATE TABLE gear_rental (
    booking_id INT NOT NULL,
    gear_id INT NOT NULL,
    quantity INT NOT NULL,
    rental_days SMALLINT NOT NULL,

    PRIMARY KEY (booking_id, gear_id),

    CHECK (quantity > 0),
    CHECK (rental_days > 0),

    FOREIGN KEY (booking_id)
    REFERENCES booking(booking_id)
    ON DELETE CASCADE,

    FOREIGN KEY (gear_id)
    REFERENCES gear_item(gear_id)
);
CREATE TABLE campsite (
    campsite_id INT AUTO_INCREMENT PRIMARY KEY,
    campsite_name VARCHAR(100) NOT NULL,
    altitude INT NOT NULL,
    capacity INT NOT NULL,

    CHECK (altitude >= 0),
    CHECK (capacity > 0)
);
CREATE TABLE campsite_facility (
    campsite_id INT NOT NULL,
    facility VARCHAR(60) NOT NULL,

    PRIMARY KEY (campsite_id, facility),

    FOREIGN KEY (campsite_id)
    REFERENCES campsite(campsite_id)
    ON DELETE CASCADE
);
CREATE TABLE batch_campsite (
    batch_id INT NOT NULL,
    campsite_id INT NOT NULL,
    day_number SMALLINT NOT NULL,
    night_count SMALLINT DEFAULT 1,

    PRIMARY KEY (batch_id, campsite_id),

    UNIQUE (batch_id, day_number),

    CHECK (day_number >= 1),
    CHECK (night_count >= 0),

    FOREIGN KEY (batch_id)
    REFERENCES batch(batch_id)
    ON DELETE CASCADE,

    FOREIGN KEY (campsite_id)
    REFERENCES campsite(campsite_id)
);
CREATE TABLE payment (
    payment_id INT AUTO_INCREMENT PRIMARY KEY,
    booking_id INT NOT NULL,
    amount DECIMAL(10,2) NOT NULL,
    payment_mode VARCHAR(20) NOT NULL,
    transaction_date DATE DEFAULT (CURRENT_DATE),
    status VARCHAR(10) DEFAULT 'pending',

    CHECK (amount > 0),
    CHECK (status IN ('pending','paid','refunded')),

    FOREIGN KEY (booking_id)
    REFERENCES booking(booking_id)
);
CREATE TABLE review (
    booking_id INT NOT NULL,
    review_id INT NOT NULL DEFAULT 1,
    rating_value TINYINT NOT NULL,
    comments TEXT,
    review_date DATE NOT NULL,

    PRIMARY KEY (booking_id, review_id),

    UNIQUE (booking_id),

    CHECK (rating_value BETWEEN 1 AND 5),

    FOREIGN KEY (booking_id)
    REFERENCES booking(booking_id)
    ON DELETE CASCADE
);
INSERT INTO trek_agency VALUES
(1,'Himalayan Trails Pvt Ltd','HT-2026-01',
'contact@himalayantrails.example');
INSERT INTO trek_route VALUES
(1,'Triund Trek','Easy',2,2875,4500.00,1),
(2,'Kedarkantha Trek','Moderate',5,3810,12500.00,1);
INSERT INTO guide VALUES
(1,'Aarav Mehta',5,1),
(2,'Riya Sharma',3,1);
INSERT INTO guide_certification VALUES
(1,'Wilderness First Aid','2027-12-31'),
(1,'Mountain Guide Level 1','2027-06-30'),
(2,'Wilderness First Aid','2027-10-31');
INSERT INTO trekker VALUES
(1,'Shivika','Gupta','shivika.g@example.com',19,'Moderate'),
(2,'Aanya','Verma','aanya.v@example.com',21,'High');
INSERT INTO trekker_phone VALUES
(1,'9876500001'),
(1,'9876500002'),
(2,'9876500003');
INSERT INTO batch VALUES
(1,1,1,'2026-12-10','2026-12-11',12,'open'),
(2,2,2,'2027-01-05','2027-01-09',10,'open');
INSERT INTO permit VALUES
(1,1,'2026-11-20','Himachal Forest Department','2027-12-31'),
(2,1,'2026-12-01','Uttarakhand Forest Department','2027-12-31');
INSERT INTO booking VALUES
(1,1,1,'2026-11-17',2000.00,'pending','confirmed'),
(2,2,2,'2026-11-17',5000.00,'paid','confirmed');
INSERT INTO gear_item VALUES
(1,'Trekking Pole',150.00,30),
(2,'Sleeping Bag',400.00,15);
INSERT INTO gear_rental VALUES
(1,1,2,2),
(2,2,1,5);
INSERT INTO campsite VALUES
(1,'Laka Glacier Camp',3200,25),
(2,'Juda Ka Talab Camp',2700,30);
INSERT INTO campsite_facility VALUES
(1,'Drinking Water'),
(1,'First Aid'),
(2,'Tent Stay'),
(2,'Drinking Water');
INSERT INTO batch_campsite VALUES
(1,1,1,1),
(2,2,2,1);
INSERT INTO payment VALUES
(1,1,2000.00,'UPI','2026-11-17','paid'),
(2,2,5000.00,'Card','2026-11-17','paid');
INSERT INTO review VALUES
(2,1,5,'Well organised trek and helpful guide.','2027-01-12');
SHOW TABLES;
SELECT * FROM trek_agency;
SELECT * FROM trek_route;
SELECT * FROM guide;
SELECT * FROM trekker;
SELECT * FROM batch;
SELECT * FROM booking;
SELECT * FROM payment;
SELECT * FROM review;
DESCRIBE trek_agency;
DESCRIBE trek_route;
DELIMITER $$

DROP PROCEDURE IF EXISTS sp_batch_booking_manifest$$

CREATE PROCEDURE sp_batch_booking_manifest(IN p_batch_id INT)
BEGIN
    DECLARE v_done BOOLEAN DEFAULT FALSE;
    DECLARE v_id INT;
    DECLARE v_name VARCHAR(101);
    DECLARE v_route VARCHAR(100);
    DECLARE v_status VARCHAR(10);

    DECLARE c CURSOR FOR
        SELECT b.booking_id,
               CONCAT(t.first_name, ' ', t.last_name),
               r.route_name,
               b.status
        FROM booking b
        JOIN trekker t ON t.trekker_id = b.trekker_id
        JOIN batch bt ON bt.batch_id = b.batch_id
        JOIN trek_route r ON r.route_id = bt.route_id
        WHERE b.batch_id = p_batch_id
        ORDER BY b.booking_id;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = TRUE;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION RESIGNAL;

    OPEN c;

    read_loop: LOOP
        FETCH c INTO v_id, v_name, v_route, v_status;

        IF v_done THEN
            LEAVE read_loop;
        END IF;

        SELECT v_id AS booking_id,
               v_name AS trekker_name,
               v_route AS route_name,
               v_status AS booking_status;
    END LOOP;

    CLOSE c;
END$$

DELIMITER ;
CALL sp_refresh_batch_capacity_status(@n);

SELECT @n AS batches_processed;
DELIMITER $$

DROP TRIGGER IF EXISTS trg_payment_after_insert$$

CREATE TRIGGER trg_payment_after_insert
AFTER INSERT ON payment
FOR EACH ROW
BEGIN
    DECLARE v_price DECIMAL(10,2);
    DECLARE v_paid DECIMAL(10,2);

    IF NEW.status = 'paid' THEN

        SELECT r.base_price INTO v_price
        FROM booking b
        JOIN batch bt ON bt.batch_id = b.batch_id
        JOIN trek_route r ON r.route_id = bt.route_id
        WHERE b.booking_id = NEW.booking_id;

        SELECT COALESCE(SUM(amount),0) INTO v_paid
        FROM payment
        WHERE booking_id = NEW.booking_id
          AND status = 'paid';

        IF v_paid > v_price THEN
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Payment exceeds the route price';
        END IF;

        UPDATE booking
        SET amount_paid = v_paid,
            payment_status = IF(v_paid >= v_price, 'paid', 'pending'),
            status = IF(
                v_paid >= v_price AND status = 'pending',
                'confirmed',
                status
            )
        WHERE booking_id = NEW.booking_id;

    END IF;
END$$

DELIMITER ;
DELIMITER $$

DROP TRIGGER IF EXISTS trg_gear_rental_before_update$$

CREATE TRIGGER trg_gear_rental_before_update
BEFORE UPDATE ON gear_rental
FOR EACH ROW
BEGIN
    DECLARE v_stock INT DEFAULT NULL;

    SELECT quantity_available INTO v_stock
    FROM gear_item
    WHERE gear_id = NEW.gear_id;

    IF NEW.quantity <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Rental quantity must be greater than zero';
    END IF;

    IF NEW.quantity > v_stock THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Rental quantity exceeds available gear stock';
    END IF;

    IF NEW.rental_days <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Rental days must be greater than zero';
    END IF;
END$$

DELIMITER ;
SHOW PROCEDURE STATUS
WHERE Db = 'trekking_expedition';
SHOW TRIGGERS;
