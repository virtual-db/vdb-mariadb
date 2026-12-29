# Installation

Build the image (`README.md`, "Build"), then run it with the Source settings of `configuration.md`.

```sh
docker volume create vdb-tmp
docker run -d --name vdb -p 3306:3306 \
  -e VDB_SOURCE_HOST=db.example.com -e VDB_SOURCE_USER=vdb_svc -e VDB_SOURCE_PASSWORD_FILE=/run/secrets/vdb \
  -v vdb-tmp:/var/lib/vdb/tmp \
  vdb-mariadb:dev
```

`mariadbd` writes sorts and internal temporary tables that do not fit in memory to `/var/lib/vdb/tmp`. The image runs as
user `vdb` (uid 1000), which must be able to write there.

## The Source

MariaDB 11.8. VDB only reads from it.

## TLS

**To the Source** VDB does what the `mariadb` and `mysql` clients do by default: it uses TLS when the Source offers it
and connects unencrypted when it does not, and the certificate is **not checked**. This does not protect against someone
who can intercept the connection. To check the certificate, set `VDB_SOURCE_SSL_CA` to a PEM file of the CA that signed
it; TLS is then required and the certificate chain is checked against that file, not the host name. Passwords are never
sent unencrypted.

**From clients** `mariadbd` offers TLS with its own generated certificate, or with yours from
`VDB_CLIENT_TLS_CERT_FILE` and `VDB_CLIENT_TLS_KEY_FILE`. Accounts that `REQUIRE SSL` on the Source require it in VDB.

## The service account

VDB reads the Source with one account. It needs to read the exposed data and the grant tables, and nothing else:

```sql
CREATE USER 'vdb_svc'@'%' IDENTIFIED BY '...' REQUIRE SSL;
GRANT SELECT, SHOW VIEW, SHOW CREATE ROUTINE ON app.* TO 'vdb_svc'@'%';
GRANT SELECT (User, Host, plugin, ssl_type, password_expired, is_role, default_role, Process_priv,
  Select_priv, Insert_priv, Update_priv, Delete_priv, Create_priv, Drop_priv, Alter_priv, Index_priv,
  References_priv, Create_view_priv, Show_view_priv, Create_routine_priv, Alter_routine_priv, Execute_priv,
  Trigger_priv, Create_tmp_table_priv, Lock_tables_priv) ON mysql.user TO 'vdb_svc'@'%';
GRANT SELECT ON mysql.db TO 'vdb_svc'@'%';
GRANT SELECT ON mysql.tables_priv TO 'vdb_svc'@'%';
GRANT SELECT ON mysql.columns_priv TO 'vdb_svc'@'%';
GRANT SELECT ON mysql.procs_priv TO 'vdb_svc'@'%';
GRANT SELECT ON mysql.roles_mapping TO 'vdb_svc'@'%';
```

The password hashes are never granted and never read.

## Logins

Clients log in with their Source accounts. `mysql_native_password` and `caching_sha2_password` accounts work;
`ed25519` and `parsec` accounts are refused. A `caching_sha2_password` account needs MariaDB's `auth_mysql_sha2` plug-in
on the Source, which 11.8 does not load by default (`--plugin-maturity=alpha --plugin-load-add=auth_mysql_sha2`).
