-- 02-data.sql: tables that use what MariaDB has and MySQL does not.
USE testdb;
CREATE TABLE users (id INT AUTO_INCREMENT PRIMARY KEY, name VARCHAR(40) NOT NULL DEFAULT 'it''s', email VARCHAR(60) COLLATE utf8mb4_bin,
  tok UUID DEFAULT UUID(), ip INET6, doc JSON, amount DECIMAL(10,2) DEFAULT 1.50, twice INT AS (id * 2) VIRTUAL,
  made TIMESTAMP DEFAULT CURRENT_TIMESTAMP, KEY by_name (name), UNIQUE KEY by_email (email), CHECK (amount >= 0)) COMMENT='people, ENGINE=x';
INSERT INTO users (name, email, tok, ip, doc, amount, made) VALUES
  ('Ann', 'ann@example.com', '11111111-1111-1111-8111-111111111111', '::1', '{"a": 1}', 10.00, '2026-01-01 00:00:00'),
  ('Bob', 'bob@example.com', '22222222-2222-2222-8222-222222222222', '10.0.0.1', '[1, 2]', 20.00, '2026-01-02 00:00:00'),
  ('Çem', NULL, '33333333-3333-3333-8333-333333333333', NULL, NULL, 30.25, '2026-01-03 00:00:00');
CREATE TABLE orders (id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY, user_id INT NOT NULL, state ENUM('new','paid','sent') NOT NULL DEFAULT 'new', note TEXT,
  CONSTRAINT fk_user FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE, KEY by_state (state, id), FULLTEXT KEY ft (note));
INSERT INTO orders (user_id, state, note) SELECT 1 + seq % 3, ELT(1 + seq % 3, 'new', 'paid', 'sent'), CONCAT('order ', seq) FROM seq_1_to_3000;
CREATE TABLE parted (id INT PRIMARY KEY, v INT) PARTITION BY HASH (id) PARTITIONS 4;
INSERT INTO parted SELECT seq, seq * 10 FROM seq_1_to_100;
CREATE TABLE history (id INT PRIMARY KEY) WITH SYSTEM VERSIONING;
CREATE SEQUENCE ids;
CREATE VIEW paid AS SELECT o.id, u.name FROM orders o JOIN users u ON u.id = o.user_id WHERE o.state = 'paid';
CREATE FUNCTION dbl(x INT) RETURNS INT DETERMINISTIC RETURN x * 2;
