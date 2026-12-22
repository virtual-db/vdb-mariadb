# vdb-mariadb

VDB for MariaDB is the MariaDB product of VirtualDB: a MariaDB-compatible database environment over a read-only
Source. It is a variant of `vdb-mysql-engine`, not a separate engine (D-90). `vdb-core` stays database-agnostic, and
the MariaDB product adds `vdb-mariadb-plugins` (its `vdb.so`, speaking the same protocol) and this assembly
repository, shaped like `vdb-mysql` (D-90; MySQL implementation plan 01 §1.2; 09 §1.3).

D-90 names this repository as the `vdb-mariadb` assembly, shaped like `vdb-mysql`. Its exact contents, artifact names
and whether and how it publishes images are open (`docs/product-plan.md` §6.1, Q-06, Q-07).

## Status

**Planning only — nothing is built yet.** The repository holds planning documentation in `docs/` and the standard
repository files. It has no code, plug-ins, `Dockerfile`, oracle, tests, CI builds or releases (`CONTRIBUTING.md`,
"Status").

- No MariaDB code exists yet. The MariaDB variant and `vdb-mariadb-plugins` are not started.
- `vdb-mysql-engine` does not yet contain the `internal/variant` package or `docs/variants.md` described in the MySQL
  implementation plan (09 §1.2 to §1.4).
- Public documentation lists MariaDB as **Planned** (`vdb-docs/index.md`; `vdb-docs/docs/introduction.md`).

## Relationship to VDB for MySQL

- MariaDB is a variant of `vdb-mysql-engine`, not another engine (D-90). Four areas of the engine sit behind small
  interfaces a MariaDB variant implements: grant reading and applying, authentication methods, the supervisor and
  data-directory template, and the collation and pushdown lists (D-90; MySQL implementation plan 09 §1.3).
- The MySQL 8.4 variant is the only variant built for v1; a MariaDB product is later work (D-60; D-90).
- Delivery order is MySQL, then MariaDB, then PostgreSQL (`vdb-planning/docs/ADR-Native-Engine-Architecture.md`
  §4.1). The MySQL roadmap places MariaDB after MySQL v1, on the same core (MySQL product plan doc 17; doc 19 §5).
- The MariaDB product is a sibling of `vdb-mysql`, not a change to it: `vdb-mysql` remains the MySQL assembly
  (`vdb-mysql/README.md`; D-90).

## Documentation

| Page | Covers |
|---|---|
| [`docs/product-plan.md`](docs/product-plan.md) | VDB for MariaDB: Product Plan — position, relationship to VDB for MySQL, carried requirements, what differs for MariaDB, scope, repositories, open questions and evidence status |

The plan records what is decided, what research has established, and what is still open. No supported MariaDB
version, supported Source release, v1 feature set, artifact name or release process is decided yet; those are open
questions in `docs/product-plan.md` §7. The shorthand notation used here (D- ids, MySQL product and implementation
plan document numbers, ADR) is defined in the table at the top of `docs/product-plan.md`; the source paths are listed
in `docs/product-plan.md` §8.4.

Run instructions, configuration documentation and feature documentation come with implementation work. The
repository has no image, plug-ins or binary to run yet.

## License

Elastic License 2.0 (ELv2). See [LICENSE.md](LICENSE.md).
