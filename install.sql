--------------------------------------------------------------------------------
-- Installs the Student Management System: creates the tables and loads the data.
-- Run from the repository's root folder, in an empty schema:
--   SQL*Plus / SQLcl : sqlplus user/password@//localhost/XEPDB1 @install.sql
--   SQL Developer    : open this file and press F5 (Run Script)
-- To start again, run reset.sql first.
--------------------------------------------------------------------------------
SET DEFINE OFF
SET SQLBLANKLINES ON
SET FEEDBACK OFF
WHENEVER SQLERROR EXIT FAILURE ROLLBACK

PROMPT Creating tables...
@@02_create_tables/02_create_tables.sql

PROMPT Loading sample data...
@@03_insert_data/03_insert_data.sql

PROMPT Checking the data...
@@verify.sql

WHENEVER SQLERROR CONTINUE
SET FEEDBACK ON
PROMPT Install complete.
