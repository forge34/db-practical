-- 3_with_lock.sql - THE SOLUTION (pessimistic row lock).
-- Run in two sessions within 8 seconds, with a different student in each:
--   session A: @3_with_lock.sql 1           session B: @3_with_lock.sql 2
-- pkg_university.register_student locks the offering row with SELECT ... FOR
-- UPDATE before counting. Session B waits until A commits, then counts again,
-- sees the seat is gone and is rejected.
SET SERVEROUTPUT ON VERIFY OFF
DECLARE
  v_offering course_offerings.offering_id%TYPE;
  v_start    NUMBER := DBMS_UTILITY.GET_TIME;
  FUNCTION waited RETURN VARCHAR2 IS
  BEGIN
    RETURN ' (waited ' || ROUND((DBMS_UTILITY.GET_TIME - v_start) / 100, 1) || ' s for the lock)';
  END;
BEGIN
  SELECT offering_id INTO v_offering FROM course_offerings WHERE section_no = 99;
  pkg_university.register_student(&1, v_offering);
  DBMS_OUTPUT.PUT_LINE(TO_CHAR(SYSDATE, 'HH24:MI:SS') || ' student &1 REGISTERED' || waited);

  DBMS_SESSION.SLEEP(8);        -- keep the lock so the other session has to wait
  COMMIT;                       -- releases the lock
  DBMS_OUTPUT.PUT_LINE(TO_CHAR(SYSDATE, 'HH24:MI:SS') || ' student &1 committed');
EXCEPTION
  WHEN pkg_university.e_seat_full THEN
    DBMS_OUTPUT.PUT_LINE(TO_CHAR(SYSDATE, 'HH24:MI:SS')
                         || ' student &1 REJECTED: offering is full' || waited);
    ROLLBACK;
END;
/
