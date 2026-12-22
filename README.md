# vdb-mariadb

VDB for MariaDB is the MariaDB product of VirtualDB: a MariaDB-compatible database environment over a read-only
Source. It is a variant of `vdb-mysql-engine`, not a separate engine (D-90). `vdb-core` stays database-agnostic, and
the MariaDB product adds `vdb-mariadb-plugins` (its `vdb.so`, speaking the same protocol) and this assembly
repository, shaped like `vdb-mysql` (D-90; MySQL implementation plan 01 §1.2; 09 §1.3).

## Status

**In development, not released.** It runs MariaDB 11.8.10 over a MariaDB 11.8 Source, and `trial/run.sh` checks it
against a plain MariaDB. There are no images, tags or CI yet. `docs/known-limitations.md` says what is refused, what
differs, and what has not been tested.

## Build

The plug-ins and the engine come from sibling checkouts (`../vdb-mariadb-plugins`, `../vdb-mysql-engine` on its MariaDB
branch) until they are released.

```sh
../vdb-mariadb-plugins/build/dev.sh server   # once: build mariadbd
../vdb-mariadb-plugins/build/dev.sh plugin   # build vdb.so
../vdb-mariadb-plugins/build/dev.sh dist     # both, as the image vdb-mariadb-plugins:dev
make image-dev                               # vdb-mariadb:dev
make trial                                   # check it against a MariaDB 11.8 Source
```

`make image` does the whole build in one Docker build instead.

## Relationship to VDB for MySQL

- MariaDB is a variant of `vdb-mysql-engine`, not another engine (D-90). Four areas of the engine sit behind small
  interfaces a MariaDB variant implements: grant reading and applying, authentication methods, the supervisor and
  data-directory template, and the collation and pushdown lists (D-90; MySQL implementation plan 09 §1.3).
- Delivery order is MySQL, then MariaDB, then PostgreSQL (`vdb-planning/docs/ADR-Native-Engine-Architecture.md`
  §4.1). The MySQL roadmap places MariaDB after MySQL v1, on the same core (MySQL product plan doc 17; doc 19 §5).
- The MariaDB product is a sibling of `vdb-mysql`, not a change to it: `vdb-mysql` remains the MySQL assembly
  (`vdb-mysql/README.md`; D-90).

## Documentation

| Page | Covers |
|---|---|
| [`docs/installation.md`](docs/installation.md) | Running it, the service account, logins |
| [`docs/configuration.md`](docs/configuration.md) | Settings |
| [`docs/known-limitations.md`](docs/known-limitations.md) | What is refused, what differs, what is untested |
| [`docs/product-plan.md`](docs/product-plan.md) | What is decided and what is still open |
| [`trial/README.md`](trial/README.md) | The checks |

## License

Elastic License 2.0 (ELv2). See [LICENSE.md](LICENSE.md).
