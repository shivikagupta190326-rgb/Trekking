USE trekking_expedition;
DROP TRIGGER IF EXISTS trg_payment_after_insert;
DROP TRIGGER IF EXISTS trg_gear_rental_before_update;
DROP PROCEDURE IF EXISTS sp_batch_booking_manifest;
DROP PROCEDURE IF EXISTS sp_refresh_batch_capacity_status;
DROP PROCEDURE IF EXISTS sp_register_booking;
DROP PROCEDURE IF EXISTS sp_record_payment;
DROP FUNCTION IF EXISTS fn_seats_available;
DROP FUNCTION IF EXISTS fn_booking_balance;
DELIMITER $$
CREATE FUNCTION fn_seats_available(p_batch_id INT) RETURNS INT READS SQL DATA
BEGIN
 DECLARE v_max INT DEFAULT NULL; DECLARE v_booked INT DEFAULT 0; DECLARE v_result INT DEFAULT NULL;
 DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_max=NULL;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION SET v_result=NULL;
 SELECT max_participants INTO v_max FROM batch WHERE batch_id=p_batch_id;
 IF v_max IS NULL THEN RETURN NULL; END IF;
 SELECT COUNT(*) INTO v_booked FROM booking WHERE batch_id=p_batch_id AND status<>'cancelled';
 SET v_result=GREATEST(v_max-v_booked,0); RETURN v_result;
END$$
CREATE FUNCTION fn_booking_balance(p_booking_id INT) RETURNS DECIMAL(10,2) READS SQL DATA
BEGIN
 DECLARE v_price DECIMAL(10,2) DEFAULT NULL; DECLARE v_paid DECIMAL(10,2) DEFAULT NULL; DECLARE v_result DECIMAL(10,2) DEFAULT NULL;
 DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_price=NULL;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION SET v_result=NULL;
 SELECT r.base_price,b.amount_paid INTO v_price,v_paid FROM booking b JOIN batch bt ON bt.batch_id=b.batch_id JOIN trek_route r ON r.route_id=bt.route_id WHERE b.booking_id=p_booking_id;
 IF v_price IS NULL THEN RETURN NULL; END IF;
 SET v_result=GREATEST(v_price-COALESCE(v_paid,0),0); RETURN v_result;
END$$
CREATE TRIGGER trg_payment_after_insert AFTER INSERT ON payment FOR EACH ROW
BEGIN
 DECLARE v_price DECIMAL(10,2); DECLARE v_paid DECIMAL(10,2);
 IF NEW.status='paid' THEN
  SELECT r.base_price INTO v_price FROM booking b JOIN batch bt ON bt.batch_id=b.batch_id JOIN trek_route r ON r.route_id=bt.route_id WHERE b.booking_id=NEW.booking_id;
  SELECT COALESCE(SUM(amount),0) INTO v_paid FROM payment WHERE booking_id=NEW.booking_id AND status='paid';
  IF v_paid>v_price THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Payment exceeds the route price'; END IF;
  UPDATE booking SET amount_paid=v_paid,payment_status=IF(v_paid>=v_price,'paid','pending'),status=IF(v_paid>=v_price AND status='pending','confirmed',status) WHERE booking_id=NEW.booking_id;
 END IF;
END$$
CREATE TRIGGER trg_gear_rental_before_update BEFORE UPDATE ON gear_rental FOR EACH ROW
BEGIN
 DECLARE v_stock INT DEFAULT NULL;
 SELECT quantity_available INTO v_stock FROM gear_item WHERE gear_id=NEW.gear_id;
 IF NEW.quantity<=0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Rental quantity must be greater than zero'; END IF;
 IF NEW.quantity>v_stock THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Rental quantity exceeds available gear stock'; END IF;
 IF NEW.rental_days<=0 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Rental days must be greater than zero'; END IF;
END$$
CREATE PROCEDURE sp_batch_booking_manifest(IN p_batch_id INT)
BEGIN
 DECLARE v_done BOOLEAN DEFAULT FALSE; DECLARE v_id INT; DECLARE v_name VARCHAR(101); DECLARE v_route VARCHAR(100); DECLARE v_status VARCHAR(10);
 DECLARE c CURSOR FOR SELECT b.booking_id,CONCAT(t.first_name,' ',t.last_name),r.route_name,b.status FROM booking b JOIN trekker t ON t.trekker_id=b.trekker_id JOIN batch bt ON bt.batch_id=b.batch_id JOIN trek_route r ON r.route_id=bt.route_id WHERE b.batch_id=p_batch_id ORDER BY b.booking_id;
 DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done=TRUE; DECLARE EXIT HANDLER FOR SQLEXCEPTION RESIGNAL;
 OPEN c; read_loop: LOOP FETCH c INTO v_id,v_name,v_route,v_status; IF v_done THEN LEAVE read_loop; END IF; SELECT v_id AS booking_id,v_name AS trekker_name,v_route AS route_name,v_status AS booking_status; END LOOP; CLOSE c;
END$$
CREATE PROCEDURE sp_refresh_batch_capacity_status(OUT p_batches_processed INT)
BEGIN
 DECLARE v_done BOOLEAN DEFAULT FALSE; DECLARE v_id INT; DECLARE v_capacity INT; DECLARE v_booked INT;
 DECLARE c CURSOR FOR SELECT bt.batch_id,bt.max_participants,COUNT(CASE WHEN b.status<>'cancelled' THEN 1 END) FROM batch bt LEFT JOIN booking b ON b.batch_id=bt.batch_id GROUP BY bt.batch_id,bt.max_participants ORDER BY bt.batch_id;
 DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done=TRUE; DECLARE EXIT HANDLER FOR SQLEXCEPTION RESIGNAL;
 SET p_batches_processed=0; OPEN c; batch_loop: LOOP FETCH c INTO v_id,v_capacity,v_booked; IF v_done THEN LEAVE batch_loop; END IF;
 UPDATE batch SET status=CASE WHEN status IN('open','full') AND v_booked>=v_capacity THEN 'full' WHEN status IN('open','full') THEN 'open' ELSE status END WHERE batch_id=v_id;
 SET p_batches_processed=p_batches_processed+1; END LOOP; CLOSE c;
END$$
CREATE PROCEDURE sp_register_booking(IN p_trekker_id INT,IN p_batch_id INT,OUT p_booking_id INT,OUT p_message VARCHAR(255))
BEGIN
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; SET p_booking_id=NULL; GET DIAGNOSTICS CONDITION 1 p_message=MESSAGE_TEXT; END;
 SET p_booking_id=NULL; SET p_message=NULL; START TRANSACTION; INSERT INTO booking(trekker_id,batch_id) VALUES(p_trekker_id,p_batch_id); SET p_booking_id=LAST_INSERT_ID(); SET p_message='Booking created'; COMMIT;
END$$
CREATE PROCEDURE sp_record_payment(IN p_booking_id INT,IN p_amount DECIMAL(10,2),IN p_mode VARCHAR(20),OUT p_payment_id INT,OUT p_message VARCHAR(255))
BEGIN
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; SET p_payment_id=NULL; GET DIAGNOSTICS CONDITION 1 p_message=MESSAGE_TEXT; END;
 SET p_payment_id=NULL; SET p_message=NULL; START TRANSACTION; INSERT INTO payment(booking_id,amount,payment_mode,status) VALUES(p_booking_id,p_amount,p_mode,'paid'); SET p_payment_id=LAST_INSERT_ID(); SET p_message='Payment recorded; booking totals synchronized'; COMMIT;
END$$
DELIMITER ;
