#!/usr/bin/env bash
# concurrency_demo.sh - two real database sessions compete for one seat, first
# without a lock (overbooked), then through register_student (consistent).
source "$(dirname "$0")/common.sh"

round() {
  local script="$1" out
  out="$(mktemp -d)"
  echo "@concurrency/1_setup.sql" | sql_app >/dev/null
  echo "@concurrency/$script 1" | sql_app > "$out/a" &
  local a=$!
  sleep 2
  echo "@concurrency/$script 2" | sql_app > "$out/b" &
  local b=$!
  wait "$a"; wait "$b"
  echo "--- session A"; cat "$out/a"
  echo "--- session B (started 2 s later)"; cat "$out/b"
  echo "--- result"; echo "@concurrency/4_check.sql" | sql_app
  rm -r "$out"
}

echo "===== 1. WITHOUT A LOCK ====="
round 2_without_lock.sql
echo "===== 2. WITH SELECT ... FOR UPDATE ====="
round 3_with_lock.sql
echo "@concurrency/5_cleanup.sql" | sql_app >/dev/null
