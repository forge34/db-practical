-- 4_check.sql - seats taken against capacity in the demo offering.
SELECT o.capacity, COUNT(e.enrollment_id) AS seats_taken,
       CASE WHEN COUNT(e.enrollment_id) > o.capacity THEN 'OVERBOOKED' ELSE 'CONSISTENT' END AS result
  FROM course_offerings o
  LEFT JOIN enrollments e ON e.offering_id = o.offering_id AND e.status <> 'DROPPED'
 WHERE o.section_no = 99
 GROUP BY o.offering_id, o.capacity;
