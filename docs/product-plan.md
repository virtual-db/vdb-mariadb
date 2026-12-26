# VDB for MariaDB: Product Plan

**Status:** In development since 2026-12-22. Q-01, Q-05, Q-07 and Q-09 are decided (§7); nothing is released.  
**Affects:** `vdb-mariadb`, `vdb-mariadb-plugins`, `vdb-mysql-engine` (MariaDB variant)  
**Superseded in part, 2026-12-26:** MariaDB is no longer a variant of `vdb-mysql-engine`. It has its own `vdb-mariadb-engine` and server management, and shares `vdb-mysql-storage` and `vdb-mysql-daemon` with MySQL (D-94, `vdb-planning`). Read the variant wording below as history.  
**Related:** the MySQL product plan and implementation plan in `vdb-planning`, `ADR-Native-Engine-Architecture.md`, `Proposal-Engine-Authentication.md`, `Proposal-MySQL-Engine-Shim-Go-Core.md`

This document says what VDB for MariaDB is, how it relates to VDB for MySQL, what carries over, what differs and what
is still open. It does not restate decided MySQL design: it refers to the MySQL product plan's D- ids and documents.

**Shorthand used throughout**

| Short name | Source |
|---|---|
| MySQL product doc NN | Document NN in `vdb-planning/Planning/MySQL/2026-11-10-mysqld-shim/` (for example `01-Goals-Requirements-and-Scope.md`). D- ids are in MySQL product doc 18. |
| MySQL implementation doc NN | Document NN in `vdb-planning/Planning/MySQL/2026-11-17-implementation/` |
| ADR | `vdb-planning/docs/ADR-Native-Engine-Architecture.md` |
| Auth proposal | `vdb-planning/docs/Proposal-Engine-Authentication.md` |
| Shim proposal | `vdb-planning/docs/Proposal-MySQL-Engine-Shim-Go-Core.md` |
| Auth experiment | `vdb-planning/Planning/MySQL/experiments/2026-11-11-engine-shim/auth/README.md` |

Decided statements cite a D- id; evidence-backed findings cite their source section; open items are Q- entries in §7
and are not decided by this document.

---

## 1. Purpose and position

VDB gives a developer, CI job or AI agent a writable database environment over a live read-only Source, without
copying it: reads come from the Source on demand, changes stay in the environment's in-memory Delta, and the Source
is never written (MySQL product doc 01 §1). VDB for MariaDB brings that product to MariaDB.

- **It is a MariaDB variant of VDB's MySQL-family engine**, not a second engine architecture (D-90; MySQL implementation doc 01 §1.2; 09 §1.3). The engine is `vdb-mysql-engine`; the MariaDB plug-in library is `vdb-mariadb-plugins`; this repository is the `vdb-mariadb` assembly (D-90; MySQL product doc 18).
- **Delivery order is MySQL, then MariaDB, then PostgreSQL** (ADR §4.1). The same order appears in the Auth proposal header and in the Shim proposal ("VDB for MySQL first; the shape is meant to carry to MariaDB and PostgreSQL").
- **MySQL only is built for now** (D-60, MySQL product doc 18). MariaDB comes after MySQL v1, on the same core (MySQL product doc 17: "Afterwards: MariaDB on the same core"; doc 19 §5).
- **Current state: in development.** The variant, the plug-ins and the assembly exist and run over a MariaDB 11.8 Source
  (`README.md`); nothing is released. Sections 1 to 6 were written before that. Public documentation lists MariaDB as
  Planned with "LTS releases" (`vdb-docs/index.md:69-72`; `vdb-docs/docs/introduction.md:75-76`).
- **Why now, and what starts the work:** the MySQL product plan names "MySQL v1 shipped, and demand for the other
  databases" (doc 19 §5); BMO started the work on 2026-12-22 (Q-09).

## 2. Relationship to VDB for MySQL

| Statement | Source |
|---|---|
| MariaDB is a variant of `vdb-mysql-engine`, not another engine | D-90; MySQL implementation doc 01 §1.2; 09 §1.3; `vdb-mysql-engine/README.md:23` |
| The engine keeps four areas behind small interfaces so a MariaDB variant is additive | D-90; MySQL implementation doc 01 §1.2:43; 09 §1.3 |
| v1 implements only the MySQL 8.4 variant (`MySQL84`) | D-90; MySQL implementation doc 09 §1.3:70 |
| Adding MariaDB means `vdb-mariadb-plugins` (its `vdb.so`, speaking the same protocol) and a `vdb-mariadb` assembly repository shaped like `vdb-mysql` | D-90; MySQL implementation doc 01 §1.2:43 |
| `vdb-core` is database-agnostic and holds only what a future engine could use unchanged; nothing in it is specific to MySQL | D-60; D-88; MySQL implementation doc 01 §1.1:39 |
| The MySQL product plan says what VDB does and why; the MySQL implementation plan says what code does it and where | MySQL implementation plan README:3 |
| Image publication, tags and the release path are the MySQL assembly's concern | D-91 (MySQL product doc 18); MySQL implementation doc 09 §2.5 |

### 2.1 The four variant interfaces

MySQL implementation doc 09 §1.3 (lines 70-77) names what `internal/variant` covers. MySQL implementation doc 01
§1.2:43 names the packages that consume each area.

| Interface | What it covers | Engine packages | Source |
|---|---|---|---|
| `Grants` | Which grant tables to read and how (roles, default roles, global and dynamic privileges), and the statements that apply mirrored privileges | `internal/grants` | MySQL implementation doc 09 §1.3:74; 01 §1.2:43 |
| `Auth` | The authentication methods VDB accepts and relays, and their scrambles | `internal/handshake`, `internal/identity` | MySQL implementation doc 09 §1.3:75; 01 §1.2:43 |
| `Server` | The server binary, its initialisation command, the socket-authentication plug-in, option names | `internal/supervisor`, `internal/rebuild` | MySQL implementation doc 09 §1.3:76; 01 §1.2:43 |
| `Lists` | The proven collations and the pushdown function allowlist | `internal/collations`, `internal/pushdown` | MySQL implementation doc 09 §1.3:77; 01 §1.2:43 |

### 2.2 Current state of the seam

MySQL implementation doc 09 §1.2-§1.4 describes `internal/variant` and `docs/variants.md` in `vdb-mysql-engine`. Neither
is present in `vdb-mysql-engine` in the current tree: the repository has no `*variant*` files, and its `docs/` lacks
`variants.md` (it holds `configuration.md`, `how-it-works.md`, `known-limitations.md`, `pipelines-and-events.md`,
`plugins.md`, `tls.md`, `vdb-schema.md`). The MySQL engine's `README.md:23` states the variant relationship (D-90).

This is a dependency on MySQL work, not a MariaDB decision: see Q-09.

## 3. Requirements carried from VDB for MySQL

VDB for MariaDB adopts the MySQL product plan's requirements and promises by reference. The originals are R1–R12 in
MySQL product doc 01 §2 and the product promises in §3.

| Carried item | MariaDB note | Source |
|---|---|---|
| R1–R6 | Apply without change: no stored or acted-on credentials; service-account reads; Source decides authentication; authentication separate from authorization sourced from the Source; VDB terminates client TLS; Source never written | MySQL product doc 01 §2 lines 17-22; Auth proposal §2 |
| R7 "Clients get full MySQL compatibility" | MySQL-specific wording; the MariaDB wording and the equivalent promise "MySQL behaviour" are open (Q-10) | MySQL product doc 01 §2:23; §3:40 |
| R8–R12 | Apply without change: no VDB users created by consumers; only the Delta grows memory; in-memory Delta wiped at shutdown; no certificates to install; one path touched or untouched | MySQL product doc 01 §2 lines 24-28 |
| Product promises | "Same credentials", "Minimal client change", "Don't clone your database", "Correct", "Changes never leave VDB", "Ephemeral by default" carry; "Works against any MySQL" and "MySQL behaviour" are MySQL-specific wording (Q-10) | MySQL product doc 01 §3 lines 34-42 |
| Same-flavor pairing | The MariaDB engine serves MariaDB clients over a MariaDB Source; mixed pairings are out of scope until the same-flavor path is proven | ADR §5.6:203 |
| Authentication requirements R1–R7 and N1–N3 | Carried into the engine architecture; the source-delegated default with automation credentials is the Auth proposal's recommendation, not yet a decision for MariaDB | Auth proposal §2:40-51; §9:166 |
| v1 scope and definition of done | Not yet restated for MariaDB; the carried list is subject to Q-01 to Q-05 and Q-10 | MySQL product doc 01 §5, §6 |

## 4. What differs for MariaDB

The structure is decided: the differences sit in the four variant interfaces of §2.1, in `vdb-mariadb-plugins` and in
the `vdb-mariadb` assembly (D-90). What follows is evidence from source review and experiments; nothing is built
(§8).

### 4.1 Authentication methods

| Finding | Source |
|---|---|
| MariaDB 11.8's server authentication plugin descriptor has the same client-method, authorization-override and external-user fields as MySQL; the MySQL plugin design carries over | ADR §13:347; Auth proposal §3 (MariaDB):74; §10:188 |
| No `caching_sha2_password` reference exists in the plugin interface header, account code or reviewed bundled plugins (ed25519, GSSAPI, unix socket, parsec); this was not a full-tree search | ADR §13:347, §13:358; Auth proposal §3:75; §10:188, §10:195 |
| MariaDB's default account method is `mysql_native_password` | Auth proposal §3:75; §10:188 |
| Client coverage differs between the families: MySQL 9 clients cannot use native-password accounts; MariaDB Connector/C 3.4 builds `caching_sha2_password` as a loadable plugin, and typical distribution packages were not checked | Auth proposal §3:76; §8:158; §10:189 |
| `caching_sha2_password` is the common denominator: one implementation of the exchange can serve both the MySQL and MariaDB adapters | Auth proposal §3:77; §6:131 |
| PAM is not a fit because its `dialog` client method is not shipped with MySQL client libraries | Auth proposal §3:78 |
| For MariaDB the Auth proposal maps delegated authentication to a custom plugin implementing the server half of the default method (same exchange as MySQL), with the same authorization override | Auth proposal §6:131 |
| The MariaDB-side verification gaps are open: actual MariaDB server implementation, loadable client plugins in typical packages, MariaDB-side drivers completing the full-authentication exchange, and whether a server-side `caching_sha2_password` exists elsewhere in MariaDB or newer releases | Q-05; ADR §13:358; Auth proposal §8:158; §10:194-195 |

### 4.2 Server, plug-in API and table discovery

| Finding | Source |
|---|---|
| MariaDB needs its own `vdb.so` built against MariaDB's server, because the plug-in APIs differ | MySQL product doc 19 §5:74 |
| MariaDB's storage-engine handler API diverged from MySQL's, but the same calls apply (`ha_vdb`) | Shim proposal:187 |
| MariaDB 11.8 has engine-driven table discovery | ADR §5.5:198; §13:343 |
| Engine-driven table discovery could let the engine create tables on first use, removing table creation from start-up | MySQL product doc 19 §5:74; Shim proposal:187; ADR §5.5:198 |
| Spider implements condition handoff, batched key lookups and direct update and delete | ADR §13:343 |
| Dialect, collation and authentication gaps when MariaDB serves MariaDB clients versus the MySQL adapter are open until the MariaDB adapter starts | ADR §9:282; §13:355 |
| Clean-table pass-through for ordinary engines is not offered by MySQL or MariaDB; whether Spider's approach can be adapted is open | ADR §6:237; §9:281 |

These items are open product scope questions: engine-driven discovery (Q-02), clean-table pass-through (Q-03), dialect
and collation gaps (Q-04), and the plug-in/interface boundary (Q-06).

### 4.3 Reuse and licensing

| Reference engine | License | Intended use | Source |
|---|---|---|---|
| FederatedX (MariaDB) | BSD-style: retain copyright notice, no endorsement | Copy for the MariaDB adapter: remote connection and transaction handling | ADR §7:247 |
| Spider (MariaDB) | GPLv2 only | Design reference for condition handoff and remote SQL generation; too large to fork | ADR §7:248 |
| CONNECT (MariaDB) | GPLv2 | Design reference for source table and column mapping | ADR §7:249 |

- Copying GPLv2 code requires the resulting code to be GPLv2; copied code retains notices and goes in a
  third-party notices file (ADR §7:252; §8:258).
- MySQL and MariaDB servers are GPLv2; the working assumption is that the MySQL and MariaDB engines are distributed
  under GPLv2 (ADR §8:259).
- The MySQL product decision D-56 sets all C++ inside `mysqld` (`vdb.so`) to GPLv2 and all Go to ELv2, with the two
  talking only over a socket as separate programs (MySQL product doc 18:54). Whether the same structure carries to
  MariaDB depends on counsel review (ADR §8:263; §9:284; Q-08).

### 4.4 What the authentication experiment did and did not cover

The auth experiment included MariaDB client drivers (Node `mariadb` 3.4.0 and MariaDB Connector/J 3.5.1) in its
client matrix, but ran against MySQL 8.4.11 only, for both Source and VDB; MariaDB Sources were not tested (Auth
experiment:78-80, 193). It does not verify any MariaDB-side finding.

## 5. Scope of the MariaDB product (v1)

No v1 feature set is decided. Beyond D-60 and D-90 (MySQL only for now; MariaDB is a variant added later), every scope
question below is open.

| Scope item | Status | Evidence and source |
|---|---|---|
| Target MariaDB server release and supported Source levels, paired same-flavour | Decided: MariaDB 11.8 LTS for both — Q-01 | MySQL D-03 pins MySQL 8.4, current LTS, for server and Source (MySQL product doc 18:16); public docs say MariaDB "LTS releases" (`vdb-docs/index.md:69-72`); research used MariaDB 11.8 (ADR §13:343; Auth proposal §10:188); same-flavour pairing in ADR §5.6:203 |
| Whether v1 uses MariaDB's engine-driven table discovery to create tables on first use | Open — Q-02 | ADR §5.5:198; §13:343; MySQL product doc 19 §5:74; Shim proposal:187 |
| Whether v1 attempts clean-table pass-through | Open — Q-03 | ADR §6:237; §9:281 |
| Dialect, collation and authentication gaps for MariaDB serving MariaDB clients | Open — Q-04 | ADR §9:282; §13:355 |
| Login methods VDB for MariaDB accepts and relays, and MariaDB-side client verification | Decided: `mysql_native_password` and `caching_sha2_password` — Q-05 | MySQL D-74 sets MySQL v1 methods (MySQL product doc 18:72); Auth proposal §3:74-78; §8:158-159; §10:194-195 |
| Carried requirements, feature scope and definition-of-done wording for MariaDB | Open — Q-10 | MySQL product doc 01 §2, §3, §5, §6 |
| Repository contents and artifact naming | Names decided — Q-07; publication open — Q-06 | D-90; MySQL implementation doc 01 §6; §7 below |
| Starting trigger and dependence on MySQL v1 and the variant interfaces | Decided: started 2026-12-22 — Q-09 | MySQL product doc 17:69; doc 19 §5:77; MySQL implementation doc 09 §1.3:70 |
| Licensing review before release | Open — Q-08 | ADR §8:263; §9:284 |

Until the rest is decided, this plan claims no feature list or release artifact.

## 6. Repositories and naming

### 6.1 Repositories and what each holds

| Repository | Status | Holds | Source |
|---|---|---|---|
| `vdb-mariadb` | Named by D-90; this repository exists with standard repository files and planning docs | The MariaDB assembly, shaped like `vdb-mysql` (D-90); its exact contents, artifact names and image publication are open (Q-06, Q-07; §6.1 below) | D-90; MySQL product doc 18:88; `CONTRIBUTING.md`:8-13, 15-20 |
| `vdb-mariadb-plugins` | Created locally on 2026-12-22 | Its `vdb.so`, speaking the same plug-in protocol as the MySQL plug-ins (D-81 protocol owned by `vdb-mysql-engine/protocol`) | D-90; MySQL product doc 18:88; MySQL implementation doc 01 §1.1:35 |
| `vdb-mysql-engine` | Exists; the variant seam and the MariaDB 11.8 variant are on a branch | The MySQL-family engine with the four variant interfaces a MariaDB variant implements; v1 builds only `MySQL84` | D-90; MySQL implementation doc 09 §1.3; §2.2 above |
| `vdb-core` | Exists; database-agnostic | Unchanged for MariaDB | D-60; D-88; MySQL implementation doc 01 §1.1:39 |

The MySQL assembly is the reference shape for this repository: `vdb-mysql/README.md:7-13` (the `main.go` wiring,
the `Dockerfile` building the server and `vdb.so` from source, and the oracle) and MySQL implementation doc 09 §2.1-2.2
(lines 85-117) describe its layout and composition root. The MariaDB assembly's exact contents, and whether and how
it publishes images, are part of the open questions (Q-06, Q-07); D-91 is the MySQL publication decision.

Repository conventions that apply here:

- `docs/` holds one lower-case hyphenated Markdown file per topic (MySQL implementation doc 01 §2.1:61).
- `README.md` covers purpose, quick start, public API or configuration table, and links into `docs/` (MySQL implementation doc 01 §4:113).
- The assembly license is ELv2 (`LICENSE.md`; MySQL implementation doc 01 §4:115); the C++ plug-in's license follows Q-08.
- `CONTRIBUTING.md` records the local placement rules and status (`vdb-mariadb/CONTRIBUTING.md:8-13`, `:15-20`).
- CI: the convention expects `.github/workflows/` to hold CI in every repository (MySQL implementation doc 01 §4:117).
  No workflow files exist yet: CI comes with the repository's publication.

### 6.2 Naming

The MySQL naming pattern is fixed in MySQL implementation doc 01 §6 (lines 130-140); D-47 fixes the MySQL plug-in
names:

| Thing | MySQL name | MariaDB name |
|---|---|---|
| C++ library | `vdb.so` | Decided: `vdb.so` in `vdb-mariadb-plugins`, same protocol (D-90) |
| Plug-ins | `vdb_mysql_storage`, `vdb_mysql_auth`, `vdb_mysql_auth_native`, `vdb_mysql_statements` (D-47) | `vdb_mariadb_storage`, `vdb_mariadb_auth`, `vdb_mariadb_auth_native`, `vdb_mariadb_statements` |
| C++ handler class | `ha_vdb_mysql_storage` | `ha_vdb` |
| Go binary | `vdb-mysql` | `vdb-mariadb` |
| Environment variables | `VDB_` plus the setting name in upper case | The same |
| `mysqld` status variables | `vdb_` prefix | The same |
| Module paths | `github.com/virtual-db/vdb-core`, `github.com/virtual-db/vdb-mysql-engine`, `github.com/virtual-db/vdb-mysql-plugins` | `github.com/virtual-db/vdb-mariadb`; the engine and core are shared. The plug-ins are C++ and have no module |

These names were decided on 2026-12-22 (Q-07). The repository names are `vdb-mariadb` and `vdb-mariadb-plugins` (D-90; MySQL product doc 18:88).

## 7. Open questions

Q-01, Q-05, Q-07 and Q-09 are decided, as each says. They still need their D- entries in `vdb-planning`. None of the
others is decided. Each awaits a D- entry in the decision register; work that depends on one stops until it is
decided.

### Q-01. Which MariaDB release does VDB for MariaDB run, and which Sources does it support?

**Decided 2026-12-22 (BMO): option A, MariaDB 11.8 LTS for both the server and the Source.** Built with 11.8.10.

**Question.** Which MariaDB server release does VDB's server run, and which MariaDB Source releases are supported?

**Options.**

| Option | What it means |
|---|---|
| A. One current MariaDB LTS release for both the server and the Source | Mirrors D-03's pattern for MySQL (MySQL product doc 18:16): one server build, one Source certification target, one `vdb.so` line. Research already reviewed MariaDB 11.8 (ADR §13:343; Auth proposal §10:188). |
| B. Current MariaDB LTS server with a supported range of Source releases | Wider Source coverage; pushdown allowlist per Source version as MySQL already does (D-26; MySQL product doc 19 §2). More certification runs. |
| C. A separate `vdb.so` build pinned per MariaDB release | Matches the server's own release line more closely; multiplies the plug-in build and test matrix (MySQL product doc 19 §2 describes the MySQL analogue). |

**Recommendation.** Option A, following the MySQL pattern, with further Source releases added only with certification
evidence.

**What it blocks.** The `Server` variant (`internal/supervisor`, `internal/rebuild`), the `vdb-mariadb-plugins` build
against MariaDB's tree, the `Lists` variant, the certification matrix, the image contents and the public docs version
text (Q-11).

**Sources.** MySQL product doc 18:16 (D-03); `vdb-docs/index.md:69-72` ("LTS releases", Planned);
ADR §13:343,347; Auth proposal §10:188.

### Q-02. Does v1 use MariaDB's engine-driven table discovery?

**Question.** Does VDB for MariaDB use MariaDB's engine-driven table discovery to expose tables and create them on
first use, removing table creation from start-up, or keep the MySQL start-up table creation path?

**Options.**

| Option | What it means |
|---|---|
| A. Use engine-driven table discovery | Tables are exposed by the engine and created on first use; table creation leaves start-up. Needs a MariaDB-specific supervisor/rebuild and discovery path (ADR §5.5:198; MySQL product doc 19 §5:74). |
| B. Keep the MySQL start-up table creation path | Reuses the MySQL discovery, rebuild and table-creation design unchanged; does not use the MariaDB capability. |
| C. Build the MySQL path first and switch to discovery after a spike | Keeps the MySQL shape for early parity and decides the change with spike evidence. |

**Recommendation.** A proposed approach, pending the decision: decide by a spike against the chosen MariaDB release
(Q-01) before the supervisor and discovery packages are implemented, following the risk-first ordering of work by
spikes (MySQL product doc 17 §1); adopt discovery if the spike meets the same correctness bar.

**What it blocks.** `internal/rebuild` and discovery design for the MariaDB variant, start-up order, the oracle's
expectations about table creation, and the `Server` interface's initialisation details.

**Sources.** ADR §5.5:198; ADR §13:343; MySQL product doc 19 §5:74; MySQL product doc 17 §1; Shim proposal:187.

### Q-03. Is clean-table pass-through in scope for MariaDB v1?

**Question.** Does v1 let queries over tables with no Delta be passed through whole (joins or aggregates executed at
the Source), adapting Spider's approach, or does the host evaluate every query over merged rows as in MySQL?

**Options.**

| Option | What it means |
|---|---|
| A. Out of scope for v1 | Every query is evaluated by MariaDB over rows VDB returns, as in MySQL (D-67); no pass-through work in `Lists` or the oracle. |
| B. In scope if a Spider-style adaptation is shown to preserve the Delta rules | Could reduce Source rows for clean joins and aggregates, but needs a new correctness proof for the Delta's shadowed rows (MySQL product doc 19 §8) and extra work in the plug-in. |
| C. Evaluate in a spike and decide for v1 or later | Defers the scope decision until evidence exists. |

**Recommendation.** Option A for v1; revisit only if a spike shows a Source-load problem (D-57 makes speed alone no
reason).

**What it blocks.** The `Lists` pushdown allowlist, the plug-in's condition handoff scope, the oracle and pushdown
tests.

**Sources.** ADR §6:237; ADR §9:281; MySQL product doc 19 §8; D-67.

### Q-04. Which dialect, collation and authentication gaps arise when MariaDB serves MariaDB clients?

**Question.** What gaps appear when the MariaDB variant serves MariaDB clients over MariaDB Sources, compared with
the MySQL adapter, and how are they closed before v1 scope is fixed?

**Options.**

| Option | What it means |
|---|---|
| A. A MariaDB certification spike covers dialect, collations and clients before scope is decided | Tests MariaDB server and drivers across the client matrix, collations and pushed conditions; produces the MariaDB `Lists` evidence and a gap list. |
| B. Carry MySQL's allowlists and client results unchanged until failures appear | Faster to start; risks wrong results or refused queries surfacing late; the ADR leaves these gaps open until the adapter starts (ADR §9:282). |
| C. Restrict v1 to the subset for which MySQL evidence is already proven | Narrower, safer start, but limits which MariaDB clients and collations work. |

**Recommendation.** Option A, with any unresolved gap defaulting to refuse/deny rather than approximate, as the
carried rules require.

**What it blocks.** The `Lists` variant (`internal/collations`, `internal/pushdown`), the authentication/client matrix,
the oracle generator's collation coverage and the public known-limitations documentation.

**Sources.** ADR §9:282; ADR §13:355; MySQL product doc 01 §6; MySQL product doc 16 §3, §7; Auth proposal §8:158.

### Q-05. Which login methods does VDB for MariaDB accept, and how are MariaDB-side clients verified?

**Decided 2026-12-22 (BMO): option A, `mysql_native_password` and `caching_sha2_password`.** Checked with MariaDB's
command-line client only; the wider client matrix is still to do.

**Question.** Which authentication methods does VDB for MariaDB accept and relay, and what spike verifies them on a
MariaDB server with MariaDB client drivers?

**Options.**

| Option | What it means |
|---|---|
| A. Implement the server half of `caching_sha2_password` in VDB's MariaDB plugin (the exchange shared with the MySQL plugin), alongside MariaDB's native-password method; verify MariaDB-side clients in a spike | Uses the common denominator that MySQL 8.4/9 clients and MariaDB Connector/C all know (Auth proposal §3:77). Notably MariaDB has no reviewed server-side `caching_sha2_password` to reuse; the plugin owns the exchange (Auth proposal §3:75; §6:131). |
| B. Native password only | Works with MariaDB's default accounts, but MySQL 9 clients cannot use native-password accounts (Auth proposal §3:76). |
| C. Host built-in accounts with environment-provisioned credentials (design B of the Auth proposal) | No Source interaction at login; changes the source-as-authority requirement R3. |

**Recommendation.** Option A, with the Auth proposal's hybrid recommendation (source-delegated default, automation
credentials) considered for the default mode; spike pass criteria cover loadable client plugins in typical packages
and MariaDB-side drivers completing the full-authentication exchange.

**What it blocks.** The `Auth` variant (`internal/handshake`, `internal/identity`), the MariaDB login plug-ins in
`vdb-mariadb-plugins` (Q-06), the equivalents of D-74 for MariaDB, and the client matrix.

**Sources.** ADR §13:347,358; Auth proposal §3:74-78; §6:131; §8:158-160; §9:166,176; §10:188-189,194-195.

### Q-06. How do D-90's four variant areas reconcile with the "own login plug-ins and Source adapter" wording?

**Question.** Product doc 19 §5 says MariaDB needs "its own login plug-ins and Source adapter", and ADR §5.5 calls it
"a separate adapter on the same core", while D-90 defines MariaDB as a variant of `vdb-mysql-engine` with four
interfaces (`Grants`, `Auth`, `Server`, `Lists`) and no separate Source adapter. Which boundary does MariaDB follow,
and where do login plug-ins and any MariaDB Source adapter live?

**Options.**

| Option | What it means |
|---|---|
| A. D-90's boundary | All engine differences stay in `vdb-mysql-engine`'s four variant interfaces; `vdb-mariadb-plugins` holds `vdb.so` (including any login plug-ins); `vdb-mariadb` is assembly only. No second engine or adapter repository. |
| B. Product doc 19 §5 / ADR §5.5 boundary | A MariaDB Source adapter sits outside the four interfaces and login plug-ins are its own; a separate adapter layer on the same core. |
| C. D-90's boundary extended | Keep one engine, and add a Source-adapter interface to the variant seam if MariaDB's Source access differs beyond `Grants`/`Auth`. |

**Recommendation.** Option A, with C available if a spike shows Source-adapter differences not covered by `Grants`
and `Auth`; record the resolution as a D- entry so product doc 19 §5 and D-90 read the same.

**What it blocks.** The package map of `vdb-mysql-engine`, the contents of `vdb-mariadb-plugins`, and any MariaDB
implementation plan.

**Sources.** D-90 (MySQL product doc 18:88); MySQL product doc 19 §5:74; ADR §5.5:198,203; MySQL implementation doc
01 §1.2:43; 09 §1.3.

### Q-07. What are the MariaDB artifact names?

**Decided 2026-12-22 (BMO): option A's names**, except that the C++ handler class is `ha_vdb`.

**Question.** What names do the MariaDB binary, plug-ins, handler class, Go module paths, environment variables and
status variables use?

**Options.**

| Option | What it means |
|---|---|
| A. Follow MySQL implementation doc 01 §6 with `mariadb` substituted | Plug-ins `vdb_mariadb_storage`, `vdb_mariadb_auth`, `vdb_mariadb_auth_native`, `vdb_mariadb_statements`; handler `ha_vdb_mariadb_storage`; binary `vdb-mariadb`; module paths `github.com/virtual-db/vdb-mariadb-plugins` and `github.com/virtual-db/vdb-mariadb`; `VDB_*` env vars and `vdb_` status prefix as in MySQL. |
| B. The MySQL pattern, adjusted to whatever Q-05 and Q-06 settle | The same pattern, but the plug-in set may differ (for example if native auth or login plug-ins change) and login plug-ins may need their own names. |
| C. Decide names in the MariaDB implementation plan | This product plan leaves names unspecified; implementation records them in a D- entry. |

**Recommendation.** Option B, recorded as a D- entry before code starts; the assembly repository name `vdb-mariadb`
is already confirmed.

**What it blocks.** Plug-in symbol names in `vdb.so`, the `Dockerfile` and `PLUGINS_REF`, the oracle's environment,
configuration documentation, and the image/release name if the assembly publishes images (D-91 for MySQL).

**Sources.** MySQL implementation doc 01 §6:130-140; D-47 (MySQL product doc 18:45); D-90 (MySQL product doc 18:88);
ADR §13:347.

### Q-08. What is the licensing structure, and when is counsel review done?

**Question.** What license structure does the MariaDB plugin and engine use, and what counsel review gates a release?

**Options.**

| Option | What it means |
|---|---|
| A. Carry D-56's structure | The MariaDB `vdb.so` C++ is GPLv2; Go is ELv2; the two talk over a socket as separate programs (MySQL product doc 18:54; ADR §8:259). Copied FederatedX code keeps its BSD-style notice; copied GPLv2 code (Spider/CONNECT) requires GPLv2 (ADR §7:247-252,258). |
| B. A different structure set by counsel review | Counsel decides whether the loadable engine must be GPL or another arrangement applies; affects copied code and distribution. |

**Recommendation.** Option A pending counsel review, which the ADR requires before any engine is released (ADR
§8:263; §9:284) and the Auth proposal repeats for the authentication plugin (Auth proposal §8:160; §10:198); make the
review a release gate.

**What it blocks.** Any release or publication of the MariaDB plugin, image or binary; third-party notices and the
reuse of FederatedX, Spider and CONNECT code; the license text for `vdb-mariadb-plugins`.

**Sources.** ADR §7:247-252; §8:258-263; §9:284; §13:359; Auth proposal §8:160; §10:198; D-56 (MySQL product doc
18:54).

### Q-09. When does MariaDB work start, and what must exist in `vdb-mysql-engine` first?

**Decided 2026-12-22 (BMO): start now, with the `internal/variant` seam built first** (option B's order).

**Question.** What is the trigger for starting the MariaDB product, and does it wait for MySQL v1 and the
`internal/variant` seam?

**Options.**

| Option | What it means |
|---|---|
| A. Start after MySQL v1 ships and demand for MariaDB appears, with `internal/variant` and `docs/variants.md` in place | Matches MySQL product doc 19 §5 ("MySQL v1 shipped, and demand for the other databases") and the roadmap ("Afterwards: MariaDB on the same core"); relies on the seam described in MySQL implementation doc 09 §1.3-1.4. |
| B. Build the `internal/variant` seam in `vdb-mysql-engine` ahead of MySQL v1, then start MariaDB | Makes the seam explicit earlier, but adds work to the MySQL repository before v1; the seam does not exist in the current tree (§2.2). |
| C. Start MariaDB now against the current engine | No seam exists; MariaDB code would couple to MySQL packages and could disrupt MySQL v1. |

**Recommendation.** Option A; track the seam's presence (`internal/variant`, `docs/variants.md`) as a precondition
and confirm the trigger when MySQL v1 ships.

**What it blocks.** Any MariaDB implementation start and its work breakdown; Q-06, Q-07 and Q-08 can be decided on
paper beforehand.

**Sources.** MySQL product doc 17:69; doc 19 §5:77; doc 18:58 (D-60); MySQL implementation doc 09 §1.3:70, §1.4:81;
§2.2 of this plan (current-tree inspection).

### Q-10. How are the carried requirements, scope and definition of done worded for MariaDB?

**Question.** Do R1–R12, the product promises, the v1 scope and the definition of done carry by reference with
MariaDB wording where the original names MySQL (for example R7 "Clients get full MySQL compatibility", "Works against
any MySQL", "MySQL behaviour"), or are they restated?

**Options.**

| Option | What it means |
|---|---|
| A. Adopt by reference with MariaDB wording for the MySQL-specific statements; the v1 scope and definition of done carry subject to Q-01 to Q-05 | Keeps one requirement set; edits only the words that name MySQL (R7, two promises) to MariaDB equivalents. |
| B. Keep the MySQL text verbatim and add MariaDB notes | No wording changes; readers infer the MariaDB meaning. |
| C. Write a separate requirements list for MariaDB | Duplicates the requirement set and risks diverging from MySQL. |

**Recommendation.** Option A, with the MariaDB wording confirmed as a D- entry.

**What it blocks.** This plan's §3 wording, the MariaDB product's public compatibility claims and the client-matrix
acceptance criteria.

**Sources.** MySQL product doc 01 §2:15-28, §3:32-42, §5:53-78, §6:80-88; ADR §5.6:203.

### Q-11. When do public docs change MariaDB's status and version text?

**Question.** When does the public documentation (`vdb-docs`) change MariaDB's "Planned" status and "LTS releases"
text?

**Options.**

| Option | What it means |
|---|---|
| A. Keep "Planned" / "LTS releases" until Q-01 is decided and a release exists; then name the supported release | Matches current public state (`vdb-docs/index.md:69-72`; `vdb-docs/docs/introduction.md:75-76`) and avoids claiming an undecided version. |
| B. Name a release in public docs as soon as Q-01 is decided | Earlier disclosure of the target version, before any build exists. |

**Recommendation.** Option A.

**What it blocks.** Only public-documentation changes; no code.

**Sources.** `vdb-docs/index.md:69-72`; `vdb-docs/docs/introduction.md:75-76`.

## 8. Evidence and verification status

Nothing for MariaDB has been built, compiled or run. The findings in §4 come from source review and from an
experiment that ran on MySQL 8.4.11 only.

### 8.1 Verified by source review

| Finding | Source |
|---|---|
| MariaDB 11.8 has engine-driven table discovery; Spider implements condition handoff, batched key lookups and direct update and delete | ADR §13:343 |
| Spider is GPLv2 only; FederatedX is BSD-style; CONNECT is GPLv2 | ADR §13:343; §7:247-249 |
| MariaDB 11.8's authentication plugin descriptor has the same client-method and authorization-override fields as MySQL; the reviewed bundled plugins contain no `caching_sha2_password` server implementation (not a full-tree search); a VDB plugin would implement the server half of the exchange, shared with the MySQL adapter | ADR §13:347; Auth proposal §10:188 |
| MariaDB's default account method is native password; the PAM plugin uses the dialog client method by default with a cleartext option | Auth proposal §10:188 |
| Client libraries: MySQL 9.x lists cleartext, `sha256_password` and `caching_sha2_password` as built-in methods and gates cleartext behind an opt-in; MariaDB Connector/C 3.4 compiles native password in by default and builds `caching_sha2_password`, `sha256_password`, cleartext and dialog as loadable plugins | Auth proposal §10:189 |
| MariaDB reference engine roles and licenses | ADR §7:247-252 |

### 8.2 Not verified

| Item | Source |
|---|---|
| Nothing in the ADR has been built or compiled; no spike has run | ADR §13:352 |
| Nothing in the authentication proposal has been built or run; real client libraries against a custom plugin are untested | Auth proposal §10:193 |
| Loadable MariaDB client plugins are present in typical client packages; MariaDB-side drivers complete the full-authentication exchange | ADR §13:358; Auth proposal §10:194 |
| Whether a server-side `caching_sha2_password` exists elsewhere in the MariaDB tree or in newer releases | ADR §13:358; Auth proposal §10:195 |
| Dialect, collation and authentication gaps between MariaDB and MySQL clients | ADR §13:355; §9:282 |
| Spider's full pushdown capability list (documentation unavailable during review) | ADR §13:354 |
| Licensing conclusions (counsel review required) | ADR §13:359; Auth proposal §10:198 |
| MariaDB Sources and a MariaDB Source/VDB pairing in the auth experiment — the experiment used MariaDB client drivers but ran MySQL 8.4.11 only, for both Source and VDB | Auth experiment:78-80, 193 |
| No MariaDB code exists; `vdb-mysql-engine` has no `*variant*` files and no `docs/variants.md` although MySQL implementation doc 09 §1.2-1.4 describes them | Current-tree inspection; MySQL implementation doc 09 §1.2:64, §1.4:81 |
| No document picks a supported MariaDB release; public docs say "LTS releases" with badge Planned | `vdb-docs/index.md:69-72`; `vdb-docs/docs/introduction.md:75-76` |

### 8.3 Ambiguities found while authoring

| Ambiguity | Recorded as |
|---|---|
| D-90's four variant interfaces do not mention a Source adapter, while MySQL product doc 19 §5 says MariaDB needs "its own login plug-ins and Source adapter" and ADR §5.5 says "A separate adapter on the same core" | Q-06; no side chosen |
| `internal/variant` and `docs/variants.md` are described by the MySQL implementation plan but are not in `vdb-mysql-engine` | Q-09; stated as current state |
| Requirements, scope and definition of done name MySQL; the MariaDB wording is not stated anywhere | Q-10; carried by reference, no rewrite |
| The auth experiment includes MariaDB client drivers but tests MySQL only | Stated in §4.4 and §8.2; no MariaDB conclusion drawn |

### 8.4 References

| Reference | Path |
|---|---|
| MySQL product plan | `vdb-planning/Planning/MySQL/2026-11-10-mysqld-shim/` — `01-Goals-Requirements-and-Scope.md`, `17-Roadmap.md`, `18-Open-Decisions.md`, `19-Future-Plans.md` |
| MySQL implementation plan | `vdb-planning/Planning/MySQL/2026-11-17-implementation/` — `README.md`, `01-Repositories-and-Conventions.md`, `09-vdb-mysql-engine-and-vdb-mysql.md` |
| ADR | `vdb-planning/docs/ADR-Native-Engine-Architecture.md` |
| Auth proposal | `vdb-planning/docs/Proposal-Engine-Authentication.md` |
| Shim proposal | `vdb-planning/docs/Proposal-MySQL-Engine-Shim-Go-Core.md` |
| Auth experiment | `vdb-planning/Planning/MySQL/experiments/2026-11-11-engine-shim/auth/README.md` |
| MySQL engine README | `vdb-mysql-engine/README.md` |
| MySQL assembly README and docs | `vdb-mysql/README.md`, `vdb-mysql/docs/` |
| Public docs | `vdb-docs/index.md`, `vdb-docs/docs/introduction.md` |
| This repository | `README.md`, `CONTRIBUTING.md`, `LICENSE.md` |
