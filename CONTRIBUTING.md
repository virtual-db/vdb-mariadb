# Contributing to vdb-mariadb

> [!IMPORTANT]
> ### Public Contributions Are Not Yet Open
>
> VirtualDB is not currently accepting public pull requests. Please open an issue instead.

## What belongs here

The MariaDB assembly of VDB, shaped like `vdb-mysql` (D-90): `main.go`, the `Dockerfile` and `image/`, and the trial.
The MySQL-family engine belongs in `vdb-mysql-engine`, the database-agnostic core in `vdb-core`, and the MariaDB
plug-ins in `vdb-mariadb-plugins`.

## Rules

- Follow the conventions in the MySQL implementation plan's `01-Repositories-and-Conventions.md` and the existing
  repositories.
- `main.go` stays wiring only.
- Run `make lint` and `make trial` for every change.
- New direct dependencies need BMO's approval.
- `log/slog` with the `pkg` field; never log a password or a row value.
