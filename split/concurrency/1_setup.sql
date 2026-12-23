-- 1_setup.sql - (re)creates a demo offering (section 99) with ONE seat.
-- Run it before each round; run 5_cleanup.sql when finished.
DELETE FROM enrollments
 WHERE offering_id IN (SELECT offering_id FROM course_offerings WHERE section_no = 99);
DELETE FROM course_offerings WHERE section_no = 99;

INSERT INTO course_offerings (course_id, semester_id, section_no, instructor_id, capacity, status)
VALUES (1, 3, 99, 1, 1, 'OPEN');
COMMIT;
