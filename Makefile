# Makefile: developer targets for vdb-mariadb.
PLUGINS ?= ../vdb-mariadb-plugins
CONTEXTS = --build-context plugins-src=$(PLUGINS)
DEV = $(CONTEXTS) --build-context mariadb=docker-image://vdb-mariadb-plugins:dev

.PHONY: lint build image image-dev trial trial-down oracle

lint:
	test -z "$$(gofmt -l .)"
	go vet ./...

build:
	CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o vdb-mariadb .

# image compiles MariaDB inside the build, with the plug-ins from $(PLUGINS). image-dev takes MariaDB and vdb.so
# from vdb-mariadb-plugins:dev, which $(PLUGINS)/build/dev.sh dist makes.
image:
	docker buildx build $(CONTEXTS) --target runtime --load -t vdb-mariadb:dev .
	docker buildx build $(CONTEXTS) --target reference --load -t vdb-mariadb:reference .

image-dev:
	docker buildx build $(DEV) --target runtime --load -t vdb-mariadb:dev .
	docker buildx build $(DEV) --target reference --load -t vdb-mariadb:reference .

# trial starts a MariaDB 11.8 Source and VDB over it, and checks them.
trial:
	./trial/run.sh

trial-down:
	docker compose -p vdb-mariadb-trial -f trial/compose.yml down -v

# oracle compares VDB with InnoDB over generated statements (oracle/); it needs the images above.
oracle:
	./oracle/run.sh -seeds-file seeds.txt
