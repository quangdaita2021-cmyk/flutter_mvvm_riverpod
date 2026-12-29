#!/usr/bin/env bash
# Tests the migrations on a throwaway database. Needs PostgreSQL's own programs
# (initdb, pg_ctl) and cannot run as root.
set -euo pipefail
cd "$(dirname "$0")"
bin="$(pg_config --bindir 2>/dev/null || ls -d /usr/lib/postgresql/*/bin | tail -1)"
dir="$(mktemp -d)"
trap '"$bin/pg_ctl" -D "$dir/data" -m immediate stop >/dev/null 2>&1 || true; rm -rf "$dir"' EXIT
"$bin/initdb" -D "$dir/data" -U postgres -A trust -E UTF8 >/dev/null
"$bin/pg_ctl" -D "$dir/data" -o "-k $dir -c listen_addresses=''" -l "$dir/log" -w start >/dev/null
for file in supabase_stub.sql ../migrations/*.sql coffee_shops_test.sql; do
  psql -h "$dir" -U postgres -v ON_ERROR_STOP=1 -q -f "$file" 2>&1 >/dev/null
done
echo "All database tests passed"
