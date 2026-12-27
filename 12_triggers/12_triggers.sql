--------------------------------------------------------------------------------
-- PROJECT      : Student Management System (SMS) - Oracle SQL
-- MODULE       : 12 - Triggers
-- DESCRIPTION  : Enforces rules that constraints cannot, and records grade changes.
-- RUN AFTER    : install.sql, 08_views.sql, 11_stored_procedures.sql
-- NOTE         : Run once. A second run stops at ORA-00955 (name already used)
--                unless you run reset.sql and install.sql first.
--------------------------------------------------------------------------------
/*
A trigger runs automatically when a table changes.
  BEFORE ... FOR EACH ROW : can check or change the new values (:NEW)
  AFTER ... FOR EACH ROW  : good for keeping a history (:OLD and :NEW)
  COMPOUND TRIGGER        : several timing points that share variables. It avoids
                            ORA-04091 (mutating table), which a row trigger gets
                            when it queries the table being changed.

Errors raised by this module:
  -20101 attendance for a student who is not enrolled
  -20102 more than 18 credit hours in one semester
*/
set serveroutput on
--------------------------------------------------------------------------------
--Batch 1: Creating the triggers
--------------------------------------------------------------------------------
--Task 01:
--Block attendance for a student who is not enrolled in the course.
--Module 02 left this rule out of the table design on purpose.
create or replace trigger trg_attendance_enrolled
before insert or update of student_id, course_id on attendance
for each row
declare
    v_count pls_integer;
begin
    select count(*)
    into   v_count
    from   enrollments
    where  student_id = :new.student_id
    and    course_id  = :new.course_id
    and    enrollment_status <> 'Dropped';

    if v_count = 0 then
        raise_application_error(-20101, 'Student ' || :new.student_id
            || ' is not enrolled in course ' || :new.course_id);
    end if;
end trg_attendance_enrolled;
/
show errors
--------------------------------------------------------------------------------
--Task 02:
--Keep the letter and points in step with the marks, whoever changes the row.
--Rows with no marks are left alone, so W and I grades still work.
create or replace trigger trg_grades_calculate
before insert or update of marks_obtained, grade_letter, grade_points on grades
for each row
when (new.marks_obtained is not null)
begin
    :new.grade_letter := fn_grade_letter(:new.marks_obtained);
    :new.grade_points := fn_grade_points(:new.marks_obtained);
end trg_grades_calculate;
/
show errors
--------------------------------------------------------------------------------
--Task 03:
--Record every grade change: who, when, and the marks before and after.
create sequence grade_audit_seq start with 1 increment by 1 nocache nocycle;

create table grade_audit (
    audit_id       number(12)    not null,
    enrollment_id  number(10)    not null,   -- no foreign key, so history survives a delete
    action         varchar2(10)  not null,
    old_marks      number(5,2),
    new_marks      number(5,2),
    changed_by     varchar2(128) not null,
    changed_at     timestamp     not null,
    constraint pk_grade_audit primary key (audit_id),
    constraint chk_grade_audit_action check (action in ('INSERT', 'UPDATE', 'DELETE'))
);

comment on table grade_audit is 'History of grade changes, filled by trg_grades_audit';

create or replace trigger trg_grades_audit
after insert or update or delete on grades
for each row
declare
    v_action grade_audit.action%type;
begin
    v_action := case when inserting then 'INSERT'
                     when updating  then 'UPDATE'
                     else 'DELETE' end;

    insert into grade_audit (audit_id, enrollment_id, action, old_marks, new_marks,
                             changed_by, changed_at)
    values (grade_audit_seq.nextval, nvl(:new.enrollment_id, :old.enrollment_id),
            v_action, :old.marks_obtained, :new.marks_obtained,
            sys_context('USERENV', 'SESSION_USER'), systimestamp);
end trg_grades_audit;
/
show errors
--------------------------------------------------------------------------------
--Task 04 (the important one):
--Limit a student to 18 credit hours per semester. The rule has to read
--ENROLLMENTS while ENROLLMENTS is changing, so it needs a compound trigger:
--collect the students row by row, then check them once at the end.
create or replace trigger trg_enrollments_credit_limit
for insert or update on enrollments
compound trigger

    c_max_credits constant pls_integer := 18;

    type t_students is table of boolean index by pls_integer;
    g_students t_students;

    after each row is
    begin
        g_students(:new.student_id) := true;
    end after each row;

    after statement is
        v_student_id pls_integer := g_students.first;
    begin
        while v_student_id is not null loop
            for r in (
                select c.semester, sum(c.credit_hours) as credits
                from   enrollments e
                join   courses c on e.course_id = c.course_id
                where  e.student_id = v_student_id
                and    e.enrollment_status <> 'Dropped'
                group by c.semester
                having sum(c.credit_hours) > c_max_credits
            ) loop
                raise_application_error(-20102, 'Student ' || v_student_id || ' would have '
                    || r.credits || ' credit hours in ' || r.semester
                    || '. The limit is ' || c_max_credits);
            end loop;

            v_student_id := g_students.next(v_student_id);
        end loop;
    end after statement;

end trg_enrollments_credit_limit;
/
show errors
--------------------------------------------------------------------------------
--Batch 2: Testing the triggers
--Every test ends with ROLLBACK, so the sample data does not change.
--------------------------------------------------------------------------------
--Task 01:
--Attendance: an enrolled student is accepted, a student from another course is not.
declare
    v_student students.student_id%type;
    v_course  courses.course_id%type;
begin
    select student_id into v_student from students where email = 'areeba.saleem@student.edu';

    select course_id into v_course from courses where course_code = 'CS101';
    insert into attendance (attendance_id, student_id, course_id, attendance_date, status)
    values (attendance_seq.nextval, v_student, v_course, date '2025-10-06', 'Present');
    dbms_output.put_line('CS101  : accepted');

    select course_id into v_course from courses where course_code = 'BBA101';
    begin
        insert into attendance (attendance_id, student_id, course_id, attendance_date, status)
        values (attendance_seq.nextval, v_student, v_course, date '2025-10-06', 'Present');
        dbms_output.put_line('BBA101 : NOT BLOCKED');
    exception
        when others then dbms_output.put_line('BBA101 : ' || sqlerrm);
    end;

    rollback;
end;
/
--------------------------------------------------------------------------------
--Task 02:
--Grades: change only the marks. The letter and points follow, and the change
--appears in the audit table.
declare
    v_id     grades.enrollment_id%type;
    v_grade  grades%rowtype;
begin
    select g.enrollment_id
    into   v_id
    from   grades g
    join   enrollments e on g.enrollment_id = e.enrollment_id
    join   students s on e.student_id = s.student_id
    where  s.email = 'talha.nawaz@student.edu';

    update grades set marks_obtained = 94 where enrollment_id = v_id;
    select * into v_grade from grades where enrollment_id = v_id;
    dbms_output.put_line('Grade  : ' || v_grade.marks_obtained || ' '
                         || v_grade.grade_letter || ' ' || v_grade.grade_points);

    delete from grades where enrollment_id = v_id;

    for r in (select action, old_marks, new_marks from grade_audit
              where enrollment_id = v_id order by audit_id) loop
        dbms_output.put_line('Audit  : ' || r.action || ' ' || r.old_marks
                             || ' -> ' || nvl(to_char(r.new_marks), '(none)'));
    end loop;

    rollback;
end;
/
--------------------------------------------------------------------------------
--Task 03:
--Credit limit: add Fall 2025 courses to one student until the trigger stops it.
declare
    v_student students.student_id%type;
    v_credits pls_integer;
begin
    select student_id into v_student from students where email = 'areeba.saleem@student.edu';

    for r in (select course_id, course_code from courses
              where semester = 'Fall 2025' and course_code <> 'CS101'
              order by course_code) loop
        insert into enrollments (enrollment_id, student_id, course_id,
                                 enrollment_date, enrollment_status)
        values (enrollments_seq.nextval, v_student, r.course_id, date '2025-09-05', 'Enrolled');

        select sum(c.credit_hours)
        into   v_credits
        from   enrollments e
        join   courses c on e.course_id = c.course_id
        where  e.student_id = v_student
        and    c.semester = 'Fall 2025';
        dbms_output.put_line('Added ' || rpad(r.course_code, 8) || ' total ' || v_credits);
    end loop;

    dbms_output.put_line('NOT BLOCKED');
    rollback;
exception
    when others then
        dbms_output.put_line(sqlerrm);
        rollback;
end;
/
--------------------------------------------------------------------------------
--Task 04:
--List the triggers. All should be ENABLED.
  select trigger_name, table_name, trigger_type, status
  from user_triggers
  order by table_name, trigger_name;
--------------------------------------------------------------------------------
-- END OF MODULE 12
