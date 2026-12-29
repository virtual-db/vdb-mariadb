-- init-template.sql: run once while building the template data directory. It
-- creates the control account, which logs in through the Unix socket as OS user
-- vdb, and removes every other account mariadb-install-db created. mariadb.sys
-- stays: it cannot log in, and it owns the mysql.user view.
CREATE USER 'vdb_admin'@'localhost' IDENTIFIED VIA unix_socket AS 'vdb';
GRANT ALL PRIVILEGES ON *.* TO 'vdb_admin'@'localhost' WITH GRANT OPTION;
DROP USER IF EXISTS 'root'@'localhost', 'vdb'@'localhost', ''@'localhost';
-- GRANT PROXY needs a grantor who holds PROXY, and an init file runs as nobody.
-- The empty names mean any account.
DELETE FROM mysql.proxies_priv;
INSERT INTO mysql.proxies_priv (Host, User, Proxied_host, Proxied_user, With_grant, Grantor)
  VALUES ('localhost', 'vdb_admin', '', '', 1, '');
