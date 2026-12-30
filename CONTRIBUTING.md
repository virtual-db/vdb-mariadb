# Contributing to vdb-mariadb

> [!IMPORTANT]
> ### Public Contributions Are Not Yet Open
>
> VirtualDB is not currently accepting public pull requests. Please open an issue instead.

## What belongs here

The MariaDB assembly of VDB: `main.go`, the `Dockerfile` and `image/`, the oracle, the trial and the image releases.
The MySQL-family engine belongs in `vdb-mysql-engine`, the database-agnostic core in `vdb-core`, and the MariaDB
plug-ins in `vdb-mariadb-plugins`.

## Rules

- Follow the conventions of the existing repositories.
- `main.go` stays wiring only.
- Run `make lint`, `make trial` and `make oracle` for every change.
- The oracle runs the same statements on VDB and on the same MariaDB without `vdb.so`, and every outcome must match.
  It writes a difference it finds to `oracle/out/regressions/`; move the file to `oracle/regressions/` with the fix.
- New direct dependencies need BMO's approval.
- `log/slog` with the `pkg` field; never log a password or a row value.

## Releases

Publishing a GitHub release for a tag `vX.Y.Z` runs `.github/workflows/release.yml`: on amd64 and arm64 it builds the
image, runs the oracle against exactly that image, and only if both pass pushes it to the registry. Pushing a tag alone
releases nothing.
