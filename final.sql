CREATE DATABASE IF NOT EXISTS student_management_system_006;
USE student_management_system_006;

-- PHẦN 1: DDL
DROP TABLE IF EXISTS academic_logs;
DROP TABLE IF EXISTS enrollment_details;
DROP TABLE IF EXISTS enrollments;
DROP TABLE IF EXISTS students;
DROP TABLE IF EXISTS courses;


CREATE TABLE courses (
    course_id INT PRIMARY KEY,
    course_name VARCHAR(100) NOT NULL,
    course_code VARCHAR(20) NOT NULL UNIQUE,
    department VARCHAR(50) NOT NULL,
    creation_date DATE NOT NULL
);

CREATE TABLE students (
    student_id INT PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    major VARCHAR(50) NOT NULL,
    phone_number VARCHAR(15) NOT NULL UNIQUE,
    gpa DECIMAL(3,2) DEFAULT 4.00
);

CREATE TABLE enrollments (
    enrollment_id INT PRIMARY KEY,
    course_id INT NOT NULL,
    student_id INT NOT NULL,
    enroll_time DATETIME NOT NULL,
    credits INT NOT NULL,
    status ENUM('Pending', 'Completed', 'Dropped') NOT NULL,
    FOREIGN KEY (course_id) REFERENCES courses(course_id),
    FOREIGN KEY (student_id) REFERENCES students(student_id)
);

CREATE TABLE enrollment_details (
    detail_id INT PRIMARY KEY,
    enrollment_id INT NOT NULL,
    attendance_check VARCHAR(100) NOT NULL,
    detail_date DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (enrollment_id) REFERENCES enrollments(enrollment_id)
);

CREATE TABLE academic_logs (
    log_id INT PRIMARY KEY,
    detail_id INT NOT NULL,
    student_id INT NOT NULL,
    log_time DATETIME NOT NULL,
    note TEXT,
    FOREIGN KEY (detail_id) REFERENCES enrollment_details(detail_id),
    FOREIGN KEY (student_id) REFERENCES students(student_id)
);


-- PHẦN 2: DML

INSERT INTO courses VALUES
(1, 'Java Programming', 'JAVA01', 'CNTT', '2023-12-03'),
(2, 'Data Structures', 'DSA02', 'Computer Science', '1996-11-25'),
(3, 'Database Systems', 'SQL03', 'CNTT', '2001-07-08'),
(4, 'Computer Networks', 'NET04', 'Communication', '1998-01-19'),
(5, 'Artificial Intelligence', 'AI05', 'Computer Science', '2000-09-30');

INSERT INTO students VALUES
(1, 'Nguyen Van Hai', 'Information Systems', '0931112223', 3.8),
(2, 'Tran Thu Ha', 'Software Engineering', '0932223334', 4.0),
(3, 'Le Quoc Tuan', 'Information Security', '0933334445', 3.6),
(4, 'Pham Minh Chau', 'Big Data', '0934445556', 3.9),
(5, 'Hoang Gia Bao', 'Software Engineering', '0935556667', 3.7);

INSERT INTO enrollments VALUES
(7001,1,1,'2024-05-20 08:00:00',3,'Pending'),
(7002,2,2,'2024-05-20 09:30:00',4,'Completed'),
(7003,3,3,'2024-05-20 10:15:00',3,'Pending'),
(7004,4,5,'2024-05-21 07:00:00',3,'Completed'),
(7005,5,4,'2024-05-21 08:45:00',4,'Dropped');

INSERT INTO enrollment_details VALUES
(8001,7002,'Eligible for exam','2024-05-20 10:00:00'),
(8002,7004,'Absent 1 session','2024-05-21 08:00:00'),
(8003,7001,'Currently studying','2024-05-20 09:00:00'),
(8004,7003,'Permitted leave','2024-05-20 11:00:00'),
(8005,7005,'Not attending','2024-05-21 09:00:00');

INSERT INTO academic_logs VALUES
(1,8003,1,'2024-05-20 09:05:00','Class started'),
(2,8001,2,'2024-05-20 10:05:00','Course completed'),
(3,8004,3,'2024-05-20 11:10:00','Arranging makeup'),
(4,8002,5,'2024-05-21 08:10:00','Waiting for grade'),
(5,8005,4,'2024-05-21 09:05:00','Cancelled due to absence');

SET SQL_SAFE_UPDATES = 0;

-- Update credits
UPDATE enrollments e
JOIN courses c ON e.course_id = c.course_id
SET e.credits = e.credits + 1
WHERE e.status = 'Completed' AND c.creation_date < '2000-01-01';

-- Delete logs
DELETE FROM academic_logs 
WHERE log_time < '2024-05-20 00:00:00';

SET SQL_SAFE_UPDATES = 1;

-- PHẦN 3 & 4: QUERIES

SELECT full_name, major, gpa FROM students 
WHERE gpa > 3.8 OR major = 'Software Engineering';

SELECT course_name, course_code FROM courses 
WHERE creation_date BETWEEN '1998-01-01' AND '2001-12-31' 
AND course_code LIKE 'A%';

SELECT enrollment_id, enroll_time, credits FROM enrollments 
ORDER BY credits DESC LIMIT 2 OFFSET 2;

SELECT c.course_name, s.full_name, s.major, e.credits, e.enroll_time
FROM enrollments e JOIN courses c ON e.course_id = c.course_id
JOIN students s ON e.student_id = s.student_id;

SELECT s.full_name, SUM(e.credits) AS total_credits
FROM students s JOIN enrollments e ON s.student_id = e.student_id
WHERE e.status = 'Completed'
GROUP BY s.student_id, s.full_name
HAVING total_credits > 120;

SELECT student_id, full_name, gpa FROM students 
WHERE gpa = (SELECT MAX(gpa) FROM students);

-- PHẦN 5: INDEX & VIEW

CREATE INDEX idx_status_credits ON enrollments(status, credits);

DROP VIEW IF EXISTS student_summary;

CREATE VIEW student_summary AS
SELECT 
    s.full_name,
    COUNT(e.enrollment_id) AS total_courses,
    SUM(IF(e.status != 'Dropped', e.credits, 0)) AS total_credits
FROM students s
LEFT JOIN enrollments e ON s.student_id = e.student_id
GROUP BY s.student_id, s.full_name;

-- PHẦN 6: TRIGGERS

DROP TRIGGER IF EXISTS trg_complete_log;
DROP TRIGGER IF EXISTS trg_gpa_increase;

DELIMITER //
CREATE TRIGGER trg_complete_log
AFTER UPDATE ON enrollments
FOR EACH ROW
BEGIN
    IF NEW.status = 'Completed' AND OLD.status != 'Completed' THEN
        INSERT INTO academic_logs (detail_id, student_id, log_time, note)
        SELECT detail_id, NEW.student_id, NOW(), 'Course completed'
        FROM enrollment_details 
        WHERE enrollment_id = NEW.enrollment_id LIMIT 1;
    END IF;
END //
DELIMITER ;

DELIMITER //

CREATE TRIGGER trg_gpa_increase
AFTER INSERT ON enrollments
FOR EACH ROW
BEGIN
    IF NEW.status = 'Completed' THEN
        UPDATE students 
        SET gpa = LEAST(gpa + 0.1, 4.00)
        WHERE student_id = NEW.student_id;
    END IF;
END //
DELIMITER ;

-- PHẦN 7: STORED PROCEDURES

DROP PROCEDURE IF EXISTS sp_student_progress;
DROP PROCEDURE IF EXISTS sp_reassign_student;

DELIMITER //
CREATE PROCEDURE sp_student_progress(IN p_student_id INT, OUT result VARCHAR(50))
BEGIN
    DECLARE total INT DEFAULT 0;
    
    SELECT SUM(credits) INTO total 
    FROM enrollments 
    WHERE student_id = p_student_id AND status = 'Completed';
    
    IF total > 100 THEN 
        SET result = 'Excellent progress';
    ELSEIF total = 100 THEN 
        SET result = 'Target met';
    ELSE 
        SET result = 'Normal progress';
    END IF;
END //
DELIMITER ;

DELIMITER //

CREATE PROCEDURE sp_reassign_student(IN p_enroll_id INT, IN p_new_student INT)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION 
    BEGIN
        ROLLBACK;
    END;
    
    START TRANSACTION;
    
    UPDATE enrollments 
    SET student_id = p_new_student 
    WHERE enrollment_id = p_enroll_id;
    
    INSERT INTO academic_logs (detail_id, student_id, log_time, note)
    SELECT detail_id, p_new_student, NOW(), 'Student reassigned'
    FROM enrollment_details 
    WHERE enrollment_id = p_enroll_id LIMIT 1;
    
    COMMIT;
END //
DELIMITER ;