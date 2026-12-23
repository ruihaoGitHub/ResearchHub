-- Account lifecycle extensions. Business tables remain unchanged.
CREATE TABLE deployment_state (
 id TINYINT PRIMARY KEY CHECK(id=1), mode ENUM('production','demo') NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
CREATE TABLE account_control (
 user_id INT PRIMARY KEY, must_change BOOLEAN NOT NULL DEFAULT TRUE,
 version BIGINT UNSIGNED NOT NULL DEFAULT 1,
 FOREIGN KEY(user_id) REFERENCES user_account(user_account_user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
CREATE TABLE account_audit (
 id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY, actor_id INT NOT NULL,
 target_id INT NOT NULL, event VARCHAR(30) NOT NULL, occurred_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(actor_id) REFERENCES user_account(user_account_user_id),
 FOREIGN KEY(target_id) REFERENCES user_account(user_account_user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
DELIMITER $$
CREATE PROCEDURE sp_bootstrap_admin(IN login_name VARCHAR(80), IN display_name VARCHAR(80), IN credential VARCHAR(255))
BEGIN
 DECLARE uid INT; DECLARE lock_id INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT id INTO lock_id FROM deployment_state WHERE id=1 FOR UPDATE;
 IF lock_id IS NULL OR EXISTS(SELECT 1 FROM user_account WHERE user_account_system_role='admin') THEN
 SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Administrator already exists or deployment is not initialized'; END IF;
 INSERT INTO user_account(user_account_login_name,user_account_password_hash,user_account_display_name,user_account_system_role,user_account_account_status,user_account_created_at)
 VALUES(login_name,credential,display_name,'admin','active',NOW());
 SET uid=LAST_INSERT_ID();
 INSERT INTO account_control VALUES(uid,TRUE,1);
 INSERT INTO account_audit(actor_id,target_id,event) VALUES(uid,uid,'bootstrap');
 COMMIT;
END$$
CREATE PROCEDURE sp_manage_account(IN actor INT, IN operation VARCHAR(20), IN target INT,
 IN login_name VARCHAR(80), IN display_name VARCHAR(80), IN role_code VARCHAR(20),
 IN credential VARCHAR(255), IN identity_no VARCHAR(30), IN department VARCHAR(100), IN class_name VARCHAR(80), IN email VARCHAR(160))
BEGIN
 DECLARE uid INT; DECLARE target_role VARCHAR(20);
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 IF NOT EXISTS(SELECT 1 FROM user_account u LEFT JOIN account_control c ON c.user_id=u.user_account_user_id
 WHERE u.user_account_user_id=actor AND u.user_account_system_role='admin' AND u.user_account_account_status='active' AND COALESCE(c.must_change,0)=0)
 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Account management requires an active administrator'; END IF;
 IF operation='create' THEN
  IF role_code NOT IN ('teacher','student') OR login_name='' OR display_name='' OR identity_no='' OR department='' OR (role_code='student' AND class_name='') OR credential NOT LIKE 'scrypt2$%' THEN
   SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid account details'; END IF;
  INSERT INTO user_account(user_account_login_name,user_account_password_hash,user_account_display_name,user_account_system_role,user_account_account_status,user_account_email,user_account_created_at)
  VALUES(login_name,credential,display_name,role_code,'active',NULLIF(email,''),NOW());
  SET uid=LAST_INSERT_ID();
  IF role_code='teacher' THEN
   INSERT INTO teacher_profile(user_account_user_id,teacher_profile_employee_no,teacher_profile_department) VALUES(uid,identity_no,department);
  ELSE
   INSERT INTO student_profile(user_account_user_id,student_profile_student_no,student_profile_class_name,student_profile_major) VALUES(uid,identity_no,class_name,department);
  END IF;
  INSERT INTO account_control VALUES(uid,TRUE,1);
 ELSE
  SET uid=target;
  SELECT user_account_system_role INTO target_role FROM user_account WHERE user_account_user_id=uid FOR UPDATE;
  IF target_role IS NULL OR target_role NOT IN ('teacher','student') THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Only teacher and student accounts may be managed here'; END IF;
  IF operation='reset' AND credential LIKE 'scrypt2$%' THEN
   UPDATE user_account SET user_account_password_hash=credential WHERE user_account_user_id=uid;
   INSERT INTO account_control VALUES(uid,TRUE,1) ON DUPLICATE KEY UPDATE must_change=TRUE,version=version+1;
  ELSEIF operation IN ('disable','enable') THEN
   UPDATE user_account SET user_account_account_status=IF(operation='disable','disabled','active') WHERE user_account_user_id=uid;
   INSERT INTO account_control VALUES(uid,FALSE,1) ON DUPLICATE KEY UPDATE version=version+1;
  ELSE SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Invalid account operation'; END IF;
 END IF;
 INSERT INTO account_audit(actor_id,target_id,event) VALUES(actor,uid,operation);
 COMMIT;
END$$
CREATE PROCEDURE sp_change_account_password(IN actor INT, IN current_credential VARCHAR(255), IN new_credential VARCHAR(255))
BEGIN
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 UPDATE user_account SET user_account_password_hash=new_credential
 WHERE user_account_user_id=actor AND user_account_account_status='active'
 AND BINARY user_account_password_hash=BINARY current_credential AND new_credential LIKE 'scrypt2$%';
 IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Password update rejected'; END IF;
 INSERT INTO account_control VALUES(actor,FALSE,1) ON DUPLICATE KEY UPDATE must_change=FALSE,version=version+1;
 INSERT INTO account_audit(actor_id,target_id,event) VALUES(actor,actor,'password_change');
 COMMIT;
END$$
CREATE PROCEDURE sp_recover_admin(IN login_name VARCHAR(80), IN credential VARCHAR(255))
BEGIN
 DECLARE uid INT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 SELECT user_account_user_id INTO uid FROM user_account WHERE user_account_login_name=login_name AND user_account_system_role='admin' FOR UPDATE;
 IF uid IS NULL OR credential NOT LIKE 'scrypt2$%' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Administrator recovery rejected'; END IF;
 UPDATE user_account SET user_account_password_hash=credential,user_account_account_status='active' WHERE user_account_user_id=uid;
 INSERT INTO account_control VALUES(uid,TRUE,1) ON DUPLICATE KEY UPDATE must_change=TRUE,version=version+1;
 INSERT INTO account_audit(actor_id,target_id,event) VALUES(uid,uid,'recovery');
 COMMIT;
END$$
DELIMITER ;
