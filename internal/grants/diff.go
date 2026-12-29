// Package grants — diff.go: the differences (daemon privileges) as MariaDB
// statements.
package grants

import (
	"sort"
	"strings"

	"github.com/virtual-db/vdb-mysql-daemon/privileges"
)

func qid(s string) string { return "`" + strings.ReplaceAll(s, "`", "``") + "`" }

func object(a Atom) string {
	switch {
	case a.Routine != "":
		return a.Routine + " " + qid(a.DB) + "." + qid(a.Table)
	case a.Table == "*":
		return qid(a.DB) + ".*"
	}
	return qid(a.DB) + "." + qid(a.Table)
}

// privStatements groups atoms by object into GRANT or REVOKE statements.
func privStatements(verb, prep, acct string, atoms []Atom) []string {
	type objPrivs map[string][]string
	by := map[string]objPrivs{}
	for _, a := range atoms {
		o := object(a)
		if by[o] == nil {
			by[o] = objPrivs{}
		}
		by[o][a.Priv] = append(by[o][a.Priv], a.Col)
	}
	var objs []string
	for o := range by {
		objs = append(objs, o)
	}
	sort.Strings(objs)
	var out []string
	for _, o := range objs {
		var parts []string
		for p, cs := range by[o] {
			whole := false
			var named []string
			for _, c := range cs {
				if c == "" {
					whole = true
				} else {
					named = append(named, qid(c))
				}
			}
			if whole {
				parts = append(parts, p)
			}
			if len(named) > 0 {
				sort.Strings(named)
				parts = append(parts, p+" ("+strings.Join(named, ", ")+")")
			}
		}
		sort.Strings(parts)
		out = append(out, verb+" "+strings.Join(parts, ", ")+" ON "+o+" "+prep+" "+acct)
	}
	return out
}

// names lists roles.
func names(ps []Principal) string {
	sort.Slice(ps, func(i, j int) bool { return ps[i].String() < ps[j].String() })
	var s []string
	for _, p := range ps {
		s = append(s, name(p, true))
	}
	return strings.Join(s, ", ")
}

func shared(in map[Principal]*Account) map[Principal]*privileges.Account {
	out := map[Principal]*privileges.Account{}
	for k, a := range in {
		out[k] = &privileges.Account{Principal: a.Principal, Method: a.Method, RequireSSL: a.RequireSSL, Locked: a.Locked, Role: a.Role,
			Atoms: a.Atoms, Roles: a.Roles, DefaultRoles: a.DefaultRoles}
	}
	return out
}

var options = privileges.Options{
	SameMethod: func(have, want *privileges.Account) bool {
		plugin := PluginFor(want.Method)
		return PluginFor(have.Method) == plugin || have.Method == plugin
	},
	Keep: func(p Principal) bool { return Internal(p) || p.User == "" },
}

// Diff returns the statements, in order, that turn have into want.
func Diff(want, have map[Principal]*Account) []string {
	var out []string
	for _, c := range privileges.Diff(shared(want), shared(have), options) {
		role := c.Want != nil && c.Want.Role
		if c.Kind == privileges.DropAccount {
			role = have[c.Account].Role
		}
		id := name(c.Account, role)
		switch c.Kind {
		case privileges.CreateAccount:
			if role {
				if c.Account != Public {
					out = append(out, "CREATE ROLE "+id)
				}
				continue
			}
			s := "CREATE USER " + id + " IDENTIFIED WITH " + PluginFor(c.Want.Method)
			if c.Want.RequireSSL {
				s += " REQUIRE SSL"
			}
			if c.Want.Locked {
				s += " ACCOUNT LOCK"
			}
			out = append(out, s)
		case privileges.SetMethod:
			if !role { // a role has no login method, TLS rule or lock
				out = append(out, "ALTER USER "+id+" IDENTIFIED WITH "+PluginFor(c.Want.Method))
			}
		case privileges.SetRequireSSL:
			req := "NONE"
			if c.Want.RequireSSL {
				req = "SSL"
			}
			if !role {
				out = append(out, "ALTER USER "+id+" REQUIRE "+req)
			}
		case privileges.SetLocked:
			l := "UNLOCK"
			if c.Want.Locked {
				l = "LOCK"
			}
			if !role {
				out = append(out, "ALTER USER "+id+" ACCOUNT "+l)
			}
		case privileges.Revoke:
			out = append(out, privStatements("REVOKE", "FROM", id, c.Atoms)...)
		case privileges.Grant:
			out = append(out, privStatements("GRANT", "TO", id, c.Atoms)...)
		case privileges.RevokeRoles:
			out = append(out, "REVOKE "+names(c.Roles)+" FROM "+id)
		case privileges.GrantRoles:
			out = append(out, "GRANT "+names(c.Roles)+" TO "+id)
		case privileges.SetDefaultRoles:
			roles := "NONE"
			if len(c.Roles) > 0 {
				roles = names(c.Roles)
			}
			out = append(out, "SET DEFAULT ROLE "+roles+" FOR "+c.Account.String())
		case privileges.DropAccount:
			switch {
			case !role:
				out = append(out, "DROP USER "+id)
			case c.Account == Public:
				out = append(out, privStatements("REVOKE", "FROM", id, privileges.SortedAtoms(have[c.Account].Atoms))...)
			default:
				out = append(out, "DROP ROLE "+id)
			}
		}
	}
	return out
}
