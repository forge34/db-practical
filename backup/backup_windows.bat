@echo off
REM University Management System -- backup (Windows, Data Pump expdp)
REM Change DB_PASSWORD / SERVICE below before real use. Do not commit real passwords.
setlocal
set DB_USER=ums
set DB_PASSWORD=ums123
set SERVICE=FREEPDB1

if not exist C:\ums_backup mkdir C:\ums_backup
expdp %DB_USER%/%DB_PASSWORD%@%SERVICE% DIRECTORY=uni_backup FILE=university.dmp SCHEMAS=%DB_USER% LOG=backup.log
if errorlevel 1 (
  echo Backup FAILED. See backup.log
  exit /b 1
)
echo Backup done: C:\ums_backup\university.dmp  (log: backup.log)
endlocal
