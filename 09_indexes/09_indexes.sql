--------------------------------------------------------------------------------
-- PROJECT      : Student Management System (SMS) - Oracle SQL
-- MODULE       : 09 - Indexes
-- DESCRIPTION  : Finds missing indexes, creates them, and reads execution plans.
-- RUN AFTER    : install.sql
-- NOTE         : Run once. A second run stops at ORA-00955 (name already used)
--                unless you run reset.sql and install.sql first.
--------------------------------------------------------------------------------
/*
An index helps Oracle find rows without reading the whole table.
The cost: every INSERT, UPDATE and DELETE has to maintain it too.
  - PRIMARY KEY and UNIQUE constraints create an index automatically
  - FOREIGN KEY constraints do not. An unindexed foreign key slows joins, and
    deleting a parent row can lock the whole child table
  - on small tables, such as this sample data, Oracle often prefers a full scan
*/
--------------------------------------------------------------------------------
--Batch 1: What is indexed already?
--------------------------------------------------------------------------------
--Task 01:
--List the indexes that the constraints created.
  select i.table_name, i.index_name, i.uniqueness, c.column_name, c.column_position
  from user_indexes i
  join user_ind_columns c on i.index_name = c.index_name
  where i.table_name in ('DEPARTMENTS','PROGRAMS','TEACHERS','COURSES',
                         'STUDENTS','ENROLLMENTS','GRADES','ATTENDANCE')
  order by i.table_name, i.index_name, c.column_position;
--------------------------------------------------------------------------------
--Task 02:
--Find foreign keys that are not the first column of any index.
--All foreign keys in this schema have one column.
  select cc.table_name, cc.column_name, uc.constraint_name
  from user_constraints uc
  join user_cons_columns cc on uc.constraint_name = cc.constraint_name
  where uc.constraint_type = 'R'
  and not exists (select 1 from user_ind_columns ic
                  where ic.table_name = cc.table_name
                  and ic.column_name = cc.column_name
                  and ic.column_position = 1)
  order by cc.table_name, cc.column_name;
--------------------------------------------------------------------------------
--Batch 2: Creating indexes
--------------------------------------------------------------------------------
--Task 01:
--Index the foreign keys found above.
--enrollments.student_id and attendance.student_id are not in the list, because
--they are the first column of a unique constraint.
  create index idx_programs_dept on programs (dept_id);
  create index idx_teachers_dept on teachers (dept_id);
  create index idx_courses_program on courses (program_id);
  create index idx_courses_teacher on courses (teacher_id);
  create index idx_students_program on students (program_id);
  create index idx_enrollments_course on enrollments (course_id);
--------------------------------------------------------------------------------
--Task 02:
--Composite index. It covers the attendance.course_id foreign key and also helps
--"attendance for this course on this date". Column order matters: it does not
--help much when a query filters on attendance_date alone.
  create index idx_attendance_course_date on attendance (course_id, attendance_date);
--------------------------------------------------------------------------------
--Task 03:
--Function-based index, for searching by last name in any letter case.
--A normal index on last_name cannot be used for UPPER(last_name).
  create index idx_students_upper_last on students (upper(last_name));
--------------------------------------------------------------------------------
--Task 04:
--Unique index. No two students can share a CNIC, but many can have none,
--because Oracle does not store all-NULL keys in this type of index.
  create unique index uq_students_cnic on students (cnic);
--------------------------------------------------------------------------------
--Task 05:
--Run the missing-index check again. It should return no rows.
  select cc.table_name, cc.column_name, uc.constraint_name
  from user_constraints uc
  join user_cons_columns cc on uc.constraint_name = cc.constraint_name
  where uc.constraint_type = 'R'
  and not exists (select 1 from user_ind_columns ic
                  where ic.table_name = cc.table_name
                  and ic.column_name = cc.column_name
                  and ic.column_position = 1)
  order by cc.table_name, cc.column_name;
--------------------------------------------------------------------------------
--Batch 3: Reading execution plans
--EXPLAIN PLAN shows how Oracle would run a query, without running it.
--------------------------------------------------------------------------------
--Task 01:
--Refresh the statistics that the optimizer uses to choose a plan.
  begin
    dbms_stats.gather_schema_stats(ownname => user, cascade => true);
  end;
/
--------------------------------------------------------------------------------
--Task 02:
--Search by primary key. Look for INDEX UNIQUE SCAN in the plan.
  explain plan for
  select * from students where student_id = 1;

  select * from table(dbms_xplan.display(format => 'BASIC'));
--------------------------------------------------------------------------------
--Task 03:
--Search on a column with no index. Look for TABLE ACCESS FULL.
  explain plan for
  select * from students where first_name = 'Areeba';

  select * from table(dbms_xplan.display(format => 'BASIC'));
--------------------------------------------------------------------------------
--Task 04:
--Search with the function-based index. Look for IDX_STUDENTS_UPPER_LAST.
  explain plan for
  select * from students where upper(last_name) = 'SALEEM';

  select * from table(dbms_xplan.display(format => 'BASIC'));
--------------------------------------------------------------------------------
--Task 05:
--Attendance for one course on one date. Look for IDX_ATTENDANCE_COURSE_DATE.
  explain plan for
  select student_id, status from attendance
  where course_id = 1 and attendance_date = date '2025-09-15';

  select * from table(dbms_xplan.display(format => 'BASIC'));
--------------------------------------------------------------------------------
--Batch 4: Managing indexes
--------------------------------------------------------------------------------
--Task 01:
--An invisible index is maintained but ignored by the optimizer. It is a safe way
--to test what happens without an index before you drop it.
  alter index idx_students_upper_last invisible;

  explain plan for
  select * from students where upper(last_name) = 'SALEEM';

  select * from table(dbms_xplan.display(format => 'BASIC'));

  alter index idx_students_upper_last visible;
--------------------------------------------------------------------------------
--Task 02:
--Create an index that is not useful, then drop it. Every student is 'Active', so
--an index on status would not narrow the search.
  create index idx_students_status on students (status);
  drop index idx_students_status;
--------------------------------------------------------------------------------
--Task 03:
--List the indexes this module added.
  select table_name, index_name, index_type, uniqueness, visibility
  from user_indexes
  where index_name like 'IDX\_%' escape '\'
  or index_name = 'UQ_STUDENTS_CNIC'
  order by table_name, index_name;
--------------------------------------------------------------------------------
-- END OF MODULE 09
