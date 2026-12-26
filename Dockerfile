# vdb-mariadb: the environment image, built from source, in vdb-mysql's shape.
#
#   plugins-src  vdb-mariadb-plugins, a local checkout (--build-context plugins-src=)
#   core-src, engine-src, storage-src, daemon-src
#                local checkouts of vdb-core, vdb-mariadb-engine, vdb-mysql-storage and
#                vdb-mysql-daemon; go.mod replaces the modules with them until they
#                are released
#   toolchain    compilers and MariaDB's build dependencies (the plug-ins'
#                build/toolchain.sh, the one list of them)
#   server       MariaDB's source (by default the first line of the plug-ins'
#                build/mariadb-releases.txt, with its SHA-256), configured and
#                built; cached until that release or the build scripts change
#   build        vdb.so built into that tree, and the install
#   mariadb      only the installed tree. `make image-dev` takes it from the
#                plug-ins' build/dev.sh dist instead of building it here
#   go           the vdb-mariadb binary
#   collations   fails the build unless the engine's proven-mariadb.yaml covers
#                the release (vdb-mariadb check-collations)
#   base         oraclelinux:10-slim with MariaDB and the user vdb
#   template     the template data directory with the control account
#   reference    the same MariaDB without vdb.so's settings, for comparison
#   runtime      the product image (default)

ARG BASE=oraclelinux:10-slim
ARG MARIADB_RELEASE=

FROM scratch AS plugins-src
FROM scratch AS core-src
FROM scratch AS engine-src
FROM scratch AS storage-src
FROM scratch AS daemon-src

FROM ${BASE} AS toolchain
COPY --from=plugins-src /build/toolchain.sh /tmp/toolchain.sh
RUN /tmp/toolchain.sh

FROM toolchain AS server
ARG MARIADB_RELEASE
ARG VARIANT=release
ARG JOBS=4
ENV SRC=/work/mariadb BLD=/work/build VDB_SRC=/vdb/src VARIANT=${VARIANT} JOBS=${JOBS}
COPY --from=plugins-src /build/ /vdb/build/
RUN --mount=type=cache,target=/cache /vdb/build/build.sh fetch "${MARIADB_RELEASE}"
RUN /vdb/build/build.sh configure
RUN /vdb/build/build.sh server

FROM server AS build
COPY --from=plugins-src /src/ /vdb/src/
RUN /vdb/build/build.sh plugin && DESTDIR=/out /vdb/build/build.sh install
COPY --from=plugins-src /COPYING /out/usr/local/mariadb/share/vdb/COPYING
COPY --from=plugins-src /docs/source-offer.md /out/usr/local/mariadb/share/vdb/source-offer.md

FROM scratch AS mariadb
COPY --from=build /out/usr/local/mariadb /usr/local/mariadb

FROM golang:1.27.4 AS go
WORKDIR /build/vdb-mariadb
COPY --from=core-src . /build/vdb-core
COPY --from=engine-src . /build/vdb-mariadb-engine
COPY --from=storage-src . /build/vdb-mysql-storage
COPY --from=daemon-src . /build/vdb-mysql-daemon
COPY go.mod go.sum ./
RUN go mod download
COPY *.go ./
COPY internal/ ./internal/
ARG VERSION=dev
RUN CGO_ENABLED=0 go build -trimpath -ldflags="-s -w -X main.version=${VERSION}" -o /vdb-mariadb .

# The runtime stage copies /proven, so the image cannot be built when this fails.
FROM go AS collations
COPY --from=mariadb /usr/local/mariadb/share/vdb/release /tmp/release
RUN /vdb-mariadb check-collations "$(cat /tmp/release)" && touch /proven

FROM ${BASE} AS base
RUN microdnf install -y libaio openssl-libs pcre2 protobuf-lite libxcrypt ncurses-libs ca-certificates tzdata shadow-utils procps-ng \
    && microdnf clean all \
    && useradd -u 1000 -m -s /sbin/nologin vdb
COPY --from=mariadb /usr/local/mariadb /usr/local/mariadb

# The template is made read-only in the layer that creates it: a chmod in a
# later layer would store every file of it a second time.
FROM base AS template
COPY image/init-template.sql image/build-template.sh /tmp/
RUN mkdir -p /usr/share/vdb && chown vdb /usr/share/vdb
USER vdb
RUN /tmp/build-template.sh /usr/share/vdb/template

FROM base AS reference
COPY image/reference-entrypoint.sh /usr/local/bin/reference-entrypoint
RUN mkdir -p /var/lib/vdb && chown vdb /var/lib/vdb
USER vdb
EXPOSE 3306
ENTRYPOINT ["/usr/local/bin/reference-entrypoint"]

FROM base AS runtime
COPY --from=collations /proven /usr/share/vdb/collations-proven
COPY --from=go /vdb-mariadb /usr/local/bin/vdb-mariadb
COPY --from=template /usr/share/vdb/template /usr/share/vdb/template
COPY ca/ /usr/share/vdb/ca/
COPY --from=mariadb /usr/local/mariadb/share/vdb/ /usr/share/vdb/licenses/
RUN mkdir -p /var/lib/vdb/mysql /var/lib/vdb/tmp /var/lib/vdb/files /var/lib/vdb/plugins /run/vdb /etc/vdb \
    && chown -R vdb /var/lib/vdb /run/vdb
LABEL org.opencontainers.image.title="VDB for MariaDB" \
      org.opencontainers.image.description="A MariaDB-compatible database environment over a read-only Source" \
      org.opencontainers.image.licenses="Elastic-2.0 AND GPL-2.0-only"
USER vdb
EXPOSE 3306
ENTRYPOINT ["/usr/local/bin/vdb-mariadb"]
