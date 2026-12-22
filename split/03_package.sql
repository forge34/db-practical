-- 03_package.sql - PKG_UNIVERSITY: spec + body.
-- Procedures do NOT COMMIT - the caller owns the transaction.
-- Grade assumption: total = coursework(30) + midterm(20) + final(50);
-- letter/points computed by trg_grade_letter (A>=90 ... F, 4..0).
CREATE OR REPLACE PACKAGE pkg_university AS
  e_seat_full        EXCEPTION;
  e_offering_closed  EXCEPTION;
  e_overpayment      EXCEPTION;

  PROCEDURE register_student(p_student_id IN NUMBER, p_offering_id IN NUMBER);
  PROCEDURE record_grade(p_enrollment_id IN NUMBER, p_coursework IN NUMBER,
                         p_midterm IN NUMBER, p_final IN NUMBER);
  PROCEDURE publish_grade(p_enrollment_id IN NUMBER);
  PROCEDURE mark_attendance(p_session_id IN NUMBER, p_enrollment_id IN NUMBER,
                            p_status IN VARCHAR2, p_minutes_late IN NUMBER);
  PROCEDURE record_payment(p_fee_id IN NUMBER, p_amount IN NUMBER,
                           p_method IN VARCHAR2, p_reference_no IN VARCHAR2);
  FUNCTION available_seats(p_offering_id IN NUMBER) RETURN NUMBER;
  FUNCTION student_balance(p_student_id IN NUMBER) RETURN NUMBER;
  PROCEDURE announce_results;
END pkg_university;
/

CREATE OR REPLACE PACKAGE BODY pkg_university AS

  PROCEDURE register_student(p_student_id IN NUMBER, p_offering_id IN NUMBER) IS
    v_capacity NUMBER;  v_status VARCHAR2(10);  v_count NUMBER;
  BEGIN
    -- Concurrency control: lock the offering row until COMMIT/ROLLBACK.
    SELECT capacity, status INTO v_capacity, v_status
      FROM course_offerings WHERE offering_id = p_offering_id FOR UPDATE;
    IF v_status <> 'OPEN' THEN RAISE e_offering_closed; END IF;
    SELECT COUNT(*) INTO v_count FROM enrollments
     WHERE offering_id = p_offering_id AND status <> 'DROPPED';
    IF v_count >= v_capacity THEN RAISE e_seat_full; END IF;
    INSERT INTO enrollments (student_id, offering_id, enrollment_date, status)
    VALUES (p_student_id, p_offering_id, SYSDATE, 'ENROLLED');
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20003, 'Student or offering not found');
  END register_student;

  PROCEDURE record_grade(p_enrollment_id IN NUMBER, p_coursework IN NUMBER,
                         p_midterm IN NUMBER, p_final IN NUMBER) IS
  BEGIN
    UPDATE grades SET coursework_mark = p_coursework, midterm_mark = p_midterm,
                      final_mark = p_final
     WHERE enrollment_id = p_enrollment_id;
    IF SQL%ROWCOUNT = 0 THEN
      INSERT INTO grades (enrollment_id, coursework_mark, midterm_mark, final_mark)
      VALUES (p_enrollment_id, p_coursework, p_midterm, p_final);
    END IF;
  END record_grade;

  PROCEDURE publish_grade(p_enrollment_id IN NUMBER) IS
  BEGIN
    UPDATE grades SET is_published = 'Y', published_at = SYSDATE
     WHERE enrollment_id = p_enrollment_id;
    IF SQL%ROWCOUNT = 0 THEN
      RAISE_APPLICATION_ERROR(-20004, 'Grade not found');
    END IF;
  END publish_grade;

  PROCEDURE mark_attendance(p_session_id IN NUMBER, p_enrollment_id IN NUMBER,
                            p_status IN VARCHAR2, p_minutes_late IN NUMBER) IS
  BEGIN
    INSERT INTO attendance (session_id, enrollment_id, status, minutes_late, recorded_at)
    VALUES (p_session_id, p_enrollment_id, p_status, p_minutes_late, SYSDATE);
  END mark_attendance;

  PROCEDURE record_payment(p_fee_id IN NUMBER, p_amount IN NUMBER,
                           p_method IN VARCHAR2, p_reference_no IN VARCHAR2) IS
    v_balance NUMBER;
  BEGIN
    -- Concurrency control: lock the fee row until COMMIT/ROLLBACK.
    -- trg_payment_fee maintains amount_paid/status on the INSERT below.
    SELECT balance INTO v_balance FROM student_fees WHERE fee_id = p_fee_id FOR UPDATE;
    IF p_amount <= 0 OR p_amount > v_balance THEN RAISE e_overpayment; END IF;
    INSERT INTO payments (fee_id, amount, payment_date, method, reference_no)
    VALUES (p_fee_id, p_amount, SYSDATE, p_method, p_reference_no);
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20005, 'Fee record not found');
  END record_payment;

  FUNCTION available_seats(p_offering_id IN NUMBER) RETURN NUMBER IS
    v_capacity NUMBER;  v_count NUMBER;
  BEGIN
    SELECT capacity INTO v_capacity FROM course_offerings WHERE offering_id = p_offering_id;
    SELECT COUNT(*) INTO v_count FROM enrollments
     WHERE offering_id = p_offering_id AND status <> 'DROPPED';
    RETURN v_capacity - v_count;
  END available_seats;

  FUNCTION student_balance(p_student_id IN NUMBER) RETURN NUMBER IS
    v_balance NUMBER;
  BEGIN
    SELECT NVL(SUM(balance), 0) INTO v_balance
      FROM student_fees WHERE student_id = p_student_id;
    RETURN v_balance;
  END student_balance;

  PROCEDURE announce_results IS
    CURSOR c_results IS
      SELECT s.first_name || ' ' || s.last_name AS student_name,
             c.course_code, g.total_mark, g.letter_grade, g.grade_points
        FROM grades g
        JOIN enrollments e ON e.enrollment_id = g.enrollment_id
        JOIN students s ON s.student_id = e.student_id
        JOIN course_offerings o ON o.offering_id = e.offering_id
        JOIN courses c ON c.course_id = o.course_id
       WHERE g.is_published = 'Y'
       ORDER BY s.last_name, s.first_name, c.course_code;
    v_row c_results%ROWTYPE;
  BEGIN
    OPEN c_results;
    LOOP
      FETCH c_results INTO v_row;
      EXIT WHEN c_results%NOTFOUND;          -- explicit cursor loop
      DBMS_OUTPUT.PUT_LINE(v_row.student_name || ' | ' || v_row.course_code
                           || ' | ' || v_row.total_mark || ' | ' || v_row.letter_grade
                           || ' | ' || v_row.grade_points);
    END LOOP;
    CLOSE c_results;                          -- c_results%ROWCOUNT available here
  END announce_results;

END pkg_university;
/
