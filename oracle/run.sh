#!/bin/sh
# run.sh: starts the oracle's environment with $VDB_IMAGE and $REFERENCE_IMAGE,
# runs the oracle from the host with the given flags, saves the logs to out/,
# and tears the environment down. The exit code is the oracle's.
set -e
cd "$(dirname "$0")"
: "${VDB_IMAGE:=vdb-mariadb:dev}"
: "${REFERENCE_IMAGE:=vdb-mariadb:reference}"
export VDB_IMAGE REFERENCE_IMAGE
P=vdb-mariadb-oracle
docker compose -p $P down -v >/dev/null 2>&1 || true
mkdir -p out/source-log
chmod 777 out/source-log
docker compose -p $P up -d --wait
set +e
go run ./cmd/oracle -out out "$@"
code=$?
# The general log belongs to the Source's container user: copy it out, then check it.
docker compose -p $P exec -T source-db cat /var/log/source/general.log > out/source-general.log
go run ./cmd/oracle -check-log out/source-general.log
safety=$?
[ $code -eq 0 ] && code=$safety
docker compose -p $P logs --no-color > out/compose.log 2>&1
docker compose -p $P down -v >/dev/null 2>&1
exit $code
