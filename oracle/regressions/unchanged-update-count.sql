-- vdb-mariadb oracle regression: an UPDATE that changes nothing affects no row
-- seed: 5
-- mode: single
UPDATE {p}_b SET a_id = 1072 WHERE id = 103;
