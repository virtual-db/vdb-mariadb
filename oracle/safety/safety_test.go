package safety

import (
	"os"
	"path/filepath"
	"testing"
)

func TestCheckGeneralLog(t *testing.T) {
	const connect = "261229  7:49:33\t     3 Connect\tvdb_svc@172.18.0.4 on testdb using SSL/TLS\n"
	for _, c := range []struct {
		name, log string
		findings  int
	}{
		{"reads", connect + "\t\t     3 Query\t/* vdb x */ SELECT 1\n", 0},
		{"write", connect + "261229  7:49:34\t     3 Query\tDELETE FROM t\n", 1},
		{"another account", connect + "\t\t     3 Query\tSELECT 1\n\t\t     4 Query\tDELETE FROM t\n", 0},
		{"nothing matched", "not a general log\n", 1},
	} {
		path := filepath.Join(t.TempDir(), "general.log")
		if err := os.WriteFile(path, []byte(c.log), 0o600); err != nil {
			t.Fatal(err)
		}
		got, err := CheckGeneralLog(path, "vdb_svc")
		if err != nil || len(got) != c.findings {
			t.Errorf("%s: findings %v, error %v, want %d", c.name, got, err, c.findings)
		}
	}
}
