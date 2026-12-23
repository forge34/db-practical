-- WARNING: drops the ums schema and all its objects.
-- Run as SYSDBA immediately before a restore (restore_*.sh/.bat calls this):
--   sqlplus sys/<password>@FREEPDB1 AS SYSDBA @drop_schema.sql
-- Data Pump then re-creates the ums user and all objects from the dump file.
DROP USER ums CASCADE;
