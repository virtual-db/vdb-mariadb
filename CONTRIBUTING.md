# Contributing to vdb-mariadb

> [!IMPORTANT]
> ### Public Contributions Are Not Yet Open
>
> VirtualDB is not currently accepting public pull requests. Please open an issue instead.

## What belongs here

The MariaDB assembly of VDB, shaped like `vdb-mysql` (D-90). Its exact contents are not yet decided: the binary and
plug-in names are open ([`docs/product-plan.md`](docs/product-plan.md) Q-07), and whether and how the assembly
publishes images is open (`docs/product-plan.md` §6.1, Q-06). The MySQL-family engine belongs in `vdb-mysql-engine`,
the database-agnostic core in `vdb-core`, and the MariaDB plug-ins in `vdb-mariadb-plugins`.

## Status

Planning stage only. The repository currently holds planning documentation in `docs/` and the standard repository
files; it has no code, plug-ins, `Dockerfile`, oracle, tests, CI builds or releases yet. No workflow files exist in
`.github/workflows/`: CI is deferred until implementation work exists, although the repository convention expects CI
in every repository (MySQL implementation plan `01-Repositories-and-Conventions.md` §4).

## Rules

- Follow the conventions in the MySQL implementation plan's `01-Repositories-and-Conventions.md` and the existing
  repositories.
- When implementation starts, the assembly follows `vdb-mysql`'s shape: `main.go` stays wiring only, and the
  `Dockerfile`, oracle and publication of images are subject to the open questions in `docs/product-plan.md` §6 and
  §7.
- New direct dependencies need BMO's approval.
- `log/slog` with the `pkg` field; never log a password or a row value.
- When Go code is added, `gofmt` and `go vet` are clean and `go test -race ./...` passes.
