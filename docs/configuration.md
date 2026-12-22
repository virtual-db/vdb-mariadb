# Configuration

The settings are `vdb-mysql`'s, with the same names, defaults and meaning: see `vdb-mysql/docs/configuration.md`. They
come from environment variables, then `/etc/vdb/vdb.yaml`, then defaults, and an invalid value stops start-up with a
message naming the variable.

What reads differently here:

| Setting | With MariaDB |
|---|---|
| `VDB_SOURCE_REQUEST_TIMEOUT` | Sets `max_statement_time` on the Source session, MariaDB's counterpart of `max_execution_time` |
| `VDB_MYSQLD_*` | Apply to `mariadbd`. The names keep `MYSQLD` so that one set of settings serves both products |
| `VDB_SOURCE_DATABASES` | Without it, every database the service account can see |
