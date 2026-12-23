@echo off
REM University Management System -- restore (Windows, Data Pump impdp)
REM WARNING: drops schema ums, then re-creates it from C:\ums_backup\university.dmp.
REM Change SYS_PASSWORD / SERVICE below before real use. Do not commit real passwords.
setlocal
set SYS_PASSWORD=sys123
set SERVICE=FREEPDB1

echo WARNING: this drops schema ums and restores it from university.dmp
choice /M "Continue"
if errorlevel 2 exit /b 1

sqlplus sys/%SYS_PASSWORD%@%SERVICE% AS SYSDBA @"%~dp0drop_schema.sql"
if errorlevel 1 (
  echo Drop failed. Aborting restore.
  exit /b 1
)
impdp sys/%SYS_PASSWORD%@%SERVICE% AS SYSDBA DIRECTORY=uni_backup FILE=university.dmp SCHEMAS=ums LOG=restore.log
if errorlevel 1 (
  echo Restore FAILED. See restore.log
  exit /b 1
)
echo Restore done. Verify with: sqlplus ums/ums123@%SERVICE% @verify.sql
endlocal
