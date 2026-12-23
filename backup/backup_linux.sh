#!/usr/bin/env bash
# University Management System -- backup (Linux, Data Pump expdp)
# Change DB_PASSWORD / SERVICE below before real use. Do not commit real passwords.
set -euo pipefail

DB_USER="ums"
DB_PASSWORD="ums123"          # placeholder -- change before real use
SERVICE="FREEPDB1"            # Oracle XE 21c: use XEPDB1 instead

mkdir -p /home/oracle/ums_backup
expdp "$DB_USER/$DB_PASSWORD@$SERVICE" \
  DIRECTORY=uni_backup FILE=university.dmp SCHEMAS="$DB_USER" LOG=backup.log
echo "Backup done: /home/oracle/ums_backup/university.dmp (log: backup.log)"
