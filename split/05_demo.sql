-- 05_demo.sql - demos on seeded data (after 09_seed_data.sql):
-- student 2 -> offering 25 (last free seat), grade for enrollment 1,
-- attendance session 17/enrollment 303, payment on fee 86 (student 6).
SET SERVEROUTPUT ON

BEGIN
  pkg_university.register_student(2, 25);   -- takes the last seat of offering 25
  COMMIT;
  DBMS_OUTPUT.PUT_LINE('Registration committed. Seats left in offering 25: '
                       || pkg_university.available_seats(25));
END;
/

DECLARE
  v_enr NUMBER := 1;    -- student 20, offering 27: coursework 19 + midterm 13 seeded
BEGIN
  pkg_university.record_grade(v_enr, 19, 13, 40);   -- total 72 -> letter C (trigger)
  pkg_university.publish_grade(v_enr);
  pkg_university.mark_attendance(17, 303, 'PRESENT', 0);
  COMMIT;
  DBMS_OUTPUT.PUT_LINE('Grade recorded+published, attendance marked, committed');
END;
/

BEGIN
  pkg_university.record_payment(86, 5000, 'CASH', 'DEMO-001');
  COMMIT;
  DBMS_OUTPUT.PUT_LINE('Student 6 balance after payment: '
                       || pkg_university.student_balance(6));
END;
/

-- SAVEPOINT: student 4 -> offering 34 kept; student 3 -> full offering 25 rolled back.
BEGIN
  pkg_university.register_student(4, 34);
  SAVEPOINT before_full_offering;
  BEGIN
    pkg_university.register_student(3, 25);          -- no seats left -> exception
  EXCEPTION
    WHEN pkg_university.e_seat_full THEN
      ROLLBACK TO before_full_offering;              -- undo only this registration
      DBMS_OUTPUT.PUT_LINE('Offering 25 full: rolled back, nothing else lost');
  END;
  COMMIT;
END;
/

BEGIN
  pkg_university.record_payment(86, 999999, 'CARD', 'DEMO-002');
EXCEPTION
  WHEN pkg_university.e_overpayment THEN
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('Overpayment rejected; payment rolled back');
END;
/

BEGIN
  INSERT INTO schedules (offering_id, classroom_id, day_of_week, start_time, end_time, session_type)
  VALUES (1, 3, 'WED', '15:15', '17:15', 'LECTURE');   -- duplicates schedule 1 room/time
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('Double-booking rejected by trigger: ' || SQLERRM);
END;
/

BEGIN
  DBMS_OUTPUT.PUT_LINE('--- Results (published grades) ---');
  pkg_university.announce_results;
END;
/
