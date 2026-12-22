-- 05_demo.sql - transaction/exception/cursor demos (run 6th)
SET SERVEROUTPUT ON
-- =====================================================================
-- 5. DEMOS: transactions (SAVEPOINT/COMMIT/ROLLBACK), exceptions, cursor
-- =====================================================================
-- 5a. Registration + grade + attendance + payment, committed together.
BEGIN
  pkg_university.register_student(1, 1);   -- Alice -> section 1 (CS101)
  pkg_university.register_student(2, 1);   -- Bob   -> section 1
  pkg_university.register_student(1, 2);   -- Alice -> section 2 (takes last seat)
  COMMIT;
  DBMS_OUTPUT.PUT_LINE('Registrations committed. Seats in section 2: '
                       || pkg_university.available_seats(2));
END;
/

DECLARE
  v_alice_enr NUMBER;  v_bob_enr NUMBER;  v_alice_fee NUMBER;
BEGIN
  SELECT enrollment_id INTO v_alice_enr FROM enrollments
   WHERE student_id = 1 AND section_id = 1;
  SELECT enrollment_id INTO v_bob_enr FROM enrollments
   WHERE student_id = 2 AND section_id = 1;
  pkg_university.record_grade(v_alice_enr, 'A');
  pkg_university.record_grade(v_bob_enr, 'B');
  pkg_university.mark_attendance(v_alice_enr, DATE '2026-09-01', 'Present');
  pkg_university.mark_attendance(v_bob_enr, DATE '2026-09-01', 'Absent');

  SELECT fee_id INTO v_alice_fee FROM fees
   WHERE student_id = 1 AND term = '2026-FALL';
  pkg_university.record_payment(v_alice_fee, 400, 'Cash');
  COMMIT;
  DBMS_OUTPUT.PUT_LINE('Alice balance after payment: '
                       || pkg_university.student_balance(1));
END;
/

-- 5b. SAVEPOINT: Bob's batch - section 2 is full, only that part rolls back.
BEGIN
  SAVEPOINT before_cs102;
  BEGIN
    pkg_university.register_student(2, 2);          -- seat full -> exception
  EXCEPTION
    WHEN pkg_university.e_seat_full THEN
      ROLLBACK TO before_cs102;                     -- undo only this registration
      DBMS_OUTPUT.PUT_LINE('Section 2 full: rolled back, nothing else lost');
  END;
  COMMIT;
END;
/

-- 5c. Exception handling: overpayment and room/faculty conflict rejected.
DECLARE
  v_alice_fee NUMBER;
BEGIN
  SELECT fee_id INTO v_alice_fee FROM fees
   WHERE student_id = 1 AND term = '2026-FALL';
  pkg_university.record_payment(v_alice_fee, 9999, 'Card');
EXCEPTION
  WHEN pkg_university.e_overpayment THEN
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('Overpayment rejected; payment rolled back');
END;
/

BEGIN
  INSERT INTO sections (course_id, faculty_id, room_id, term, class_day, class_time, seats_total)
  VALUES (1, 1, 1, '2026-FALL', 'MON', '09:00', 30);   -- same room/faculty/time as section 1
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('Double-booking rejected by trigger: ' || SQLERRM);
END;
/

-- 5d. Cursor: announce results.
BEGIN
  DBMS_OUTPUT.PUT_LINE('--- Results ---');
  pkg_university.announce_results;
END;
/
