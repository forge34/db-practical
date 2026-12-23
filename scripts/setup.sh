#!/usr/bin/env bash
# setup.sh - starts Oracle Database Free in Docker and loads the project.
#   scripts/setup.sh           create what is missing; existing data is kept
#   scripts/setup.sh --reset   also drop and reload this project's tables
# Uses only the container db-practical-oracle and volume db-practical-oradata.
source "$(dirname "$0")/common.sh"

mkdir -p "$SECRETS" "$BACKUP"
chmod 700 "$SECRETS"
chmod 777 "$BACKUP"             # written by the container's "oracle" user
for name in admin_password app_password; do
  [[ -s "$SECRETS/$name" ]] || (umask 077; echo "Uni_$(openssl rand -hex 6)" > "$SECRETS/$name")
done

if ! docker container inspect "$CONTAINER" >/dev/null 2>&1; then
  ORACLE_PWD="$(cat "$SECRETS/admin_password")" docker run -d --name "$CONTAINER" \
    -e ORACLE_PWD -e ORACLE_CHARACTERSET=AL32UTF8 \
    -p "127.0.0.1:$PORT:1521" \
    -v "$VOLUME:/opt/oracle/oradata" \
    -v "$ROOT/split:/project/split:ro" \
    -v "$BACKUP:/project/backup" \
    "$IMAGE" >/dev/null
else
  docker start "$CONTAINER" >/dev/null
fi

echo "Waiting for the database (the first start takes several minutes) ..."
for _ in $(seq 1 180); do
  [[ "$(docker inspect -f '{{.State.Health.Status}}' "$CONTAINER")" == healthy ]] && break
  sleep 5
done
[[ "$(docker inspect -f '{{.State.Health.Status}}' "$CONTAINER")" == healthy ]] ||
  { echo "Database is not ready; see: docker logs $CONTAINER" >&2; exit 1; }

sql_admin <<SQL
WHENEVER SQLERROR EXIT FAILURE
SET FEEDBACK OFF
ALTER SESSION SET CONTAINER = $SERVICE;
DECLARE
  v_exists NUMBER;
BEGIN
  SELECT COUNT(*) INTO v_exists FROM dba_users WHERE username = '$DB_USER';
  IF v_exists = 0 THEN
    EXECUTE IMMEDIATE 'CREATE USER $DB_USER IDENTIFIED BY "$(app_password)" DEFAULT TABLESPACE users QUOTA UNLIMITED ON users';
  END IF;
END;
/
GRANT CREATE SESSION, CREATE TABLE, CREATE SEQUENCE, CREATE PROCEDURE, CREATE TRIGGER TO $DB_USER;
CREATE OR REPLACE DIRECTORY uni_backup AS '/project/backup';
GRANT READ, WRITE ON DIRECTORY uni_backup TO $DB_USER;
SQL

if [[ "${1:-}" == --reset ]]; then
  echo "@00_nuke.sql" | sql_app
fi
tables="$(printf 'SET HEADING OFF FEEDBACK OFF\nSELECT COUNT(*) FROM user_tables;\n' | sql_app | tr -d '[:space:]')"
if [[ "$tables" == 0 ]]; then
  echo "@00_run_all.sql" | sql_app
else
  echo "Schema already loaded ($tables tables); use --reset to reload it."
fi

echo
echo "Host localhost | Port $PORT | Service $SERVICE | User $DB_USER | Password in .secrets/app_password"
