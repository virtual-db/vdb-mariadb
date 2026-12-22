# Known limitations

VDB for MariaDB has every limitation of `vdb-mysql/docs/known-limitations.md`, and these.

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

## Different from MariaDB

| Behaviour | Why |
|---|---|
| **A known fault:** in a Source table with no primary key and no `UNIQUE` key on `NOT NULL` columns, a row deleted or changed in VDB can still be found by an exact match on another `UNIQUE` key, and its value cannot be inserted again. Reading the table any other way is right | `vdb-core`'s key lookups do not count the hidden rows of such tables. The code is shared with VDB for MySQL |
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

There is no oracle run (MariaDB's own test suite against VDB), no load test and no test with client drivers other than
MariaDB's command-line client. `trial/run.sh` is all the evidence so far.
