-- 00_run_all.sql - runs the split University Management System in order
-- (equivalent to ../university.sql). Run on an empty schema:  @00_run_all.sql
-- Order: schema -> triggers -> package -> seed (09) -> SQL operations (04)
--        -> demos -> notes. Concurrency and backup/recovery: see 06_notes.sql.
SET SERVEROUTPUT ON
@@01_schema.sql
@@02_triggers.sql
@@03_package.sql
@@09_seed_data.sql
-- The identity ALTERs in the seed mark some triggers INVALID; recompile them.
EXEC DBMS_UTILITY.COMPILE_SCHEMA(USER, FALSE)
@@04_sql_operations.sql
@@05_demo.sql
@@06_notes.sql
