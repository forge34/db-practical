#!/usr/bin/env bash
# backup_recovery_demo.sh - Data Pump backup, simulated disaster, recovery, and
# a before/after comparison. The disaster step drops ALL tables of this project's
# schema; it only runs after the export has finished successfully.
source "$(dirname "$0")/common.sh"

DUMP="university_$(date +%Y%m%d_%H%M%S)"
PARFILE="/tmp/$DUMP.par"
WORK="$(mktemp -d)"
cleanup() { docker exec "$CONTAINER" rm -f "$PARFILE" || true; rm -r "$WORK"; }
trap cleanup EXIT

# The login goes into a temporary owner-only file, not onto the command line.
docker exec -i "$CONTAINER" bash -c "umask 077; cat > $PARFILE" <<EOF
USERID=$DB_USER/"$(app_password)"@//localhost:1521/$SERVICE
SCHEMAS=$DB_USER
DIRECTORY=UNI_BACKUP
DUMPFILE=$DUMP.dmp
EOF

echo "===== 1. STATE BEFORE ====="
echo "@07_data_fingerprint.sql" | sql_app | tee "$WORK/before"
grep -q '^STUDENTS ' "$WORK/before" || { echo "Schema is not loaded; run scripts/setup.sh" >&2; exit 1; }

echo "===== 2. BACKUP (expdp) ====="
docker exec "$CONTAINER" expdp PARFILE="$PARFILE" LOGFILE="$DUMP.export.log" 2>&1
[[ -s "$BACKUP/$DUMP.dmp" ]] || { echo "No dump file; stopping before the disaster step" >&2; exit 1; }

echo "===== 3. DISASTER: every table and the package are dropped ====="
echo "@00_nuke.sql" | sql_app

echo "===== 4. RECOVERY (impdp) ====="
docker exec "$CONTAINER" impdp PARFILE="$PARFILE" LOGFILE="$DUMP.import.log" 2>&1
# The import leaves the package body uncompiled; compile whatever is not valid.
echo "EXEC DBMS_UTILITY.COMPILE_SCHEMA(USER, FALSE)" | sql_app

echo "===== 5. STATE AFTER ====="
echo "@07_data_fingerprint.sql" | sql_app | tee "$WORK/after"
if diff "$WORK/before" "$WORK/after"; then
  echo "RESULT: RECOVERED - data and objects are identical to the state before the disaster"
else
  echo "RESULT: DIFFERENCES FOUND (see above)" >&2
  exit 1
fi
