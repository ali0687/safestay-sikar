#!/usr/bin/env bash
# TEST ONLY: rebuild a local database from the migrations and run the rule tests.
# Needs a local Postgres 15+; set PGHOST/PGPORT/PGUSER.
set -euo pipefail
cd "$(dirname "$0")/../.."
P="psql -v ON_ERROR_STOP=1 -q"
$P -c "drop database if exists sikar_test" -c "create database sikar_test" >/dev/null
for f in supabase/tests/00_supabase_stub.sql supabase/migrations/*.sql supabase/seed.sql supabase/tests/01_flows.sql supabase/tests/02_flows.sql; do
  $P -d sikar_test -f "$f" >/dev/null 2>/tmp/sikar_test_err || { echo "FAILED in $f"; grep -v NOTICE /tmp/sikar_test_err; exit 1; }
done
echo "ALL TESTS PASSED"
