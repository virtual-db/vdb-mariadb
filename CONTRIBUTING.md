# Contributing to vdb-mariadb

> [!IMPORTANT]
> ### Public Contributions Are Not Yet Open
>
> VirtualDB is not currently accepting public pull requests. Please open an issue instead.

## What belongs here

The MariaDB assembly of VDB, shaped like `vdb-mysql` (D-90): `main.go`, the `Dockerfile` and `image/`, the trial and the image releases.
The MySQL-family engine belongs in `vdb-mysql-engine`, the database-agnostic core in `vdb-core`, and the MariaDB
plug-ins in `vdb-mariadb-plugins`.

## Rules

- Follow the conventions in the MySQL implementation plan's `01-Repositories-and-Conventions.md` and the existing
  repositories.
- `main.go` stays wiring only.
- Run `make lint` and `make trial` for every change.
- New direct dependencies need BMO's approval.
- `log/slog` with the `pkg` field; never log a password or a row value.

## Releases

Publishing a GitHub release for a tag `vX.Y.Z` runs `.github/workflows/release.yml`: on amd64 and arm64 it builds the
image, runs the trial against exactly that image, and only if both pass tags it in the registry. Pushing a tag alone
releases nothing.
