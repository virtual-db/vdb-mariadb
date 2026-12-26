// Package grants — rules.go: MariaDB's part of the copy rules (product doc 11
// §4.4): its system schemas, packages and login plug-ins. What carries
// over is the daemon library's.
package grants

import (
	"strings"

	"github.com/virtual-db/vdb-mysql-daemon/privileges"
)

// Excluded are mariadbd's own schemas: never granted on.
var Excluded = map[string]bool{"mysql": true, "sys": true, "performance_schema": true, "information_schema": true}

// Mirror maps a Source account to the account mariadbd must hold.
func Mirror(src *Account, exposed []string) *Account {
	var dbs []string
	for _, d := range exposed {
		if !Excluded[strings.ToLower(d)] {
			dbs = append(dbs, d)
		}
	}
	out := &Account{Principal: src.Principal, Method: src.Method, RequireSSL: src.RequireSSL, Locked: src.Locked, Role: src.Role,
		Atoms: privileges.Mirror(packages(src.Atoms), dbs), Roles: src.Roles, DefaultRoles: src.DefaultRoles}
	for _, r := range src.Revokes {
		for a := range out.Atoms {
			if strings.EqualFold(a.Priv, r.Priv) && a.DB == r.DB {
				delete(out.Atoms, a)
			}
		}
	}
	return out
}

// PluginFor returns the VDB login plug-in for a Source account's method.
func PluginFor(method string) string {
	if method == "mysql_native_password" {
		return "vdb_mariadb_auth_native"
	}
	return "vdb_mariadb_auth"
}

// Supported reports whether VDB can relay a Source account's method. MariaDB's
// own ed25519 and parsec cannot be relayed yet.
func Supported(method string) bool {
	return method == "mysql_native_password" || method == "caching_sha2_password"
}

// packages removes the privileges on packages, which are not mirrored.
func packages(atoms map[Atom]bool) map[Atom]bool {
	out := map[Atom]bool{}
	for a := range atoms {
		if a.Routine == "" || a.Routine == "PROCEDURE" || a.Routine == "FUNCTION" {
			out[a] = true
		}
	}
	return out
}
