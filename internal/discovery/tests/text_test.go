// Package discovery_test — tests/text_test.go
//
// text.go on the SHOW CREATE TABLE text of MariaDB 11.8.10: types and options
// the parser does not know, clauses removed, quoted text left alone.
package discovery_test

import (
	"strings"
	"testing"

	. "github.com/virtual-db/vdb-mariadb/internal/discovery"
)

const mariadbTable = "CREATE TABLE `t` (\n" +
	"  `id` int(11) NOT NULL AUTO_INCREMENT,\n" +
	"  `s` varchar(20) DEFAULT 'it''s \\\\ x, FULLTEXT KEY (',\n" +
	"  `u` uuid DEFAULT uuid(),\n" +
	"  `i6` inet6 DEFAULT NULL,\n" +
	"  `z` varchar(99) /*M!100301 COMPRESSED*/ DEFAULT NULL,\n" +
	"  `j` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`j`)),\n" +
	"  `we``ird, )` int(11) GENERATED ALWAYS AS (`id` + 1) VIRTUAL,\n" +
	"  `e` enum('a','b') DEFAULT NULL COMMENT 'x, y\\nz',\n" +
	"  PRIMARY KEY (`id`),\n" +
	"  UNIQUE KEY `n2` (`e`),\n" +
	"  KEY `k` (`s`(5)),\n" +
	"  FULLTEXT KEY `ft` (`s`),\n" +
	"  CONSTRAINT `f1` FOREIGN KEY (`id`) REFERENCES `p` (`id`) ON DELETE CASCADE,\n" +
	"  CONSTRAINT `f2` FOREIGN KEY (`id`) REFERENCES `hidden`.`p` (`id`),\n" +
	"  CONSTRAINT `CONSTRAINT_1` CHECK (`id` < 100)\n" +
	") ENGINE=InnoDB AUTO_INCREMENT=7 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci ROW_FORMAT=DYNAMIC COMMENT='t ENGINE=x' `PAGE_COMPRESSED`=1"

func TestDefine(t *testing.T) {
	out, warns, err := Define(mariadbTable+"\n PARTITION BY HASH (`id`)\nPARTITIONS 2", "shop",
		func(db, _ string) bool { return db == "shop" })
	if err != nil {
		t.Fatal(err)
	}
	want := "CREATE TABLE `t` (\n" +
		"  `id` int(11) NOT NULL AUTO_INCREMENT,\n" +
		"  `s` varchar(20) DEFAULT 'it''s \\\\ x, FULLTEXT KEY (',\n" +
		"  `u` uuid DEFAULT uuid(),\n" +
		"  `i6` inet6 DEFAULT NULL,\n" +
		"  `z` varchar(99) DEFAULT NULL,\n" +
		"  `j` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`j`)),\n" +
		"  `we``ird, )` int(11) GENERATED ALWAYS AS (`id` + 1) VIRTUAL,\n" +
		"  `e` enum('a','b') DEFAULT NULL COMMENT 'x, y\\nz',\n" +
		"  PRIMARY KEY (`id`),\n" +
		"  UNIQUE KEY `n2` (`e`),\n" +
		"  KEY `k` (`s`(5)),\n" +
		"  CONSTRAINT `f1` FOREIGN KEY (`id`) REFERENCES `p` (`id`) ON DELETE CASCADE,\n" +
		"  CONSTRAINT `CONSTRAINT_1` CHECK (`id` < 100)\n" +
		") ENGINE=vdb_mariadb_storage DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci COMMENT='t ENGINE=x'"
	if out != want {
		t.Errorf("got:\n%s\nwant:\n%s", out, want)
	}
	if len(warns) != 2 || !strings.Contains(warns[0], "ft") || !strings.Contains(warns[1], "f2") {
		t.Errorf("warnings: %v", warns)
	}
}

func TestDefineRefuses(t *testing.T) {
	for name, create := range map[string]string{
		"versioned":    "CREATE TABLE `t` (\n  `id` int(11) NOT NULL\n) ENGINE=InnoDB WITH SYSTEM VERSIONING",
		"period":       "CREATE TABLE `t` (\n  `a` date NOT NULL,\n  `b` date NOT NULL,\n  PERIOD FOR `p` (`a`, `b`)\n) ENGINE=InnoDB",
		"a view":       "CREATE VIEW `t` AS select 1",
		"unterminated": "CREATE TABLE `t` (\n  `id` int(11) COMMENT 'x",
		"cut":          "CREATE TABLE `t` (\n  `id` int(11)",
	} {
		if out, _, err := Define(create, "shop", nil); err == nil {
			t.Errorf("%s accepted: %s", name, out)
		}
	}
}

func TestTextLines(t *testing.T) {
	cols, idx := TextLines(mariadbTable)
	if len(cols) != 8 || cols["u"] != "`u` uuid DEFAULT uuid()" || cols["we`ird, )"] == "" {
		t.Errorf("columns: %q", cols)
	}
	if len(idx) != 3 || idx["primary"] != "PRIMARY KEY (`id`)" || idx["k"] != "KEY `k` (`s`(5))" || idx["n2"] == "" {
		t.Errorf("indexes: %q", idx)
	}
}
