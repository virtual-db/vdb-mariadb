-- A table with no usable key: its only UNIQUE key is nullable. A row deleted or
-- changed in VDB is gone for lookups by that key too, and its value is free.
SELECT * FROM uniq_nokey ORDER BY u, n;
DELETE FROM uniq_nokey WHERE n = 2;
SELECT * FROM uniq_nokey WHERE u = 2;
SELECT * FROM uniq_nokey WHERE u IN (1, 2, 3) ORDER BY u;
INSERT INTO uniq_nokey VALUES (2, 20);
INSERT INTO uniq_nokey VALUES (2, 21);
UPDATE uniq_nokey SET n = 30 WHERE u = 3;
SELECT * FROM uniq_nokey WHERE u = 3;
UPDATE uniq_nokey SET u = 5 WHERE u = 1;
SELECT * FROM uniq_nokey WHERE u = 1;
INSERT INTO uniq_nokey VALUES (1, 10), (3, 31);
INSERT INTO uniq_nokey VALUES (1, 10);
DELETE FROM uniq_nokey WHERE u IS NULL LIMIT 1;
SELECT * FROM uniq_nokey WHERE u IS NULL;
REPLACE INTO uniq_nokey VALUES (5, 50);
SELECT a.u, b.n FROM uniq_nokey a JOIN uniq_nokey b ON a.u = b.u ORDER BY a.u;
SELECT * FROM uniq_nokey ORDER BY u, n;
