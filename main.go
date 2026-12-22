// Command vdb-mariadb is VDB for MariaDB: it wires vdb-core and the MariaDB
// 11.8 variant of vdb-mysql-engine together and runs them (D-90).
// Everything it does lives in those two modules; this file only connects them.
package main

import (
	"fmt"
	"log/slog"
	"os"

	core "github.com/virtual-db/vdb-core"
	engine "github.com/virtual-db/vdb-mysql-engine"
)

// version is set at build time with -ldflags "-X main.version=<tag>".
var version = "dev"

func main() {
	if len(os.Args) == 3 && os.Args[1] == "check-collations" {
		os.Exit(checkCollations(os.Args[2]))
	}
	cfg, err := engine.MariaDB118.ConfigFromEnv()
	if err != nil {
		slog.Error("vdb-mariadb: configuration", "pkg", "main", "err", err)
		os.Exit(2)
	}
	engine.Version = version

	app := core.New(cfg.CoreConfig())
	driver := engine.NewDriver(cfg, app.DriverAPI())
	app.UseDriver(driver)

	if err := app.Run(); err != nil {
		slog.Error("vdb-mariadb stopped", "pkg", "main", "err", err)
		os.Exit(1)
	}
}

// checkCollations is the image build's check: the engine's proven-mariadb.yaml
// must have an entry for the image's MariaDB release, or every non-binary
// string index of that image would read whole tables.
func checkCollations(release string) int {
	if engine.MariaDB118.CollationsProven(release) {
		fmt.Printf("vdb-mariadb: collations proven for MariaDB %s\n", release)
		return 0
	}
	fmt.Fprintf(os.Stderr, "vdb-mariadb: no proven collations for MariaDB %s in vdb-mysql-engine's proven-mariadb.yaml.\n"+
		"Run the collation proof suite for this release (vdb-tests: runner collations) and add its results there first.\n", release)
	return 1
}
