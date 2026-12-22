# Trial

`trial/run.sh` (`make trial`) starts a MariaDB 11.8 Source, VDB over it, and a plain MariaDB with the same data, and
checks VDB in about a minute:

| Check | How |
|---|---|
| SQL | `cases/*.sql` run on VDB and on the plain MariaDB. The outputs may differ only as `expected/<case>.diff` records |
| Logins | Both methods, roles, wrong password, unknown and locked accounts |
| Refusals | `refusals.txt`: a name, a statement and a pattern of its error, separated by `~` |
| Two sessions | Visibility, row locks, snapshots, a deadlock |
| Schema poll | A new table and column on the Source appear |
| Safety | The Source's data is unchanged and VDB sent it only reads, by the Source's general log |

`KEEP=1` leaves the stack running: VDB on port 13306, the Source on 13307, the plain MariaDB on 13308. `make trial-down`
removes it. `UPDATE=1` rewrites `expected/`; review the change before committing it.

`results/` holds the collation proofs that `vdb-mysql-engine`'s `proven-mariadb.yaml` refers to.
