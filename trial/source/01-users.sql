-- 01-users.sql: the trial Source's accounts.
--   test_admin  full access; seeds the Source and logs in to VDB
--   vdb_svc     VDB's service account, with only what docs/installation.md lists
--   app_ro      read access through a role; native password
--   app_locked  locked on the Source
CREATE USER 'test_admin'@'%' IDENTIFIED VIA caching_sha2_password USING PASSWORD('testadmin');
GRANT ALL PRIVILEGES ON *.* TO 'test_admin'@'%' WITH GRANT OPTION;

CREATE USER 'vdb_svc'@'%' IDENTIFIED BY 'vdbsvc' REQUIRE SSL;
GRANT SELECT, SHOW VIEW, SHOW CREATE ROUTINE ON testdb.* TO 'vdb_svc'@'%';
GRANT SELECT (User, Host, plugin, ssl_type, password_expired, is_role, default_role, Process_priv, Select_priv, Insert_priv, Update_priv, Delete_priv, Create_priv, Drop_priv, Alter_priv, Index_priv, References_priv, Create_view_priv, Show_view_priv, Create_routine_priv, Alter_routine_priv, Execute_priv, Trigger_priv, Create_tmp_table_priv, Lock_tables_priv) ON mysql.user TO 'vdb_svc'@'%';
GRANT SELECT ON mysql.db TO 'vdb_svc'@'%';
GRANT SELECT ON mysql.tables_priv TO 'vdb_svc'@'%';
GRANT SELECT ON mysql.columns_priv TO 'vdb_svc'@'%';
GRANT SELECT ON mysql.procs_priv TO 'vdb_svc'@'%';
GRANT SELECT ON mysql.roles_mapping TO 'vdb_svc'@'%';

CREATE ROLE reader;
GRANT SELECT ON testdb.* TO reader;
CREATE USER 'app_ro'@'%' IDENTIFIED VIA mysql_native_password USING PASSWORD('appro');
GRANT reader TO 'app_ro'@'%';
SET DEFAULT ROLE reader FOR 'app_ro'@'%';

CREATE USER 'app_locked'@'%' IDENTIFIED BY 'applocked' ACCOUNT LOCK;
GRANT SELECT ON testdb.* TO 'app_locked'@'%';
