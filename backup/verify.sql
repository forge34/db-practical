-- Verify a restore: connect as ums and compare these counts with the
-- numbers recorded before the backup, e.g.:
--   sqlplus ums/ums123@FREEPDB1 @verify.sql
SELECT 'students'    AS tbl, COUNT(*) AS rows FROM students
UNION ALL SELECT 'courses',       COUNT(*) FROM courses
UNION ALL SELECT 'enrollments',   COUNT(*) FROM enrollments
UNION ALL SELECT 'grades',        COUNT(*) FROM grades
UNION ALL SELECT 'payments',      COUNT(*) FROM payments
ORDER BY tbl;
