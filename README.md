# student-management-system-oracle
Oracle Database Student Management System — 13-module project covering ERD design, DDL, DML, Views, Indexes, Stored Procedures, Triggers, and Window Functions using Oracle XE.

**Status:** modules 01 to 06 are complete. Modules 07 to 13 are in progress.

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
| `reset.sql` | Deletes the 8 tables, their data and their sequences, so you can install again |

The table design is in the [ERD](01_erd_design/ERD.md).
