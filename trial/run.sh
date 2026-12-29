#!/usr/bin/env bash
# run.sh: starts a MariaDB 11.8 Source, VDB over it and a plain MariaDB (the
# reference), and checks VDB. KEEP=1 leaves the stack running.
#
#   cases/*.sql   run on VDB and on the reference, both from the same data. The
#                 outputs may differ only as expected/<case>.diff records;
#                 UPDATE=1 rewrites those files, for a person to review.
#   the rest      logins, refusals, two sessions at once, and that VDB only
#                 ever read from the Source.
set -uo pipefail
cd "$(dirname "$0")"
export LC_ALL=C
P=vdb-mariadb-trial
compose() { docker compose -p "$P" -f compose.yml "$@"; }
mkdir -p out/source-log
chmod 777 out/source-log
failures=0
pass() { echo "ok    $1"; }
fail() { echo "FAIL  $1"; failures=$((failures + 1)); }
# is NAME PATTERN OUTPUT: the output matches the extended regular expression.
is() { if grep -qE -- "$2" <<< "$3"; then pass "$1"; else fail "$1: wanted /$2/, got: $(head -c 300 <<< "$3")"; fi; }

# client HOST USER PASSWORD [OPTION...]: SQL on stdin; errors keep their place.
client() {
  docker exec -i "$P-source-db-1" sh -c 'h=$1 u=$2 p=$3; shift 3
    exec mariadb --skip-ssl-verify-server-cert -h "$h" -u "$u" -p"$p" "$@" testdb 2>&1' sh "$@"
}
vdb() { client vdb test_admin testadmin -N -f; }
fresh_vdb() { compose up -d --wait --wait-timeout 90 --force-recreate --no-deps vdb > /dev/null 2>&1 || fail "VDB starts"; }
fresh_reference() {
  { echo 'DROP DATABASE IF EXISTS testdb; CREATE DATABASE testdb; USE testdb;'; cat source/02-data.sql; } |
    docker exec -i "$P-source-db-1" mariadb --skip-ssl-verify-server-cert -h reference -u test_admin -ptestadmin || fail "the reference takes the data"
}
# What differs by nature: the engine's name, AUTO_INCREMENT's next value,
# times, and temporary names.
normal() {
  sed -E 's/ENGINE=(vdb_mariadb_storage|InnoDB)( AUTO_INCREMENT=[0-9]+)?/ENGINE=E/g; s/ \([0-9.]+ sec\)//; s/#sql-alter-[0-9a-f]+-[0-9a-f]+/#sql-alter/g'
}

compose up -d --wait --wait-timeout 120 > out/up.log 2>&1 || { cat out/up.log; exit 1; }

for f in cases/*.sql; do
  c=$(basename "$f" .sql)
  fresh_vdb & fresh_reference & wait
  client reference test_admin testadmin -vv -n -f < "$f" | normal > "out/$c.reference" &
  client vdb test_admin testadmin -vv -n -f < "$f" | normal > "out/$c.vdb"
  wait
  diff -U0 "out/$c.reference" "out/$c.vdb" | sed -E '1,2d; s/^@@.*@@$/@@/' > "out/$c.diff"
  [ "${UPDATE:-}" = 1 ] && cp "out/$c.diff" "expected/$c.diff"
  if cmp -s "out/$c.diff" "expected/$c.diff"; then pass "$c ($(grep -c '^--------------$' "out/$c.reference" | awk '{print $1 / 2}') statements)"
  else fail "$c"; diff "expected/$c.diff" "out/$c.diff" | head -40; fi
done

fresh_vdb
echo "--- logins"
is "caching_sha2_password" '^test_admin@%$' "$(client vdb test_admin testadmin -N <<< 'SELECT CURRENT_USER()')"
is "mysql_native_password, with the default role" '^app_ro@%.reader$' "$(client vdb app_ro appro -N <<< 'SELECT CURRENT_USER(), CURRENT_ROLE()')"
is "the role's privileges" '^3$' "$(client vdb app_ro appro -N <<< 'SELECT COUNT(*) FROM users')"
is "no more than the role's privileges" 'ERROR 1142' "$(client vdb app_ro appro -N <<< 'DELETE FROM users')"
is "wrong password" 'ERROR 1045' "$(client vdb test_admin nope <<< 'SELECT 1')"
is "unknown account" 'ERROR 1045' "$(client vdb nobody nope <<< 'SELECT 1')"
is "locked account" 'ERROR 4151' "$(client vdb app_locked applocked <<< 'SELECT 1')"
is "the control account is not reachable" 'ERROR 1045' "$(client vdb vdb_admin '' <<< 'SELECT 1')"

echo "--- refusals"
while IFS='~' read -r name pattern sql; do
  is "$name" "$pattern" "$(vdb <<< "$sql")"
done < refusals.txt

echo "--- two sessions"
vdb <<< "UPDATE users SET amount = 1 WHERE id = 1; SELECT 'x'" > /dev/null
is "a committed write is seen by another session" '^1\.00$' "$(vdb <<< 'SELECT amount FROM users WHERE id = 1')"
{ vdb <<< "BEGIN; UPDATE users SET amount = 2 WHERE id = 1; SELECT SLEEP(4); ROLLBACK;" > /dev/null; } &
sleep 1.5
is "an uncommitted write is not" '^1\.00$' "$(vdb <<< 'SELECT amount FROM users WHERE id = 1')"
is "its row is locked" 'ERROR 1205' "$(vdb <<< 'SET innodb_lock_wait_timeout = 1; UPDATE users SET amount = 3 WHERE id = 1;')"
is "another row is not" '^3$' "$(vdb <<< 'UPDATE users SET amount = 3 WHERE id = 2; SELECT ROW_COUNT() + 2;')"
is "a waiter goes on after the rollback" '^4\.00$' "$(vdb <<< 'UPDATE users SET amount = 4 WHERE id = 1; SELECT amount FROM users WHERE id = 1;')"
wait
{ vdb <<< "BEGIN; SELECT amount FROM users WHERE id = 2; SELECT SLEEP(2); SELECT amount FROM users WHERE id = 2; COMMIT; SELECT amount FROM users WHERE id = 2;" > out/snapshot; } &
sleep 1
vdb <<< 'UPDATE users SET amount = 9 WHERE id = 2;' > /dev/null
wait
is "REPEATABLE READ keeps its snapshot" '^3\.00 0 3\.00 9\.00 $' "$(tr '\n' ' ' < out/snapshot)"
{ vdb <<< "BEGIN; UPDATE users SET amount = 5 WHERE id = 1; SELECT SLEEP(1.5); UPDATE users SET amount = 5 WHERE id = 2; COMMIT;" > out/dead1; } &
sleep 0.5
vdb <<< "BEGIN; UPDATE users SET amount = 6 WHERE id = 2; SELECT SLEEP(0.1); UPDATE users SET amount = 6 WHERE id = 1; COMMIT;" > out/dead2
wait
is "a deadlock ends one of the two" '^1$' "$(cat out/dead1 out/dead2 | grep -c 'ERROR 1213')"
{ vdb <<< "BEGIN; INSERT INTO longs VALUES (100, 'race', 'r', 100); SELECT SLEEP(2); COMMIT;" > /dev/null; } &
sleep 1
is "a long UNIQUE value another session is inserting is waited for" "ERROR 1062.*'race'" "$(vdb <<< "INSERT INTO longs VALUES (101, 'race', 's', 101);")"
wait
{ vdb <<< "BEGIN; INSERT INTO longs VALUES (102, 'undone', 't', 102); SELECT SLEEP(2); ROLLBACK;" > /dev/null; } &
sleep 1
is "and free again after a rollback" '^103$' "$(vdb <<< "INSERT INTO longs VALUES (103, 'undone', 'u', 103); SELECT id FROM longs WHERE b = 'undone';")"
wait
{ vdb <<< "BEGIN; SELECT COUNT(*) FROM longs; SELECT SLEEP(2); INSERT INTO longs VALUES (105, 'later', 'w', 105); COMMIT;" > out/later; } &
sleep 1
vdb <<< "INSERT INTO longs VALUES (104, 'later', 'v', 104);" > /dev/null
wait
is "a long UNIQUE value committed after the snapshot is refused, as InnoDB does" "ERROR 1020.*'longs'" "$(cat out/later)"

echo "--- schema poll"
client source-db test_admin testadmin <<< 'CREATE TABLE late (id INT PRIMARY KEY, v VARCHAR(9)); INSERT INTO late VALUES (1, "new"); ALTER TABLE parted ADD COLUMN w INT DEFAULT 8;'
sleep 4
is "a new Source table appears" '^new$' "$(vdb <<< 'SELECT v FROM late')"
is "a new Source column appears" '^8$' "$(vdb <<< 'SELECT w FROM parted WHERE id = 1')"
client source-db test_admin testadmin <<< 'DROP TABLE late; ALTER TABLE parted DROP COLUMN w;'

echo "--- the Source"
is "the Source's own data is unchanged" '^3.3000.10\.00$' "$(client source-db test_admin testadmin -N <<< 'SELECT COUNT(*), (SELECT COUNT(*) FROM orders), (SELECT amount FROM users WHERE id = 1) FROM users')"
docker exec "$P-source-db-1" cat /var/log/source/general.log | grep '/\* vdb ' > out/source-statements
others=$(sed -E 's/.*\/\* vdb [^*]*\*\/ *//' out/source-statements | grep -vE '^\(*(SELECT|SHOW|SET|START TRANSACTION|COMMIT|ROLLBACK|EXPLAIN|ANALYZE FORMAT)' | head -5)
if [ -s out/source-statements ] && [ -z "$others" ]; then pass "VDB sent only reads ($(wc -l < out/source-statements | tr -d ' ') statements)"; else fail "VDB sent: $others"; fi

echo "--- the log"
bad=$(compose logs vdb --no-log-prefix | grep -E 'got signal|level=ERROR|\[ERROR\]' | head -5)
if [ -z "$bad" ]; then pass "no error in VDB's log"; else fail "log: $bad"; fi
compose logs vdb --no-log-prefix > out/vdb.log 2>&1

[ "${KEEP:-}" = 1 ] || compose down -v > /dev/null 2>&1
echo
if [ "$failures" -gt 0 ]; then echo "$failures failed"; exit 1; fi
echo "all passed"
