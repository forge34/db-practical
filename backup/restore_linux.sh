#!/usr/bin/env bash
# University Management System -- restore (Linux, Data Pump impdp)
# WARNING: drops schema ums, then re-creates it from /home/oracle/ums_backup/university.dmp.
# Change SYS_PASSWORD / SERVICE below before real use. Do not commit real passwords.
set -euo pipefail

SYS_PASSWORD="sys123"         # placeholder -- change before real use
SERVICE="FREEPDB1"            # Oracle XE 21c: use XEPDB1 instead
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

read -rp "WARNING: drops schema ums and restores from university.dmp. Continue? (y/N) " ans
case "$ans" in
  y|Y) ;;
  *) echo "Aborted."; exit 1 ;;
esac

sqlplus "sys/$SYS_PASSWORD@$SERVICE" as sysdba @"$SCRIPT_DIR/drop_schema.sql"
impdp "sys/$SYS_PASSWORD@$SERVICE" as sysdba \
  DIRECTORY=uni_backup FILE=university.dmp SCHEMAS=ums LOG=restore.log
echo "Restore done. Verify with: sqlplus ums/ums123@$SERVICE @verify.sql"
