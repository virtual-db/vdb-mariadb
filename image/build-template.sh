#!/bin/sh
# build-template.sh: creates the template data directory $1 (Dockerfile, stage
# template). VDB copies it at every start, so nothing secret may be in it.
set -e
dir="$1"
base=/usr/local/mariadb
sock=/tmp/template.sock
fail() { cat /tmp/template.log /tmp/template.err 2>/dev/null; exit 1; }
"$base/scripts/mariadb-install-db" --no-defaults --basedir="$base" --datadir="$dir" \
  --auth-root-authentication-method=socket --skip-test-db --skip-name-resolve \
  --innodb-log-file-size=8M > /tmp/template.log 2>&1 || fail
# The accounts are made by a running server, and the control account then stops
# it, which checks its login.
"$base/bin/mariadbd" --no-defaults --basedir="$base" --datadir="$dir" --socket="$sock" --skip-networking --skip-log-bin \
  --innodb-log-file-size=8M --init-file=/tmp/init-template.sql > /tmp/template.err 2>&1 &
pid=$!
i=0
until "$base/bin/mariadb-admin" --no-defaults --socket="$sock" -u vdb_admin shutdown > /tmp/template.log 2>&1; do
  i=$((i + 1))
  { [ $i -lt 60 ] && kill -0 $pid 2>/dev/null; } || fail
  sleep 0.5
done
wait $pid || fail
if grep -q 'ERROR' /tmp/template.err; then fail; fi
rm -f "$dir"/*.err "$dir"/*.pid "$dir"/*.pem "$dir"/ib_buffer_pool
chmod -R a-w "$dir"
