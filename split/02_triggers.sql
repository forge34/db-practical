-- 02_triggers.sql - conflict + seat-counter triggers (run 3rd)
-- =====================================================================
-- 2. TRIGGERS (only the two that enforce rules SQL cannot express)
-- =====================================================================
-- (a) No room or faculty double-booking at the same day/time/term.
CREATE OR REPLACE TRIGGER trg_section_conflict
BEFORE INSERT OR UPDATE OF course_id, faculty_id, room_id, term, class_day, class_time ON sections
FOR EACH ROW
DECLARE
  v_count NUMBER;
BEGIN
  SELECT COUNT(*) INTO v_count
    FROM sections
   WHERE term = :NEW.term AND class_day = :NEW.class_day
     AND class_time = :NEW.class_time
     AND (room_id = :NEW.room_id OR faculty_id = :NEW.faculty_id)
     AND section_id <> NVL(:NEW.section_id, -1);
  IF v_count > 0 THEN
    RAISE_APPLICATION_ERROR(-20001, 'Room or faculty already booked at this time');
  END IF;
END;
/

-- (b) Keep seats_filled in step with enrollments (CHECK stops overfill).
CREATE OR REPLACE TRIGGER trg_enrollment_seats
AFTER INSERT OR DELETE ON enrollments
FOR EACH ROW
BEGIN
  IF INSERTING THEN
    UPDATE sections SET seats_filled = seats_filled + 1
     WHERE section_id = :NEW.section_id;
  ELSIF DELETING THEN
    UPDATE sections SET seats_filled = seats_filled - 1
     WHERE section_id = :OLD.section_id;
  END IF;
END;
/
