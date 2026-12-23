-- 04_sql_operations.sql - SELECT / INSERT / UPDATE / DELETE on the seeded data.
-- The changes run in one transaction that is rolled back, so the data ends
-- exactly as it started and the script can be run again.

-- 1) Join: fees of the students who still owe money, highest balance first.
SELECT s.student_code, s.first_name || ' ' || s.last_name AS student_name,
       d.dept_name, m.semester_code, f.total_amount, f.amount_paid, f.balance
  FROM student_fees f
  JOIN students s    ON s.student_id = f.student_id
  JOIN departments d ON d.department_id = s.department_id
  JOIN semesters m   ON m.semester_id = f.semester_id
 WHERE f.balance > 0
 ORDER BY f.balance DESC, s.student_code
 FETCH FIRST 10 ROWS ONLY;

-- 2) Aggregate: average mark per course, for courses with 10+ graded students.
SELECT c.course_code, c.course_title, COUNT(*) AS graded_students,
       ROUND(AVG(g.total_mark), 2) AS average_mark
  FROM grades g
  JOIN enrollments e      ON e.enrollment_id = g.enrollment_id
  JOIN course_offerings o ON o.offering_id = e.offering_id
  JOIN courses c          ON c.course_id = o.course_id
 WHERE g.final_mark IS NOT NULL
 GROUP BY c.course_code, c.course_title
HAVING COUNT(*) >= 10
 ORDER BY average_mark DESC, c.course_code;

-- 3) INSERT, UPDATE, DELETE, then ROLLBACK the whole transaction.
SELECT COUNT(*) AS classrooms_before FROM classrooms;

INSERT INTO classrooms (room_code, building, floor_no, capacity, room_type)
VALUES ('DEMO-1', 'Demo Building', 1, 30, 'CLASSROOM');

UPDATE classrooms SET capacity = 35 WHERE room_code = 'DEMO-1';

SELECT room_code, building, capacity FROM classrooms WHERE room_code = 'DEMO-1';

DELETE FROM classrooms WHERE room_code = 'DEMO-1';

INSERT INTO classrooms (room_code, building, floor_no, capacity, room_type)
VALUES ('DEMO-2', 'Demo Building', 1, 30, 'CLASSROOM');

ROLLBACK;

SELECT COUNT(*) AS classrooms_after_rollback FROM classrooms;

-- 4) Data consistency: every fee's amount_paid must equal the sum of its
--    payments (kept in step by trg_payment_fee). Expected: 0.
SELECT COUNT(*) AS inconsistent_fees
  FROM student_fees f
 WHERE f.amount_paid <> (SELECT NVL(SUM(p.amount), 0)
                           FROM payments p WHERE p.fee_id = f.fee_id);
