-- 5_cleanup.sql - removes the demo offering and its enrollments.
DELETE FROM enrollments
 WHERE offering_id IN (SELECT offering_id FROM course_offerings WHERE section_no = 99);
DELETE FROM course_offerings WHERE section_no = 99;
COMMIT;
