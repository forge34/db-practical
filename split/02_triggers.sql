-- 02_triggers.sql - rules SQL constraints cannot express (active during seed).
-- (a) No room/instructor double-booked for overlapping times on a day
--     within the same semester (cross-semester overlaps are fine).
CREATE OR REPLACE TRIGGER trg_schedule_conflict
BEFORE INSERT OR UPDATE OF offering_id, classroom_id, day_of_week, start_time, end_time ON schedules
FOR EACH ROW
DECLARE
  v_count NUMBER;
BEGIN
  SELECT COUNT(*) INTO v_count
    FROM schedules s
    JOIN course_offerings o ON o.offering_id = s.offering_id
   WHERE s.day_of_week = :NEW.day_of_week
     AND s.start_time < :NEW.end_time AND :NEW.start_time < s.end_time
     AND s.schedule_id <> NVL(:NEW.schedule_id, -1)
     AND o.semester_id = (SELECT semester_id FROM course_offerings
                           WHERE offering_id = :NEW.offering_id)
     AND (s.classroom_id = :NEW.classroom_id
          OR o.instructor_id = (SELECT instructor_id FROM course_offerings
                                 WHERE offering_id = :NEW.offering_id));
  IF v_count > 0 THEN
    RAISE_APPLICATION_ERROR(-20001, 'Room or instructor already booked at this time');
  END IF;
END;
/

-- (b) Keep student_fees.amount_paid/status in step with payments
--     (seed inserts payments directly, bypassing the package).
CREATE OR REPLACE TRIGGER trg_payment_fee
AFTER INSERT OR UPDATE OF amount, fee_id OR DELETE ON payments
FOR EACH ROW
DECLARE
  PROCEDURE add_to_fee(p_fee_id IN NUMBER, p_delta IN NUMBER) IS
  BEGIN
    UPDATE student_fees
       SET amount_paid = amount_paid + p_delta,
           status = CASE
                      WHEN amount_paid + p_delta >= tuition_amount + services_amount - discount_amount THEN 'PAID'
                      WHEN amount_paid + p_delta > 0 THEN 'PARTIAL'
                      ELSE 'UNPAID' END
     WHERE fee_id = p_fee_id;
  END;
BEGIN
  -- An UPDATE undoes the old payment and applies the new one, so moving a
  -- payment to another fee corrects both fees.
  IF UPDATING OR DELETING THEN  add_to_fee(:OLD.fee_id, -:OLD.amount); END IF;
  IF INSERTING OR UPDATING THEN add_to_fee(:NEW.fee_id, :NEW.amount);  END IF;
END;
/

-- (c) Letter grade/points from the marks (total is virtual: 30/20/50 = 100).
CREATE OR REPLACE TRIGGER trg_grade_letter
BEFORE INSERT OR UPDATE OF coursework_mark, midterm_mark, final_mark ON grades
FOR EACH ROW
DECLARE
  v_total NUMBER;
BEGIN
  IF :NEW.coursework_mark IS NOT NULL AND :NEW.midterm_mark IS NOT NULL
     AND :NEW.final_mark IS NOT NULL THEN
    v_total := :NEW.coursework_mark + :NEW.midterm_mark + :NEW.final_mark;
    IF v_total >= 90 THEN      :NEW.letter_grade := 'A'; :NEW.grade_points := 4;
    ELSIF v_total >= 80 THEN   :NEW.letter_grade := 'B'; :NEW.grade_points := 3;
    ELSIF v_total >= 70 THEN   :NEW.letter_grade := 'C'; :NEW.grade_points := 2;
    ELSIF v_total >= 60 THEN   :NEW.letter_grade := 'D'; :NEW.grade_points := 1;
    ELSE                       :NEW.letter_grade := 'F'; :NEW.grade_points := 0;
    END IF;
  ELSE
    :NEW.letter_grade := NULL; :NEW.grade_points := NULL;
  END IF;
END;
/

-- (d) Audit every grade change (no FK: history must outlive deleted grades).
CREATE OR REPLACE TRIGGER trg_grade_audit_ins
AFTER INSERT ON grades
FOR EACH ROW
BEGIN
  INSERT INTO grade_audit (grade_id, enrollment_id, action, new_total, new_letter,
                           changed_by, changed_at)
  VALUES (:NEW.grade_id, :NEW.enrollment_id, 'INSERT',
          NVL(:NEW.coursework_mark,0) + NVL(:NEW.midterm_mark,0) + NVL(:NEW.final_mark,0),
          :NEW.letter_grade, USER, SYSTIMESTAMP);
END;
/

CREATE OR REPLACE TRIGGER trg_grade_audit_upd
AFTER UPDATE ON grades
FOR EACH ROW
BEGIN
  INSERT INTO grade_audit (grade_id, enrollment_id, action, old_total, new_total,
                           old_letter, new_letter, changed_by, changed_at)
  VALUES (:NEW.grade_id, :NEW.enrollment_id, 'UPDATE',
          NVL(:OLD.coursework_mark,0) + NVL(:OLD.midterm_mark,0) + NVL(:OLD.final_mark,0),
          NVL(:NEW.coursework_mark,0) + NVL(:NEW.midterm_mark,0) + NVL(:NEW.final_mark,0),
          :OLD.letter_grade, :NEW.letter_grade, USER, SYSTIMESTAMP);
END;
/

CREATE OR REPLACE TRIGGER trg_grade_audit_del
AFTER DELETE ON grades
FOR EACH ROW
BEGIN
  INSERT INTO grade_audit (grade_id, enrollment_id, action, old_total, old_letter,
                           changed_by, changed_at)
  VALUES (:OLD.grade_id, :OLD.enrollment_id, 'DELETE',
          NVL(:OLD.coursework_mark,0) + NVL(:OLD.midterm_mark,0) + NVL(:OLD.final_mark,0),
          :OLD.letter_grade, USER, SYSTIMESTAMP);
END;
/
