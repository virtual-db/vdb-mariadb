# vdb-mariadb

VDB for MariaDB is a MariaDB-compatible database environment over a read-only Source. Clients log in with their Source
accounts. Reads come from the Source on demand, changes stay in the environment's in-memory Delta, and the Source is
never written.

This repository assembles the product from `vdb-core`, `vdb-mariadb-engine` (storage) and `vdb-mysql-daemon` (logins,
the plug-in socket, VDB's rules), and manages `mariadbd`, its accounts and its tables. Its `vdb.so` comes from
`vdb-mariadb-plugins`.

## Status

Alpha; no image has been published yet. It runs MariaDB 11.8.10 over a MariaDB 11.8 Source, and `trial/run.sh`
checks it against a plain MariaDB. [`docs/known-limitations.md`](docs/known-limitations.md) says what is refused, what
differs and what is untested.

## Build

`go.mod` pins `vdb-core`, `vdb-mariadb-engine`, `vdb-mysql-storage` and `vdb-mysql-daemon`, and the `Dockerfile`
pins a tag of the plug-ins. The commands below build from a checkout of `vdb-mariadb-plugins` beside this one.

```sh
../vdb-mariadb-plugins/build/dev.sh server   # once: build mariadbd
../vdb-mariadb-plugins/build/dev.sh plugin   # build vdb.so
../vdb-mariadb-plugins/build/dev.sh dist     # both, as the image vdb-mariadb-plugins:dev
make image-dev                               # vdb-mariadb:dev
make trial                                   # check it against a MariaDB 11.8 Source
make oracle                                  # compare it with InnoDB over generated statements
```

`make image` does the whole build in one Docker build instead.

## Documentation

| Page | Covers |
|---|---|
| [`docs/installation.md`](docs/installation.md) | Running it, the service account, logins |
| [`docs/configuration.md`](docs/configuration.md) | Settings |
| [`docs/known-limitations.md`](docs/known-limitations.md) | What is refused, what differs, what is untested |
| [`trial/README.md`](trial/README.md) | The checks |
| [`oracle/`](oracle) | The comparison with InnoDB that gates a release |

## License

The code in this repository is under the Elastic License 2.0 ([LICENSE.md](LICENSE.md)). `vdb.so`, from
`vdb-mariadb-plugins`, is under GPLv2, as is the MariaDB server in the image; both keep their own licenses.
