-- 04_data.sql - sample data (run 5th)
-- =====================================================================
-- 4. SAMPLE DATA (IDs generated in insert order on a fresh schema)
-- =====================================================================
INSERT INTO colleges (college_name) VALUES ('Engineering');
INSERT INTO departments (college_id, dept_name) VALUES (1, 'Computer Science');
INSERT INTO faculty (dept_id, faculty_name, email) VALUES (1, 'Dr. Smith', 'smith@uni.edu');
INSERT INTO faculty (dept_id, faculty_name, email) VALUES (1, 'Dr. Jones', 'jones@uni.edu');
INSERT INTO classrooms (building, room_no, capacity) VALUES ('Main', 'R101', 30);
INSERT INTO courses (dept_id, course_code, course_title, credits)
VALUES (1, 'CS101', 'Intro to Computing', 3);
INSERT INTO courses (dept_id, course_code, course_title, credits)
VALUES (1, 'CS102', 'Database Systems', 3);
INSERT INTO sections (course_id, faculty_id, room_id, term, class_day, class_time, seats_total)
VALUES (1, 1, 1, '2026-FALL', 'MON', '09:00', 30);
INSERT INTO sections (course_id, faculty_id, room_id, term, class_day, class_time, seats_total)
VALUES (2, 2, 1, '2026-FALL', 'TUE', '10:00', 1);
-- (single seat above: concurrency demo)
INSERT INTO students (dept_id, student_name, email) VALUES (1, 'Alice', 'alice@uni.edu');
INSERT INTO students (dept_id, student_name, email) VALUES (1, 'Bob', 'bob@uni.edu');
INSERT INTO students (dept_id, student_name, email) VALUES (1, 'Carol', 'carol@uni.edu');
INSERT INTO fees (student_id, term, amount_due) VALUES (1, '2026-FALL', 1000);
INSERT INTO fees (student_id, term, amount_due) VALUES (2, '2026-FALL', 1000);
COMMIT;
