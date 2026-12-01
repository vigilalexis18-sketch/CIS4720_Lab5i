/* ==========================================================================
   lab5i_starter.sql
   CIS 4720 Database Management and SQL
   In Class Lab 5i, Loops and Cursors

   WHAT THIS FILE IS
   Lab 5h finished, plus a numbered heading for every step of Lab 5i.

   WHAT IT ALREADY BUILDS
     1. Everything from Labs 5d to 5g
     2. Everything from Lab 5h: class_stats, count_scores, student_standing,
        the checking versions of add_score and record_attendance, Ana Lopez
        as student 7, and calculate_gpa and the gpa column widened to
        DECIMAL(5,2) so a perfect 100.00 fits

   HOW TO RUN IT
   One statement at a time. Put the cursor on it and press Ctrl + E twice.
   Anything that runs from CREATE down to END (a function, a trigger or a
   procedure) is ONE statement, however many semicolons are inside it.
   Select the whole block and run the selection. No DELIMITER lines.

   LABELING AND COMMENTING IS REQUIRED
   Above every statement you write, put a short comment in your own words
   saying what it does. The comments are graded.

   SESSION VARIABLES (the ones that start with @)
   A session variable lasts only as long as your connection. When a step
   has a CALL followed by SELECT @something, select BOTH lines and run them
   together as one selection, so they are sure to use the same connection.
   ========================================================================== */


-- =================================================================
-- SETUP. Run these three first, one at a time, while you are still
-- connected to information_schema.
-- =================================================================

-- every schema on this server. cis_students_db may or may not be listed.
show databases;

-- make yours. IF NOT EXISTS means it is safe to run twice.
create database if not exists cis_students_db;

-- switch into it, so everything below lands in the right place.
use cis_students_db;

SELECT DATABASE();

SHOW TABLES;

CALL list_students();


-- ==================================================================
-- FROM LAB 5D. students. student_id is a surrogate key the server fills in.
-- ==================================================================
CREATE TABLE students (
    student_id INT AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(40) NOT NULL,
    last_name  VARCHAR(40) NOT NULL,
    gpa        FLOAT(4,2)
);
INSERT INTO students VALUES (NULL,'Jenna','Wilson',NULL);
INSERT INTO students VALUES (NULL,'Robert','Reese',NULL);
INSERT INTO students VALUES (NULL,'Maria Elena','Jimenez',NULL);
INSERT INTO students VALUES (NULL,'Inder','Singh',NULL);
INSERT INTO students (first_name,last_name) VALUES ('Rita','Nunez');
INSERT INTO students (first_name,last_name) VALUES ('James','Toor');

-- ==================================================================
-- James was student 6. Deleting him is why the counter says 7.
-- ==================================================================
DELETE FROM students WHERE first_name = 'James' AND last_name = 'Toor';

-- ==================================================================
-- FROM LAB 5D. test_scores, linked to students by a foreign key.
-- ==================================================================
CREATE TABLE test_scores (
    test_score_id INT AUTO_INCREMENT PRIMARY KEY,
    test_name     VARCHAR(20) NOT NULL,
    student_id    INT NOT NULL,
    score         FLOAT,
    FOREIGN KEY (student_id) REFERENCES students(student_id)
);
INSERT INTO test_scores VALUES (NULL,'quiz1',1,90),(NULL,'quiz1',2,85),(NULL,'quiz1',3,95),
 (NULL,'quiz2',1,80),(NULL,'quiz2',2,72),(NULL,'quiz2',3,88),(NULL,'quiz2',4,91),
 (NULL,'quiz3',2,95),(NULL,'quiz3',3,94),(NULL,'quiz3',4,74);

-- ==================================================================
-- FROM LAB 5D. The student_scores view.
-- ==================================================================
CREATE VIEW student_scores AS
SELECT s.student_id,
       CONCAT(s.first_name, ' ', s.last_name) AS student_name,
       t.test_name,
       t.score
FROM students s
LEFT OUTER JOIN test_scores t ON s.student_id = t.student_id;

-- ==================================================================
-- FROM LAB 5D. The calculate_gpa function. Select the whole block from
-- CREATE FUNCTION down to END and run the selection.
-- ==================================================================
CREATE FUNCTION calculate_gpa(p_student_id INT)
RETURNS DECIMAL(4,2)
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_gpa DECIMAL(4,2);

    SELECT ROUND(AVG(score), 2)
    INTO v_gpa
    FROM test_scores
    WHERE student_id = p_student_id
      AND score IS NOT NULL;

    RETURN IFNULL(v_gpa, 0.00);
END;

-- ==================================================================
-- Fill in every gpa using the function.
-- ==================================================================
UPDATE students SET gpa = calculate_gpa(student_id);

-- ==================================================================
-- FROM LAB 5E. attendance, with its surrogate key starting at 500.
-- ==================================================================
CREATE TABLE attendance (
    attendance_id INT AUTO_INCREMENT PRIMARY KEY,
    student_id    INT NOT NULL,
    attended_on   DATE,
    status        VARCHAR(10),
    FOREIGN KEY (student_id) REFERENCES students(student_id)
) AUTO_INCREMENT = 500;
INSERT INTO attendance (student_id, attended_on, status) VALUES (1,'2026-10-05','present');
INSERT INTO attendance (student_id, attended_on, status) VALUES (2,'2026-10-05','absent');
INSERT INTO attendance (student_id, attended_on, status) VALUES (3,'2026-10-06','present');

-- ==================================================================
-- FROM LAB 5E. The BEFORE INSERT trigger. Select the whole block and run the selection.
-- ==================================================================
CREATE TRIGGER trg_attendance_before_insert
BEFORE INSERT ON attendance
FOR EACH ROW
BEGIN
    IF NEW.attended_on IS NULL THEN
        SET NEW.attended_on = CURDATE();
    END IF;
    SET NEW.status = UPPER(NEW.status);
END;

-- ==================================================================
-- FROM LAB 5E. The AFTER DELETE trigger. Select the whole block and run the selection.
-- ==================================================================
CREATE TRIGGER trg_scores_after_delete
AFTER DELETE ON test_scores
FOR EACH ROW
BEGIN
    UPDATE students
    SET gpa = calculate_gpa(OLD.student_id)
    WHERE student_id = OLD.student_id;
END;

-- ==================================================================
-- FROM LAB 5E Step 9. The row the BEFORE trigger filled in. It becomes 503.
-- ==================================================================
INSERT INTO attendance (student_id, status) VALUES (4,'present');

-- ==================================================================
-- FROM LAB 5F Step 6. list_students, highest gpa first.
-- ==================================================================
CREATE PROCEDURE list_students()
BEGIN
    SELECT student_id, first_name, last_name, gpa
    FROM students
    ORDER BY gpa DESC;
END;

-- ==================================================================
-- FROM LAB 5F Step 4. student_report.
-- ==================================================================
CREATE PROCEDURE student_report(IN p_student_id INT)
BEGIN
    SELECT student_name, test_name, score
    FROM student_scores
    WHERE student_id = p_student_id;
END;

-- ==================================================================
-- FROM LAB 5F Step 7. scores_for_test.
-- ==================================================================
CREATE PROCEDURE scores_for_test(IN p_test_name VARCHAR(20))
BEGIN
    SELECT student_name, score
    FROM student_scores
    WHERE test_name = p_test_name
    ORDER BY score DESC;
END;

-- ==================================================================
-- FROM LAB 5G Step 3. add_score. Select the whole block.
-- ==================================================================
CREATE PROCEDURE add_score(IN p_test_name VARCHAR(20),
                           IN p_student_id INT,
                           IN p_score FLOAT)
BEGIN
    INSERT INTO test_scores (test_name, student_id, score)
    VALUES (p_test_name, p_student_id, p_score);

    UPDATE students
    SET gpa = calculate_gpa(p_student_id)
    WHERE student_id = p_student_id;
END;

-- ==================================================================
-- FROM LAB 5G Step 4. Rita's first score and Jenna's quiz4.
-- ==================================================================
CALL add_score('quiz4', 5, 88);
CALL add_score('quiz4', 1, 100);

-- ==================================================================
-- FROM LAB 5G Step 5. record_attendance. Select the whole block.
-- ==================================================================
CREATE PROCEDURE record_attendance(IN p_student_id INT,
                                   IN p_status VARCHAR(10))
BEGIN
    INSERT INTO attendance (student_id, status)
    VALUES (p_student_id, p_status);
END;

-- ==================================================================
-- FROM LAB 5G Step 6. Becomes attendance row 504.
-- ==================================================================
CALL record_attendance(2, 'absent');

-- ==================================================================
-- FROM LAB 5G Step 7. remove_score. Select the whole block.
-- ==================================================================
CREATE PROCEDURE remove_score(IN p_student_id INT,
                              IN p_test_name VARCHAR(20))
BEGIN
    DELETE FROM test_scores
    WHERE student_id = p_student_id
      AND test_name = p_test_name;
END;

-- ==================================================================
-- FROM LAB 5G Step 8. Jenna back to 85.00.
-- ==================================================================
CALL remove_score(1, 'quiz4');

-- ==================================================================
-- FROM LAB 5G Step 9. The minus 20 that got in, and the cleanup.
-- ==================================================================
CALL add_score('quiz5', 4, -20);
CALL remove_score(4, 'quiz5');

-- ==================================================================
-- FROM LAB 5H Step 5. class_stats. Select the whole block.
-- ==================================================================
CREATE PROCEDURE class_stats()
BEGIN
    DECLARE v_students INT DEFAULT 0;
    DECLARE v_scores INT DEFAULT 0;
    DECLARE v_average DECIMAL(5,2);

    SELECT COUNT(*) INTO v_students FROM students;

    SELECT COUNT(*), ROUND(AVG(score), 2)
    INTO v_scores, v_average
    FROM test_scores;

    SELECT v_students AS students, v_scores AS scores, v_average AS class_average;
END;

-- ==================================================================
-- FROM LAB 5H Step 6. count_scores, with an OUT parameter.
-- ==================================================================
CREATE PROCEDURE count_scores(IN p_student_id INT, OUT p_count INT)
BEGIN
    SELECT COUNT(*)
    INTO p_count
    FROM test_scores
    WHERE student_id = p_student_id;
END;

-- ==================================================================
-- FROM LAB 5H Step 7. Ana Lopez becomes student 7.
-- ==================================================================
INSERT INTO students (first_name, last_name) VALUES ('Ana', 'Lopez');

-- ==================================================================
-- FROM LAB 5H Step 7. calculate_gpa rebuilt so it can hold 100.00.
-- ==================================================================
DROP FUNCTION IF EXISTS calculate_gpa;
CREATE FUNCTION calculate_gpa(p_student_id INT)
RETURNS DECIMAL(5,2)
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_gpa DECIMAL(5,2);

    SELECT ROUND(AVG(score), 2)
    INTO v_gpa
    FROM test_scores
    WHERE student_id = p_student_id
      AND score IS NOT NULL;

    RETURN IFNULL(v_gpa, 0.00);
END;

-- ==================================================================
-- FROM LAB 5H Step 7. The gpa column widened to match.
-- ==================================================================
ALTER TABLE students MODIFY gpa DECIMAL(5,2);

-- ==================================================================
-- FROM LAB 5H Step 7. Ana's 100, which now fits.
-- ==================================================================
INSERT INTO test_scores (test_name, student_id, score) VALUES ('quiz1', 7, 100);
UPDATE students SET gpa = calculate_gpa(7) WHERE student_id = 7;

-- ==================================================================
-- FROM LAB 5H Step 8. student_standing. Select the whole block.
-- ==================================================================
CREATE PROCEDURE student_standing(IN p_student_id INT,
                                  OUT p_standing VARCHAR(20))
BEGIN
    DECLARE v_gpa DECIMAL(5,2);

    SELECT gpa
    INTO v_gpa
    FROM students
    WHERE student_id = p_student_id;

    IF v_gpa IS NULL THEN
        SET p_standing = 'No such student';
    ELSEIF v_gpa >= 90 THEN
        SET p_standing = 'Honors';
    ELSEIF v_gpa >= 85 THEN
        SET p_standing = 'Good standing';
    ELSE
        SET p_standing = 'Needs support';
    END IF;
END;

-- ==================================================================
-- FROM LAB 5H Step 9. add_score rebuilt with a check.
-- ==================================================================
DROP PROCEDURE IF EXISTS add_score;
CREATE PROCEDURE add_score(IN p_test_name VARCHAR(20),
                           IN p_student_id INT,
                           IN p_score FLOAT)
BEGIN
    IF p_score < 0 OR p_score > 100 THEN
        SELECT 'Score must be between 0 and 100' AS message;
    ELSE
        INSERT INTO test_scores (test_name, student_id, score)
        VALUES (p_test_name, p_student_id, p_score);

        UPDATE students
        SET gpa = calculate_gpa(p_student_id)
        WHERE student_id = p_student_id;
    END IF;
END;

-- ==================================================================
-- FROM LAB 5H Step 9. Robert's quiz5.
-- ==================================================================
CALL add_score('quiz5', 2, 91);

-- ==================================================================
-- FROM LAB 5H Step 10. record_attendance rebuilt with a check.
-- ==================================================================
DROP PROCEDURE IF EXISTS record_attendance;
CREATE PROCEDURE record_attendance(IN p_student_id INT,
                                   IN p_status VARCHAR(10))
BEGIN
    DECLARE v_found INT DEFAULT 0;

    SELECT COUNT(*)
    INTO v_found
    FROM students
    WHERE student_id = p_student_id;

    IF v_found = 0 THEN
        SELECT 'No such student' AS message;
    ELSE
        INSERT INTO attendance (student_id, status)
        VALUES (p_student_id, p_status);
    END IF;
END;

-- ==================================================================
-- FROM LAB 5H Step 10. Becomes attendance row 505.
-- ==================================================================
CALL record_attendance(3, 'late');


-- ======================================================================
-- CHECKS. Six students, highest gpa first: 100.00, 92.33, 88.00, 85.75,
-- 85.00, 82.50. attendance should show ids 500 to 505.
-- ======================================================================

CALL list_students();
SELECT * FROM attendance;


-- ######################################################################
-- YOUR LAB 5I WORK STARTS BELOW THIS LINE
--
-- LABELING AND COMMENTING IS REQUIRED. It is worth a full point.
--
-- You write Steps 6 and 9 yourself, plus the table in Step 8. Steps 4, 5
-- and 8 are skeletons with gaps. Steps 3 and 7 are printed in the handout.
-- ######################################################################


-- =================================================================
-- STEP 3. A WHILE loop, count_to
--
-- Copy this one from the handout and call it twice.
-- =================================================================

-- Creates a procedure that counts from 1 to a given limit.
CREATE PROCEDURE count_to(IN p_limit INT)
BEGIN
    DECLARE v_i INT DEFAULT 1;
    DECLARE v_list VARCHAR(255) DEFAULT '';

    WHILE v_i <= p_limit DO
        IF v_list = '' THEN
            SET v_list = v_i;
        ELSE
            SET v_list = CONCAT(v_list, ', ', v_i);
        END IF;

        SET v_i = v_i + 1;
    END WHILE;

    SELECT v_list AS numbers;
END;

-- Displays the numbers from 1 through 5.
CALL count_to(5);

-- Checks what happens when the starting condition is false.
CALL count_to(0);


-- =================================================================
-- STEP 4. A REPEAT loop, count_down
--
-- Copy the skeleton and write the body of the loop.
-- =================================================================

-- Creates a procedure that counts down from a starting number to 1.
CREATE PROCEDURE count_down(IN p_start INT)
BEGIN
    DECLARE v_i INT;
    DECLARE v_list VARCHAR(255) DEFAULT '';

    SET v_i = p_start;

    REPEAT
        IF v_list = '' THEN
            SET v_list = v_i;
        ELSE
            SET v_list = CONCAT(v_list, ', ', v_i);
        END IF;

        SET v_i = v_i - 1;
    UNTIL v_i < 1
    END REPEAT;

    SELECT v_list AS numbers;
END;

-- Displays the numbers counting down from 5 to 1.
CALL count_down(5);

-- Checks that the repeat loop runs at least once.
CALL count_down(0);


-- =================================================================
-- STEP 5. A LOOP with LEAVE, count_by
--
-- Copy the skeleton and write the IF that leaves the loop.
-- =================================================================

-- Creates a procedure that counts by a given number up to a limit.
CREATE PROCEDURE count_by(IN p_limit INT, IN p_step INT)
BEGIN
    DECLARE v_i INT;
    DECLARE v_list VARCHAR(255) DEFAULT '';

    SET v_i = p_step;

    count_loop: LOOP
        IF v_i > p_limit THEN
            LEAVE count_loop;
        END IF;

        IF v_list = '' THEN
            SET v_list = v_i;
        ELSE
            SET v_list = CONCAT(v_list, ', ', v_i);
        END IF;

        SET v_i = v_i + p_step;
    END LOOP count_loop;

    SELECT v_list AS numbers;
END;

-- Displays multiples of 5 up to 20.
CALL count_by(20, 5);

-- Displays multiples of 3 without going over 10.
CALL count_by(10, 3);


-- =================================================================
-- STEP 6. A loop that does real work, recalc_all_gpas
--
-- Most of this one is yours. The handout walks you through it.
-- =================================================================

-- Recalculates each student's GPA and counts the number of loop passes.
CREATE PROCEDURE recalc_all_gpas(OUT p_passes INT)
BEGIN
    DECLARE v_id INT;
    DECLARE v_last INT;

    SET p_passes = 0;

    SELECT MIN(student_id), MAX(student_id)
    INTO v_id, v_last
    FROM students;

    WHILE v_id <= v_last DO
        UPDATE students
        SET gpa = calculate_gpa(v_id)
        WHERE student_id = v_id;

        SET p_passes = p_passes + 1;
        SET v_id = v_id + 1;
    END WHILE;
END;

-- Resets all student GPAs to zero to test the procedure.
UPDATE students SET gpa = 0;

-- Verifies that all GPAs were reset.
CALL list_students();

-- Recalculates the GPAs and displays the number of passes.
CALL recalc_all_gpas(@passes);
SELECT @passes;

-- Checks that all student GPAs were restored correctly.
CALL list_students();


-- =================================================================
-- STEP 7. Your first cursor, honor_roll
--
-- Copy this one from the handout. It is long, so read the comments.
-- =================================================================

-- Lists students with a GPA of 85 or higher using a cursor.
CREATE PROCEDURE honor_roll()
BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_name VARCHAR(85);
    DECLARE v_gpa DECIMAL(5,2);
    DECLARE v_list VARCHAR(500) DEFAULT '';

    DECLARE honor_cursor CURSOR FOR
        SELECT CONCAT(first_name, ' ', last_name), gpa
        FROM students
        WHERE gpa >= 85
        ORDER BY gpa DESC;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    OPEN honor_cursor;

    read_loop: LOOP
        FETCH honor_cursor INTO v_name, v_gpa;

        IF v_done = 1 THEN
            LEAVE read_loop;
        END IF;

        IF v_list = '' THEN
            SET v_list = CONCAT(v_name, ' ', v_gpa);
        ELSE
            SET v_list = CONCAT(v_list, ', ', v_name, ' ', v_gpa);
        END IF;
    END LOOP read_loop;

    CLOSE honor_cursor;

    SELECT v_list AS honor_roll;
END;

-- Displays all students who qualify for the honor roll.
CALL honor_roll();


-- =================================================================
-- STEP 8. The report_card table and make_report_cards
--
-- Write the CREATE TABLE. Copy the skeleton and fill the gap.
-- =================================================================

-- Creates a table to store each student's report card.
CREATE TABLE report_card (
    report_id INT AUTO_INCREMENT PRIMARY KEY,
    student_id INT,
    student_name VARCHAR(85),
    gpa DECIMAL(5,2),
    standing VARCHAR(20),
    made_on DATE
);

DESCRIBE report_card;

-- Creates a report card for each student using a cursor.
CREATE PROCEDURE make_report_cards()
BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_id INT;
    DECLARE v_name VARCHAR(85);
    DECLARE v_gpa DECIMAL(5,2);
    DECLARE v_standing VARCHAR(20);

    DECLARE student_cursor CURSOR FOR
        SELECT student_id, CONCAT(first_name, ' ', last_name), gpa
        FROM students
        ORDER BY student_id;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    TRUNCATE TABLE report_card;

    OPEN student_cursor;

    card_loop: LOOP
        FETCH student_cursor INTO v_id, v_name, v_gpa;

        IF v_done = 1 THEN
            LEAVE card_loop;
        END IF;

        CALL student_standing(v_id, v_standing);

        INSERT INTO report_card
            (student_id, student_name, gpa, standing, made_on)
        VALUES
            (v_id, v_name, v_gpa, v_standing, CURDATE());

    END LOOP card_loop;

    CLOSE student_cursor;
END;

SHOW CREATE PROCEDURE make_report_cards;

-- =================================================================
-- STEP 9. Run the reports twice, and list your routines
-- =================================================================

-- Generates a report card for every student.
CALL make_report_cards();

-- Displays all the student report cards.
SELECT * FROM report_card;

-- Runs the procedure again to check for duplicate report cards.
CALL make_report_cards();

-- Checks that the table still contains only six report cards.
SELECT * FROM report_card;

-- If DELETE was used instead of TRUNCATE, the previous rows
-- would be removed, but the AUTO_INCREMENT counter would
-- not reset. The new report IDs would start at 7 instead of 1.

-- Displays all the functions and procedures in the database.
SELECT ROUTINE_NAME, ROUTINE_TYPE
FROM information_schema.ROUTINES
WHERE ROUTINE_SCHEMA = 'cis_students_db'
ORDER BY ROUTINE_TYPE, ROUTINE_NAME;

-- =================================================================
-- STEP 10 and 11. Push to GitHub and submit the URL
--
-- Nothing to write here. Follow the handout.
-- =================================================================

-- your comment goes here
-- your statements go here
