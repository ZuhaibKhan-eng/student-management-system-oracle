# Student Management System (Oracle SQL and PL/SQL)

A university database built on Oracle XE, from the ERD to stored procedures, triggers and reports. It covers departments, programs, teachers, courses, students, enrollments, grades and attendance for a Pakistani university.

The project has 13 modules. Each one is a commented script that covers one topic and works on the same sample data.

## What it shows

- **Database design:** 8 related tables with primary, foreign, unique and check constraints
- **SQL:** joins, aggregates, subqueries, `WITH`, window functions, `ROLLUP`, `PIVOT` and `LISTAGG`
- **PL/SQL:** functions, procedures, a package, cursors and error handling
- **Data rules in the database:** triggers that block invalid attendance, calculate grades, limit credit hours and record every grade change
- **Performance:** foreign key, composite and function-based indexes, checked with execution plans

## Setup

You need Oracle Database 21c XE and an empty schema. Its user needs these privileges:

```sql
CREATE USER sms IDENTIFIED BY your_password QUOTA UNLIMITED ON users;
GRANT CREATE SESSION, CREATE TABLE, CREATE SEQUENCE, CREATE VIEW,
      CREATE PROCEDURE, CREATE TRIGGER TO sms;
```

Then run these from the repository's root folder:

```
sqlplus sms/your_password@//localhost/XEPDB1
SQL> @install.sql
SQL> @run_modules.sql
```

In SQL Developer, open each file and press F5 (Run Script).

| Script | What it does |
| --- | --- |
| `install.sql` | Creates the 8 tables, loads the sample data and checks it |
| `run_modules.sql` | Runs modules 04 to 13 in order. Run it once after each install |
| `verify.sql` | Shows row counts and checks the data for mistakes. Changes nothing |
| `reset.sql` | **Deletes everything the project created, including all data,** so you can install again |

## Database design

![Entity relationship diagram](01_erd_design/SMS_ERD_v3.png)

The [ERD page](01_erd_design/ERD.md) has the design notes and an editable version of the diagram.

## Modules

| Module | Topic | Covers |
| --- | --- | --- |
| [01](01_erd_design/ERD.md) | ERD design | Tables, keys and relationships |
| [02](02_create_tables/02_create_tables.sql) | Create tables | Tables, sequences, constraints, comments |
| [03](03_insert_data/03_insert_data.sql) | Insert data | 311 rows, with foreign keys looked up by code or email |
| [04](04_select_queries/04_select_queries.sql) | SELECT queries | Filtering, sorting, aliases, row limiting |
| [05](05_joins/05_joins.sql) | Joins | Inner, left, right and multi-table joins |
| [06](06_aggregates/06_aggregates.sql) | Aggregates | `GROUP BY`, `HAVING` |
| [07](07_subqueries/07_subqueries.sql) | Subqueries | Single-row, multi-row, correlated, `EXISTS`, `WITH` |
| [08](08_views/08_views.sql) | Views | 7 views, `WITH CHECK OPTION`, `WITH READ ONLY` |
| [09](09_indexes/09_indexes.sql) | Indexes | Missing-index check, composite and function-based indexes, plans |
| [10](10_window_functions/10_window_functions.sql) | Window functions | Ranking, running totals, `LAG`, `LEAD` |
| [11](11_stored_procedures/11_stored_procedures.sql) | Stored procedures | Enrolling, dropping, grading, CGPA, transcript package |
| [12](12_triggers/12_triggers.sql) | Triggers | Row and compound triggers, grade history table |
| [13](13_reports/13_reports.sql) | Reports | 10 reports for students, courses and the university |

Modules 10, 11 and 13 use the views from module 08, and module 12 uses the functions from module 11. If you run a module by hand in SQL*Plus, first run `SET SQLBLANKLINES ON` and `SET DEFINE OFF`.

## Sample output

Enrollment status per semester:

```text
SEMESTER               ENROLLED  COMPLETED    DROPPED
-------------------- ---------- ---------- ----------
Fall 2025                     0         28          2
Spring 2026                  12          9          2
```

Business rules enforced by the stored procedures:

```text
ORA-20001: Student not found: nobody@student.edu
ORA-20003: Course not found: XX999
ORA-20004: BBA101 is not part of the student's program
ORA-20005: Student already has this course with status Completed
ORA-20002: Student is not active: On Leave
ORA-20007: Cannot grade a dropped course
ORA-20008: Marks must be between 0 and 100
ORA-20006: Enrollment not found: -1
ORA-20009: A completed course cannot be dropped
```

See [docs/sample_output.md](docs/sample_output.md) for transcripts, rankings, reports and an execution plan.

## Author

Zuhaib Khan
