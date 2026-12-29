-- vdb-mariadb oracle regression: an UPDATE reading a LIKE range must not warn
-- seed: 1
-- mode: single
UPDATE {p}_a SET k = k + 1, s = 'ALPHA1' WHERE s LIKE 'A%';
