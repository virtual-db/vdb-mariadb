// Package discovery — text.go
//
// Turning a Source CREATE TABLE into the definition mariadbd creates (doc 12
// §4.2, product doc 09 §2.2). MariaDB has column types, attributes and table
// options the SQL parser does not know, so the text is split into its clauses
// at the commas outside quotes and parentheses, and whole clauses are kept or
// dropped; a kept clause is the Source's own text. FULLTEXT, SPATIAL and VECTOR
// indexes are removed with a warning, as are foreign keys to tables the service
// account cannot see. Of the table options only the character set, collation
// and comment are kept, because an option made for another storage engine
// would be refused.
package discovery

import (
	"fmt"
	"strings"
)

// Engine is the storage engine every VDB table uses.
const Engine = "vdb_mariadb_storage"

// clauseKind is what a clause of a table definition defines.
type clauseKind int

const (
	columnClause clauseKind = iota
	index
	foreignKey
	check
	period
)

// clause is one comma-separated part of a table definition.
type clause struct {
	kind clauseKind
	name string // the column, index or constraint; PRIMARY for the primary key
	text string
	// unsupported names an index type VDB does not have: FULLTEXT, SPATIAL, VECTOR.
	unsupported string
	refDB, ref  string // foreign key: the referenced table
}

// word is one token of a definition: a quoted string or name with its quotes,
// a bare word, or one other character.
type word struct {
	text       string
	start, end int
}

func (w word) is(s string) bool { return strings.EqualFold(w.text, s) }

// quoted returns the name in a quoted word, or the word itself.
func (w word) quoted() string {
	t := w.text
	if len(t) >= 2 && (t[0] == '`' || t[0] == '"') {
		q := t[:1]
		return strings.ReplaceAll(t[1:len(t)-1], q+q, q)
	}
	return t
}

func wordChar(c byte) bool {
	return c == '_' || c == '$' || c >= 0x80 || (c >= '0' && c <= '9') || (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
}

// words splits a definition. Blanks and /*M! */ markers are left out: the
// words inside a version comment count, the comment's marks do not.
func words(s string) ([]word, error) {
	var out []word
	for i := 0; i < len(s); {
		c := s[i]
		start := i
		switch {
		case c == ' ' || c == '\n' || c == '\t' || c == '\r':
			i++
			continue
		case c == '\'' || c == '`' || c == '"':
			i++
			for {
				if i >= len(s) {
					return nil, fmt.Errorf("discovery.define: unterminated %c in the table definition", c)
				}
				if s[i] == '\\' && c != '`' {
					i += 2
					continue
				}
				if s[i] == c {
					if i+1 < len(s) && s[i+1] == c {
						i += 2
						continue
					}
					i++
					break
				}
				i++
			}
		case strings.HasPrefix(s[i:], "/*"):
			i += 2
			for i < len(s) && (s[i] == 'M' || s[i] == '!' || (s[i] >= '0' && s[i] <= '9')) {
				i++
			}
			continue
		case strings.HasPrefix(s[i:], "*/"):
			i += 2
			continue
		case wordChar(c):
			for i < len(s) && wordChar(s[i]) {
				i++
			}
		default:
			i++
		}
		out = append(out, word{text: s[start:i], start: start, end: i})
	}
	return out, nil
}

// split returns the clauses of a CREATE TABLE and the words of its options.
func split(create string) ([]clause, []word, error) {
	ws, err := words(create)
	if err != nil {
		return nil, nil, err
	}
	if len(ws) < 4 || !ws[0].is("CREATE") || !ws[1].is("TABLE") || ws[3].text != "(" {
		return nil, nil, fmt.Errorf("discovery.define: not a CREATE TABLE")
	}
	var out []clause
	depth, from := 1, 4
	for k := 4; k < len(ws); k++ {
		switch ws[k].text {
		case "(":
			depth++
		case ")":
			depth--
		}
		if depth == 0 || (depth == 1 && ws[k].text == ",") {
			if k > from {
				out = append(out, newClause(create, ws[from:k]))
			}
			from = k + 1
		}
		if depth == 0 {
			return out, ws[k+1:], nil
		}
	}
	return nil, nil, fmt.Errorf("discovery.define: the table definition has no end")
}

func newClause(create string, ws []word) clause {
	c := clause{text: create[ws[0].start:ws[len(ws)-1].end]}
	at := func(i int) word {
		if i < len(ws) {
			return ws[i]
		}
		return word{}
	}
	if t := ws[0].text[0]; t == '`' || t == '"' {
		c.name = ws[0].quoted()
		c.text = strings.TrimSpace(uncompressed(create, ws))
		return c
	}
	c.kind = index
	switch w := ws[0]; {
	case w.is("PRIMARY"):
		c.name = "PRIMARY"
	case w.is("UNIQUE"):
		c.name = at(2).quoted()
	case w.is("KEY"), w.is("INDEX"):
		c.name = at(1).quoted()
	case w.is("FULLTEXT"), w.is("SPATIAL"), w.is("VECTOR"):
		c.name, c.unsupported = at(2).quoted(), strings.ToUpper(w.text)
	case w.is("PERIOD"):
		c.kind = period
	case w.is("CONSTRAINT"):
		c.kind, c.name = check, at(1).quoted()
		if !at(2).is("FOREIGN") {
			break
		}
		c.kind = foreignKey
		for k := range ws {
			if ws[k].is("REFERENCES") {
				c.ref = at(k + 1).quoted()
				if at(k+2).text == "." {
					c.refDB, c.ref = c.ref, at(k+3).quoted()
				}
				break
			}
		}
	default:
		c.kind = check
	}
	return c
}

// uncompressed is a column's text without the COMPRESSED attribute, which
// concerns how the Source stores the value. SHOW CREATE TABLE prints it in a
// version comment.
func uncompressed(create string, ws []word) string {
	last := ws[len(ws)-1].end
	for k, w := range ws {
		if k == 0 || !w.is("COMPRESSED") {
			continue
		}
		open := strings.LastIndex(create[ws[0].start:w.start], "/*")
		end := strings.Index(create[w.end:], "*/")
		if open < 0 || end < 0 || ws[0].start+open < ws[k-1].end {
			continue
		}
		stop := w.end + end + 2
		if stop > last {
			last = stop
		}
		return create[ws[0].start:ws[0].start+open] + strings.TrimLeft(create[stop:last], " ")
	}
	return create[ws[0].start:last]
}

// Define rewrites a Source CREATE TABLE. visible reports whether a referenced
// table can be seen by the service account; db is the table's database.
func Define(create, db string, visible func(db, table string) bool) (string, []string, error) {
	cs, opts, err := split(create)
	if err != nil {
		return "", nil, err
	}
	var warnings, keep []string
	for _, c := range cs {
		switch {
		case c.kind == period:
			return "", nil, fmt.Errorf("discovery.define: tables with a PERIOD are not supported")
		case c.unsupported != "":
			warnings = append(warnings, "index "+c.name+" removed: "+c.unsupported+" indexes are not supported")
			continue
		case c.kind == foreignKey:
			rdb := db
			if c.refDB != "" {
				rdb = c.refDB
			}
			if visible != nil && !visible(rdb, c.ref) {
				warnings = append(warnings, "foreign key "+c.name+" removed: it references "+rdb+"."+c.ref+", which the service account cannot see")
				continue
			}
		}
		keep = append(keep, c.text)
	}
	o, err := options(create, opts)
	if err != nil {
		return "", nil, err
	}
	ws, _ := words(create)
	return "CREATE TABLE " + ws[2].text + " (\n  " + strings.Join(keep, ",\n  ") + "\n) ENGINE=" + Engine + o, warnings, nil
}

// options returns the table options to keep.
func options(create string, ws []word) (string, error) {
	var out string
	for k := 0; k < len(ws); k++ {
		w := ws[k]
		if w.is("PARTITION") {
			break // the rest of the statement
		}
		if w.is("VERSIONING") {
			return "", fmt.Errorf("discovery.define: system-versioned tables are not supported")
		}
		if (w.is("CHARSET") || w.is("COLLATE") || w.is("COMMENT")) && k+2 < len(ws) && ws[k+1].text == "=" {
			if w.is("CHARSET") {
				out += " DEFAULT"
			}
			out += " " + strings.ToUpper(w.text) + "=" + ws[k+2].text
			k += 2
		}
	}
	return out, nil
}

// TextLines returns the column and index clauses of a CREATE TABLE by lower
// case name, without the indexes VDB does not have (the schema poller).
func TextLines(create string) (columns, indexes map[string]string) {
	columns, indexes = map[string]string{}, map[string]string{}
	cs, _, err := split(create)
	if err != nil {
		return
	}
	for _, c := range cs {
		switch {
		case c.kind == columnClause:
			columns[strings.ToLower(c.name)] = c.text
		case c.kind == index && c.unsupported == "":
			indexes[strings.ToLower(c.name)] = c.text
		}
	}
	return
}

// expressionDefault turns a COLUMN_DEFAULT that is an SQL expression into the
// value it stands for: a quoted string into its text and the word NULL into
// NULL. Numbers and function calls stay as they are.
func expressionDefault(s string) (string, bool) {
	if s == "NULL" {
		return "", true
	}
	if len(s) < 2 || s[0] != '\'' || s[len(s)-1] != '\'' {
		return s, false
	}
	var b strings.Builder
	for i := 1; i < len(s)-1; i++ {
		c := s[i]
		if c == '\\' && i+1 < len(s)-1 {
			i++
			switch s[i] {
			case 'n':
				c = '\n'
			case 'r':
				c = '\r'
			case 't':
				c = '\t'
			case '0':
				c = 0
			case 'Z':
				c = 0x1a
			default:
				c = s[i]
			}
		} else if c == '\'' {
			i++
		}
		b.WriteByte(c)
	}
	return b.String(), false
}
