# vdb-mariadb

VDB for MariaDB is the MariaDB product of VirtualDB: a MariaDB-compatible database environment over a read-only
Source. It wires `vdb-core`, `vdb-mariadb-engine` (storage) and `vdb-mysql-daemon` (logins, the plug-in socket,
VDB's rules) together and manages `mariadbd`, its accounts and its tables (D-94). Its `vdb.so` is
`vdb-mariadb-plugins`.

## Status

**In development, not released.** It runs MariaDB 11.8.10 over a MariaDB 11.8 Source, and `trial/run.sh` checks it
against a plain MariaDB. There are no images, tags or CI yet. `docs/known-limitations.md` says what is refused, what
differs, and what has not been tested.

## Build

`go.mod` pins `vdb-core`, `vdb-mariadb-engine`, `vdb-mysql-storage` and `vdb-mysql-daemon`, and the `Dockerfile`
pins a tag of the plug-ins. The commands below build from a checkout of `vdb-mariadb-plugins` beside this one.

```sh
../vdb-mariadb-plugins/build/dev.sh server   # once: build mariadbd
../vdb-mariadb-plugins/build/dev.sh plugin   # build vdb.so
../vdb-mariadb-plugins/build/dev.sh dist     # both, as the image vdb-mariadb-plugins:dev
make image-dev                               # vdb-mariadb:dev
make trial                                   # check it against a MariaDB 11.8 Source
```

`make image` does the whole build in one Docker build instead.

## Relationship to VDB for MySQL

- The two products share the storage and daemon libraries (D-94). Server management is each product's own, even
  where the code looks alike, so that neither database's needs leak into the other.
- Delivery order is MySQL, then MariaDB, then PostgreSQL (`vdb-planning/docs/ADR-Native-Engine-Architecture.md`
  §4.1).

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
