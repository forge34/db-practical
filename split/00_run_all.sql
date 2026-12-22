-- 00_run_all.sql - runs the split University Management System in order
-- (equivalent to ../university.sql). Run on an empty schema:  @00_run_all.sql
SET SERVEROUTPUT ON
@@01_schema.sql
@@02_triggers.sql
@@03_package.sql
@@04_data.sql
@@05_demo.sql
@@06_notes.sql
