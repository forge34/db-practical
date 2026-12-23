-- 2_without_lock.sql - THE PROBLEM (lost seat check / overbooking).
-- Run in two sessions within 5 seconds, with a different student in each:
--   session A: @2_without_lock.sql 1        session B: @2_without_lock.sql 2
-- Both sessions count the seats before either one commits, so both see a free
-- seat and both insert.
SET SERVEROUTPUT ON VERIFY OFF
DECLARE
  v_offering course_offerings.offering_id%TYPE;
  v_capacity NUMBER;
  v_taken    NUMBER;
BEGIN
  SELECT offering_id, capacity INTO v_offering, v_capacity     -- no FOR UPDATE
    FROM course_offerings WHERE section_no = 99;
  SELECT COUNT(*) INTO v_taken FROM enrollments
   WHERE offering_id = v_offering AND status <> 'DROPPED';
  DBMS_OUTPUT.PUT_LINE(TO_CHAR(SYSDATE, 'HH24:MI:SS') || ' student &1 sees '
                       || v_taken || ' of ' || v_capacity || ' seats taken');

  DBMS_SESSION.SLEEP(5);        -- time for the other session to check as well

  IF v_taken < v_capacity THEN
    INSERT INTO enrollments (student_id, offering_id, enrollment_date, status)
    VALUES (&1, v_offering, SYSDATE, 'ENROLLED');
    COMMIT;
    DBMS_OUTPUT.PUT_LINE(TO_CHAR(SYSDATE, 'HH24:MI:SS') || ' student &1 REGISTERED');
  ELSE
    DBMS_OUTPUT.PUT_LINE('student &1 rejected: offering is full');
  END IF;
END;
/
