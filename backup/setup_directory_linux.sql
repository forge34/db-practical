-- Backup setup (Linux) -- run ONCE as SYSDBA before using backup_linux.sh
-- 1. Create the folder first (it must be writable by the "oracle" OS user):
--      mkdir -p /home/oracle/ums_backup
-- 2. Run this script, e.g.:
--      sqlplus sys/sys123@FREEPDB1 AS SYSDBA @setup_directory_linux.sql
--    Change sys123 to your real SYS password first.
CREATE DIRECTORY uni_backup AS '/home/oracle/ums_backup';
GRANT READ, WRITE ON DIRECTORY uni_backup TO ums;
