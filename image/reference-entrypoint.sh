#!/bin/sh
# reference-entrypoint.sh: the InnoDB side of a comparison. The same MariaDB
# build as VDB, without vdb.so, with one account for the test runner.
set -e
D=/var/lib/vdb/reference
if [ ! -d "$D/mysql" ]; then
  cat > /tmp/init.sql <<SQL
FLUSH PRIVILEGES;
CREATE USER 'test_admin'@'%' IDENTIFIED BY 'testadmin';
GRANT ALL PRIVILEGES ON *.* TO 'test_admin'@'%';
CREATE DATABASE IF NOT EXISTS testdb;
SQL
  /usr/local/mariadb/scripts/mariadb-install-db --no-defaults --basedir=/usr/local/mariadb --datadir="$D" \
    --skip-test-db --skip-name-resolve --extra-file=/tmp/init.sql > /tmp/init.log 2>&1 || { cat /tmp/init.log; exit 1; }
fi
exec /usr/local/mariadb/bin/mariadbd --no-defaults --datadir="$D" --port=3306 --bind-address=0.0.0.0 \
  --socket=/tmp/reference.sock --skip-log-bin --default-storage-engine=InnoDB
