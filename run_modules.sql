--------------------------------------------------------------------------------
-- Runs modules 04 to 13 in order and shows their results.
-- Run install.sql first. Run once per install, because modules 09 and 12 create
-- indexes, a table and a sequence that cannot be created twice.
--------------------------------------------------------------------------------
SET DEFINE OFF
SET SQLBLANKLINES ON
SET SERVEROUTPUT ON
SET LINESIZE 160
SET PAGESIZE 100
SET TAB OFF

COLUMN first_name      FORMAT A12
COLUMN last_name       FORMAT A12
COLUMN email           FORMAT A30
COLUMN student_name    FORMAT A18
COLUMN teacher_name    FORMAT A18
COLUMN designation     FORMAT A20
COLUMN course_name     FORMAT A34
COLUMN course_code     FORMAT A12
COLUMN course_codes    FORMAT A28
COLUMN program_name    FORMAT A34
COLUMN program_code    FORMAT A12
COLUMN dept_name       FORMAT A30
COLUMN department      FORMAT A30
COLUMN program         FORMAT A12
COLUMN dept_code       FORMAT A10
COLUMN chart           FORMAT A12
COLUMN table_name      FORMAT A12
COLUMN column_name     FORMAT A16
COLUMN index_name      FORMAT A28
COLUMN constraint_name FORMAT A24
COLUMN view_name       FORMAT A24
COLUMN object_name     FORMAT A24
COLUMN trigger_name    FORMAT A30
COLUMN reason          FORMAT A22

PROMPT ===== Module 04: SELECT queries =====
@@04_select_queries/04_select_queries.sql
PROMPT ===== Module 05: Joins =====
@@05_joins/05_joins.sql
PROMPT ===== Module 06: Aggregates =====
@@06_aggregates/06_aggregates.sql
PROMPT ===== Module 07: Subqueries =====
@@07_subqueries/07_subqueries.sql
PROMPT ===== Module 08: Views =====
@@08_views/08_views.sql
PROMPT ===== Module 09: Indexes =====
@@09_indexes/09_indexes.sql
PROMPT ===== Module 10: Window functions =====
@@10_window_functions/10_window_functions.sql
PROMPT ===== Module 11: Stored procedures =====
@@11_stored_procedures/11_stored_procedures.sql
PROMPT ===== Module 12: Triggers =====
@@12_triggers/12_triggers.sql
PROMPT ===== Module 13: Reports =====
@@13_reports/13_reports.sql
