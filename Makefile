# Makefile: developer targets for vdb-mariadb. The plug-ins and the libraries
# come from the sibling checkouts: they are not released yet.
PLUGINS ?= ../vdb-mariadb-plugins
ENGINE ?= ../vdb-mariadb-engine
LIBS = --build-context core-src=../vdb-core --build-context engine-src=$(ENGINE) \
	--build-context storage-src=../vdb-mysql-storage --build-context daemon-src=../vdb-mysql-daemon
CONTEXTS = --build-context plugins-src=$(PLUGINS) $(LIBS)
DEV = $(CONTEXTS) --build-context mariadb=docker-image://vdb-mariadb-plugins:dev

.PHONY: lint build image image-dev trial trial-down

lint:
	test -z "$$(gofmt -l .)"
	go vet ./...

build:
	CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o vdb-mariadb .

# image compiles MariaDB inside the build. image-dev takes MariaDB and vdb.so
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
