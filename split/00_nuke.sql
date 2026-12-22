-- 00_nuke.sql - drop everything 00_run_all.sql creates, so the schema is
--               empty again and @00_run_all.sql can be run (again).
--               Equivalent setup for ../university.sql (same objects).
-- Run as the same schema user you ran 00_run_all.sql as (e.g. UMS):
--   SQL> @00_nuke.sql
--   SQL> @00_run_all.sql
-- Idempotent: safe on an empty schema, after a failed/partial run_all,
-- and when run twice in a row. Drops ONLY the University objects below.
-- WARNING: destructive - drops the 16 UMS tables (and all their data,
-- triggers, constraints, indexes and identity sequences) and the
-- PKG_UNIVERSITY package. There is no undo (subject to recycle bin).
SET SERVEROUTPUT ON

BEGIN
  -- 1) Package first, so no INVALID PL/SQL is left referencing the tables.
  --    DROP PACKAGE removes the spec and body together.
  BEGIN
    EXECUTE IMMEDIATE 'DROP PACKAGE pkg_university';
    DBMS_OUTPUT.PUT_LINE('Dropped package PKG_UNIVERSITY');
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLCODE <> -4043 THEN  -- ORA-04043: object does not exist
        RAISE;
      END IF;
  END;

  -- 2) Tables. Filtering USER_TABLES makes missing ones a no-op.
  --    CASCADE CONSTRAINTS drops this schema's FKs, so the order below
  --    (leaves first) is belt-and-braces, not load-bearing.
  --    Triggers, indexes, constraints and identity sequences owned by a
  --    table are dropped automatically with it, so they need no DROPs here.
  FOR t IN (
    SELECT table_name
      FROM user_tables
     WHERE table_name IN ('ATTENDANCE', 'PAYMENTS', 'GRADES', 'GRADE_AUDIT',
                          'CLASS_SESSIONS', 'ENROLLMENTS', 'SCHEDULES',
                          'STUDENT_FEES', 'COURSE_OFFERINGS', 'COURSES',
                          'STUDENTS', 'INSTRUCTORS', 'DEPARTMENTS',
                          'CLASSROOMS', 'SEMESTERS', 'FACULTIES')
  ) LOOP
    EXECUTE IMMEDIATE 'DROP TABLE "' || t.table_name || '" CASCADE CONSTRAINTS';
    DBMS_OUTPUT.PUT_LINE('Dropped table ' || t.table_name);
  END LOOP;
END;
/

-- 3) Verify: both counts must be 0 before run_all will succeed.
SELECT COUNT(*) AS remaining_ums_tables
  FROM user_tables
 WHERE table_name IN ('ATTENDANCE', 'PAYMENTS', 'GRADES', 'GRADE_AUDIT',
                      'CLASS_SESSIONS', 'ENROLLMENTS', 'SCHEDULES',
                      'STUDENT_FEES', 'COURSE_OFFERINGS', 'COURSES',
                      'STUDENTS', 'INSTRUCTORS', 'DEPARTMENTS',
                      'CLASSROOMS', 'SEMESTERS', 'FACULTIES');

SELECT COUNT(*) AS remaining_pkg_university
  FROM user_objects
 WHERE object_name = 'PKG_UNIVERSITY';
