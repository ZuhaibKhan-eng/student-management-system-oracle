# student-management-system-oracle
Oracle Database Student Management System — 13-module project covering ERD design, DDL, DML, Views, Indexes, Stored Procedures, Triggers, and Window Functions using Oracle XE.

**Status:** modules 01 to 10 are complete. Modules 11 to 13 are in progress.

## Setup

Run these from the repository's root folder, in an empty schema:

```
sqlplus user/password@//localhost/XEPDB1 @install.sql
```

In SQL Developer, open `install.sql` and press F5 (Run Script).

| Script | What it does |
| --- | --- |
| `install.sql` | Creates the 8 tables, loads the sample data and runs the checks |
| `verify.sql` | Shows row counts and checks the data for mistakes |
| `reset.sql` | Deletes the 8 tables, their data, sequences and views, so you can install again |

The table design is in the [ERD](01_erd_design/ERD.md).

## Modules

| Module | Topic | Notes |
| --- | --- | --- |
| [01](01_erd_design/ERD.md) | ERD design | |
| [02](02_create_tables/02_create_tables.sql) | Create tables | Run by `install.sql` |
| [03](03_insert_data/03_insert_data.sql) | Insert data | Run by `install.sql` |
| [04](04_select_queries/04_select_queries.sql) | SELECT queries | |
| [05](05_joins/05_joins.sql) | Joins | |
| [06](06_aggregates/06_aggregates.sql) | Aggregates | |
| [07](07_subqueries/07_subqueries.sql) | Subqueries | |
| [08](08_views/08_views.sql) | Views | Needs the `CREATE VIEW` privilege |
| [09](09_indexes/09_indexes.sql) | Indexes | Run once after each install |
| [10](10_window_functions/10_window_functions.sql) | Window functions | Run module 08 first |

In SQL*Plus, run `SET SQLBLANKLINES ON` and `SET DEFINE OFF` before running a module by hand.
