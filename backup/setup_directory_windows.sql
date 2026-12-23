-- Backup setup (Windows) -- run ONCE as SYSDBA before using backup_windows.bat
-- 1. Create the folder first (the Oracle service account needs write access):
--      mkdir C:\ums_backup
-- 2. Run this script, e.g.:
--      sqlplus sys/sys123@FREEPDB1 AS SYSDBA @setup_directory_windows.sql
--    Change sys123 to your real SYS password first.
CREATE DIRECTORY uni_backup AS 'C:\ums_backup';
GRANT READ, WRITE ON DIRECTORY uni_backup TO ums;
