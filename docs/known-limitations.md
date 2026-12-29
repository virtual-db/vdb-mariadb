# Known limitations

## Refused

| What | Why |
|---|---|
| Sequences, system-versioned tables, tables with a `PERIOD` | Not supported in the first version. Those on the Source are listed in `vdb.catalog_errors` |
| Creating partitioned tables | The same |
| Creating FULLTEXT and vector indexes | The same. Those of Source tables are left out, with a warning in `vdb.catalog_errors` |
| `CREATE DATABASE` | VDB serves the Source's databases |
| `ed25519` and `parsec` logins | VDB cannot relay them |
| `ALTER TABLE ... ENGINE = InnoDB` | Every table is VDB's. `CREATE TABLE ... ENGINE = InnoDB` is accepted and makes a VDB table |
| An `ENGINE` clause inside a prepared statement or a stored program | VDB sees that text only after MariaDB has parsed it |
| `ADD COLUMN` with an expression or the current time as its default | It needs a table copy |
| Renaming a table that a foreign key references | The key would have to follow the name |
| `ANALYZE TABLE`, `CHECK TABLE` | Answered with "not supported" |
| `ALTER TABLE` that needs a table copy on a Source table (renaming a column, changing a type or the primary key) | A copy would move the whole Source table into the Delta |
| XA transactions and events | Not supported |

## Different from MariaDB

| Behaviour | Why |
|---|---|
| The Delta is in memory and is lost when the container stops | VDB environments are ephemeral |
| A Source row updated in VDB is frozen: later Source changes to it are not seen | The Delta holds the whole row |
| A Source insert of a key the Delta already holds stays hidden, with a warning | The Delta wins on equal keys |
| New rows of Source tables get `AUTO_INCREMENT` values above a gap | So they do not collide with the Source's later inserts |
| The Source's own later writes are not locked or checked against VDB's foreign keys | VDB checks every write it makes, but cannot stop the Source |
| Source triggers do not fire in VDB | They are not copied |
| Indexes in collations not proven for order are read unordered; tables keyed by a collation not proven for equality accept only inserts of Source rows | Sort order and equality must match MariaDB's exactly |
| FULLTEXT, spatial and vector indexes of Source tables are left out, with a warning | Not supported |
| Writes past the memory reserve fail with error 1114 | The Delta lives in memory |
| Each insert into a Source table with a `UNIQUE` key on a long `BLOB` or `TEXT` makes the Source search the whole table | MariaDB keeps such a key as an index on a hidden hash, which a client of the Source cannot use |
| `ADD UNIQUE KEY` does not look for duplicates in the rows already there | It would read the whole Source table |
| The parent columns of a foreign key must be a unique key, and column types are not compared | InnoDB's own checks are not part of `mariadbd` |
| Some refusals about foreign keys carry error 1296 and VDB's text, not 1553, 1005 or 1025 | The same |
| `SHOW CREATE TABLE` has no `AUTO_INCREMENT=` | The next value belongs to the environment |
| A view, routine or trigger may be seen by another session a moment after its creator has the answer | MariaDB tells VDB of it after the statement ended |
| DDL run inside a stored program is not recorded | MariaDB does not show VDB those statements. The same holds for MySQL |
| A locked Source account cannot log in, but its open sessions go on | The lock is only in `mysql.global_priv`, next to the password hashes, which VDB does not ask to read |

## Not tested yet

`SKIP LOCKED` and `CREATE PACKAGE` (accepted with `sql_mode=ORACLE`) are accepted but unproven.

MariaDB's own test suite has not been run against VDB, there is no load test and no test with client drivers other than
MariaDB's command-line client. The oracle (`oracle/`) and
the trial (`trial/run.sh`) are the evidence so far.
