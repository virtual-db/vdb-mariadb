// Package grants_test — tests/mariadb_test.go
//
// MariaDB's roles: named without a host, made with CREATE ROLE, PUBLIC never
// created or dropped, and the lock read apart from the accounts.
package grants_test

import (
	"context"
	"errors"
	"reflect"
	"strings"
	"testing"

	. "github.com/virtual-db/vdb-mariadb/internal/grants"
)

func TestDiffNamedRoles(t *testing.T) {
	bob, reader, old := Principal{User: "bob", Host: "%"}, Principal{User: "reader"}, Principal{User: "old"}
	sel := func(db string) map[Atom]bool { return map[Atom]bool{{Priv: "SELECT", DB: db, Table: "*"}: true} }
	want := map[Principal]*Account{
		bob:    {Principal: bob, Method: "caching_sha2_password", Atoms: map[Atom]bool{}, Roles: []Principal{reader}, DefaultRoles: []Principal{reader}},
		reader: {Principal: reader, Role: true, Atoms: sel("shop")},
		Public: {Principal: Public, Role: true, Atoms: sel("crm")},
	}
	got := Diff(want, map[Principal]*Account{old: {Principal: old, Role: true, Atoms: map[Atom]bool{}}})
	exp := []string{
		"CREATE ROLE 'reader'",
		"CREATE USER 'bob'@'%' IDENTIFIED WITH vdb_mariadb_auth",
		"GRANT SELECT ON `crm`.* TO PUBLIC",
		"GRANT SELECT ON `shop`.* TO 'reader'",
		"GRANT 'reader' TO 'bob'@'%'",
		"SET DEFAULT ROLE 'reader' FOR 'bob'@'%'",
		"DROP ROLE 'old'",
	}
	if !reflect.DeepEqual(got, exp) {
		t.Fatalf("got:\n%s", strings.Join(got, "\n"))
	}
	if again := Diff(want, want); len(again) != 0 {
		t.Errorf("no difference, but: %v", again)
	}
	got = Diff(map[Principal]*Account{}, map[Principal]*Account{Public: want[Public]})
	if len(got) != 1 || got[0] != "REVOKE SELECT ON `crm`.* FROM PUBLIC" {
		t.Errorf("PUBLIC left out: %v", got)
	}
}

func TestReadMariaDBAccounts(t *testing.T) {
	row := func(user, host, plugin string) []string {
		r := append([]string{user, host, plugin, "", "N", "N", ""}, make([]string, 17)...)
		r[7] = "Y" // Select_priv
		return r
	}
	locked := error(nil)
	q := func(_ context.Context, sql string) ([][]string, error) {
		switch {
		case strings.Contains(sql, "mysql.global_priv"):
			return [][]string{{"a", "%"}}, locked
		case strings.Contains(sql, "default_role,"):
			return [][]string{{"a", "%", "r", ""}}, nil
		case strings.Contains(sql, "FROM mysql.user"):
			return [][]string{row("a", "%", "mysql_native_password"), row("b", "", "mysql_native_password"), row("r", "", "")}, nil
		case strings.Contains(sql, "mysql.roles_mapping"):
			return [][]string{{"r", "", "a", "%"}}, nil
		}
		return nil, nil
	}
	got, err := ReadAccounts(context.Background(), q, nil)
	if err != nil {
		t.Fatal(err)
	}
	a, b, r := got[Principal{User: "a", Host: "%"}], got[Principal{User: "b"}], got[Principal{User: "r"}]
	if !a.Locked || a.Role || len(a.Roles) != 1 || len(a.DefaultRoles) != 1 || b.Role || b.Locked || !r.Role {
		t.Errorf("a %+v\nb %+v\nr %+v", a, b, r)
	}
	locked = errors.New("denied")
	if got, err = ReadAccounts(context.Background(), q, nil); err != nil || got[a.Principal].Locked {
		t.Errorf("an unreadable lock: %v", err)
	}
}

func TestMirrorDropsPackages(t *testing.T) {
	m := Mirror(&Account{Atoms: map[Atom]bool{{Priv: "EXECUTE", DB: "crm", Table: "p", Routine: "PACKAGE"}: true}}, exposed)
	if len(m.Atoms) != 0 {
		t.Errorf("%v", m.Atoms)
	}
}
