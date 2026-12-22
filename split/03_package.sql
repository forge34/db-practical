-- 03_package.sql - PKG_UNIVERSITY spec + body (run 4th)
-- =====================================================================
-- 3. PACKAGE: procedures, functions, cursor, exception handling
--    Procedures do NOT COMMIT - the caller owns the transaction.
-- =====================================================================
CREATE OR REPLACE PACKAGE pkg_university AS
  e_seat_full   EXCEPTION;
  e_overpayment EXCEPTION;

  PROCEDURE register_student(p_student_id IN NUMBER, p_section_id IN NUMBER);
  PROCEDURE record_grade(p_enrollment_id IN NUMBER, p_grade IN VARCHAR2);
  PROCEDURE mark_attendance(p_enrollment_id IN NUMBER, p_class_date IN DATE,
                            p_status IN VARCHAR2);
  PROCEDURE record_payment(p_fee_id IN NUMBER, p_amount IN NUMBER,
                           p_method IN VARCHAR2);
  FUNCTION available_seats(p_section_id IN NUMBER) RETURN NUMBER;
  FUNCTION student_balance(p_student_id IN NUMBER) RETURN NUMBER;
  PROCEDURE announce_results;
END pkg_university;
/

CREATE OR REPLACE PACKAGE BODY pkg_university AS

  PROCEDURE register_student(p_student_id IN NUMBER, p_section_id IN NUMBER) IS
    v_seats NUMBER;
  BEGIN
    -- Concurrency control: lock the section row until COMMIT/ROLLBACK.
    SELECT seats_total - seats_filled INTO v_seats
      FROM sections WHERE section_id = p_section_id FOR UPDATE;
    IF v_seats <= 0 THEN RAISE e_seat_full; END IF;
    INSERT INTO enrollments (student_id, section_id)
    VALUES (p_student_id, p_section_id);
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20003, 'Student or section not found');
  END register_student;

  PROCEDURE record_grade(p_enrollment_id IN NUMBER, p_grade IN VARCHAR2) IS
  BEGIN
    UPDATE enrollments SET grade = p_grade WHERE enrollment_id = p_enrollment_id;
    IF SQL%ROWCOUNT = 0 THEN
      RAISE_APPLICATION_ERROR(-20004, 'Enrollment not found');
    END IF;
  END record_grade;

  PROCEDURE mark_attendance(p_enrollment_id IN NUMBER, p_class_date IN DATE,
                            p_status IN VARCHAR2) IS
  BEGIN
    INSERT INTO attendance (enrollment_id, class_date, status)
    VALUES (p_enrollment_id, p_class_date, p_status);
  END mark_attendance;

  PROCEDURE record_payment(p_fee_id IN NUMBER, p_amount IN NUMBER,
                           p_method IN VARCHAR2) IS
    v_due NUMBER;  v_paid NUMBER;
  BEGIN
    -- Concurrency control: lock the fee row until COMMIT/ROLLBACK.
    SELECT amount_due, amount_paid INTO v_due, v_paid
      FROM fees WHERE fee_id = p_fee_id FOR UPDATE;
    IF p_amount <= 0 OR v_paid + p_amount > v_due THEN RAISE e_overpayment; END IF;
    INSERT INTO payments (fee_id, amount, method) VALUES (p_fee_id, p_amount, p_method);
    UPDATE fees SET amount_paid = amount_paid + p_amount WHERE fee_id = p_fee_id;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20005, 'Fee record not found');
  END record_payment;

  FUNCTION available_seats(p_section_id IN NUMBER) RETURN NUMBER IS
    v_seats NUMBER;
  BEGIN
    SELECT seats_total - seats_filled INTO v_seats
      FROM sections WHERE section_id = p_section_id;
    RETURN v_seats;
  END available_seats;

  FUNCTION student_balance(p_student_id IN NUMBER) RETURN NUMBER IS
    v_balance NUMBER;
  BEGIN
    SELECT NVL(SUM(amount_due - amount_paid), 0) INTO v_balance
      FROM fees WHERE student_id = p_student_id;
    RETURN v_balance;
  END student_balance;

  PROCEDURE announce_results IS
    CURSOR c_results IS
      SELECT s.student_name, c.course_code, e.grade
        FROM enrollments e
        JOIN students s ON s.student_id = e.student_id
        JOIN sections sec ON sec.section_id = e.section_id
        JOIN courses  c ON c.course_id = sec.course_id
       WHERE e.grade IS NOT NULL
       ORDER BY s.student_name, c.course_code;
    v_row c_results%ROWTYPE;
  BEGIN
    OPEN c_results;
    LOOP
      FETCH c_results INTO v_row;
      EXIT WHEN c_results%NOTFOUND;          -- explicit cursor loop
      DBMS_OUTPUT.PUT_LINE(v_row.student_name || ' | ' || v_row.course_code
                           || ' | ' || v_row.grade);
    END LOOP;
    CLOSE c_results;                          -- c_results%ROWCOUNT available here
  END announce_results;

END pkg_university;
/
