--------------------------------------------------------------------------------
-- PROJECT      : Student Management System (SMS) - Oracle SQL
-- MODULE       : 11 - Stored Procedures, Functions and Packages (PL/SQL)
-- DESCRIPTION  : Puts the main business rules in the database: grading, CGPA,
--                enrolling, dropping, recording grades and printing transcripts.
-- RUN AFTER    : install.sql, then 08_views.sql (uses its views)
--------------------------------------------------------------------------------
/*
Function  : returns one value and can be used inside a query
Procedure : performs an action and is called from a PL/SQL block
Package   : groups related code. The specification is public, the body is hidden.

The procedures here do not COMMIT. The caller decides whether to keep the changes,
so every test below ends with ROLLBACK and leaves the sample data unchanged.

Errors raised by this module:
  -20001 student not found        -20005 already enrolled or completed
  -20002 student not active       -20006 enrollment not found
  -20003 course not found         -20007 course was dropped
  -20004 course in other program  -20008 marks missing or outside 0 to 100
                                  -20009 course already completed
*/
set serveroutput on
--------------------------------------------------------------------------------
--Batch 1: Functions
--------------------------------------------------------------------------------
--Task 01:
--Convert marks to a grade letter. This is the same scale as the sample data.
create or replace function fn_grade_letter (p_marks in number)
return varchar2 deterministic
is
begin
    return case
        when p_marks is null then null
        when p_marks >= 93 then 'A+'
        when p_marks >= 85 then 'A'
        when p_marks >= 80 then 'A-'
        when p_marks >= 75 then 'B+'
        when p_marks >= 70 then 'B'
        when p_marks >= 65 then 'C+'
        when p_marks >= 58 then 'C'
        when p_marks >= 50 then 'D'
        else 'F'
    end;
end fn_grade_letter;
/
show errors
--------------------------------------------------------------------------------
--Task 02:
--Convert marks to grade points.
create or replace function fn_grade_points (p_marks in number)
return number deterministic
is
begin
    return case fn_grade_letter(p_marks)
        when 'A+' then 4.0
        when 'A'  then 4.0
        when 'A-' then 3.7
        when 'B+' then 3.3
        when 'B'  then 3.0
        when 'C+' then 2.3
        when 'C'  then 2.0
        when 'D'  then 1.3
        when 'F'  then 0
    end;
end fn_grade_points;
/
show errors

--Test: every stored grade should match the functions. Expect no rows.
  select grade_id, marks_obtained, grade_letter, grade_points
  from grades
  where grade_letter <> fn_grade_letter(marks_obtained)
  or grade_points <> fn_grade_points(marks_obtained);
--------------------------------------------------------------------------------
--Task 03:
--Return the CGPA of one student, or NULL if nothing is graded yet.
create or replace function fn_student_cgpa (p_student_id in students.student_id%type)
return number
is
    v_cgpa number;
begin
    select cgpa
    into   v_cgpa
    from   vw_student_cgpa
    where  student_id = p_student_id;

    return v_cgpa;
exception
    when no_data_found then
        return null;
end fn_student_cgpa;
/
show errors

--Test: students with no graded course show an empty CGPA.
  select first_name, last_name, fn_student_cgpa(student_id) as cgpa
  from students
  order by cgpa desc nulls last, last_name, first_name;
--------------------------------------------------------------------------------
--Batch 2: Procedures
--------------------------------------------------------------------------------
--Task 01:
--Enroll a student in a course. If the student dropped the course before, the old
--enrollment is opened again, because one row per student and course is allowed.
create or replace procedure enroll_student (
    p_email         in  students.email%type,
    p_course_code   in  courses.course_code%type,
    p_enrollment_id out enrollments.enrollment_id%type
)
is
    v_student          students%rowtype;
    v_course           courses%rowtype;
    v_current_status   enrollments.enrollment_status%type;
begin
    begin
        select * into v_student from students where email = p_email;
    exception
        when no_data_found then
            raise_application_error(-20001, 'Student not found: ' || p_email);
    end;

    if v_student.status <> 'Active' then
        raise_application_error(-20002, 'Student is not active: ' || v_student.status);
    end if;

    begin
        select * into v_course from courses where course_code = p_course_code;
    exception
        when no_data_found then
            raise_application_error(-20003, 'Course not found: ' || p_course_code);
    end;

    if v_course.program_id <> v_student.program_id then
        raise_application_error(-20004, p_course_code || ' is not part of the student''s program');
    end if;

    begin
        insert into enrollments (enrollment_id, student_id, course_id,
                                 enrollment_date, enrollment_status)
        values (enrollments_seq.nextval, v_student.student_id, v_course.course_id,
                trunc(sysdate), 'Enrolled')
        returning enrollment_id into p_enrollment_id;
    exception
        when dup_val_on_index then
            select enrollment_id, enrollment_status
            into   p_enrollment_id, v_current_status
            from   enrollments
            where  student_id = v_student.student_id
            and    course_id  = v_course.course_id
            for update;

            if v_current_status <> 'Dropped' then
                raise_application_error(-20005,
                    'Student already has this course with status ' || v_current_status);
            end if;

            update enrollments
            set    enrollment_status = 'Enrolled',
                   enrollment_date   = trunc(sysdate)
            where  enrollment_id = p_enrollment_id;
    end;
end enroll_student;
/
show errors
--------------------------------------------------------------------------------
--Task 02:
--Drop a course. A completed course cannot be dropped.
create or replace procedure drop_course (
    p_enrollment_id in enrollments.enrollment_id%type
)
is
    v_status enrollments.enrollment_status%type;
begin
    select enrollment_status
    into   v_status
    from   enrollments
    where  enrollment_id = p_enrollment_id
    for update;

    if v_status = 'Completed' then
        raise_application_error(-20009, 'A completed course cannot be dropped');
    end if;

    update enrollments
    set    enrollment_status = 'Dropped'
    where  enrollment_id = p_enrollment_id;
exception
    when no_data_found then
        raise_application_error(-20006, 'Enrollment not found: ' || p_enrollment_id);
end drop_course;
/
show errors
--------------------------------------------------------------------------------
--Task 03:
--Record the final marks and complete the course. Running it again corrects the
--marks. The letter and points are always calculated, never typed in.
create or replace procedure record_grade (
    p_enrollment_id in enrollments.enrollment_id%type,
    p_marks         in grades.marks_obtained%type,
    p_remarks       in grades.remarks%type default null
)
is
    v_status enrollments.enrollment_status%type;
begin
    if p_marks is null or p_marks not between 0 and 100 then
        raise_application_error(-20008, 'Marks must be between 0 and 100');
    end if;

    select enrollment_status
    into   v_status
    from   enrollments
    where  enrollment_id = p_enrollment_id
    for update;

    if v_status = 'Dropped' then
        raise_application_error(-20007, 'Cannot grade a dropped course');
    end if;

    update grades
    set    marks_obtained = p_marks,
           grade_letter   = fn_grade_letter(p_marks),
           grade_points   = fn_grade_points(p_marks),
           remarks        = p_remarks,
           graded_on      = trunc(sysdate)
    where  enrollment_id = p_enrollment_id;

    if sql%rowcount = 0 then
        insert into grades (grade_id, enrollment_id, marks_obtained, grade_letter,
                            grade_points, remarks, graded_on)
        values (grades_seq.nextval, p_enrollment_id, p_marks, fn_grade_letter(p_marks),
                fn_grade_points(p_marks), p_remarks, trunc(sysdate));
    end if;

    update enrollments
    set    enrollment_status = 'Completed'
    where  enrollment_id = p_enrollment_id;
exception
    when no_data_found then
        raise_application_error(-20006, 'Enrollment not found: ' || p_enrollment_id);
end record_grade;
/
show errors
--------------------------------------------------------------------------------
--Batch 3: Testing the procedures
--------------------------------------------------------------------------------
--Task 01:
--Follow one student through the whole process: drop, enroll again, get a grade.
declare
    v_id      enrollments.enrollment_id%type;
    v_status  enrollments.enrollment_status%type;
    v_letter  grades.grade_letter%type;
begin
    select e.enrollment_id
    into   v_id
    from   enrollments e
    join   students s on e.student_id = s.student_id
    join   courses c on e.course_id = c.course_id
    where  s.email = 'areeba.saleem@student.edu'
    and    c.course_code = 'CS102';

    drop_course(v_id);
    select enrollment_status into v_status from enrollments where enrollment_id = v_id;
    dbms_output.put_line('After drop_course    : ' || v_status);

    enroll_student('areeba.saleem@student.edu', 'CS102', v_id);
    select enrollment_status into v_status from enrollments where enrollment_id = v_id;
    dbms_output.put_line('After enroll_student : ' || v_status);

    record_grade(v_id, 81);
    select e.enrollment_status, g.grade_letter
    into   v_status, v_letter
    from   enrollments e
    join   grades g on e.enrollment_id = g.enrollment_id
    where  e.enrollment_id = v_id;
    dbms_output.put_line('After record_grade   : ' || v_status || ', grade ' || v_letter);

    rollback;
end;
/
--------------------------------------------------------------------------------
--Task 02:
--Check that the rules are enforced. Each line should show an ORA-20xxx message.
declare
    v_id        enrollments.enrollment_id%type;
    v_dropped   enrollments.enrollment_id%type;
    v_completed enrollments.enrollment_id%type;

    procedure try_enroll (p_email varchar2, p_course varchar2) is
    begin
        enroll_student(p_email, p_course, v_id);
        dbms_output.put_line('NOT BLOCKED: ' || p_email || ' in ' || p_course);
    exception
        when others then dbms_output.put_line(sqlerrm);
    end;

    procedure try_grade (p_id number, p_marks number) is
    begin
        record_grade(p_id, p_marks);
        dbms_output.put_line('NOT BLOCKED: marks ' || p_marks);
    exception
        when others then dbms_output.put_line(sqlerrm);
    end;

    procedure try_drop (p_id number) is
    begin
        drop_course(p_id);
        dbms_output.put_line('NOT BLOCKED: drop ' || p_id);
    exception
        when others then dbms_output.put_line(sqlerrm);
    end;
begin
    select min(case when enrollment_status = 'Dropped'   then enrollment_id end),
           min(case when enrollment_status = 'Completed' then enrollment_id end)
    into   v_dropped, v_completed
    from   enrollments;

    try_enroll('nobody@student.edu', 'CS101');
    try_enroll('areeba.saleem@student.edu', 'XX999');
    try_enroll('areeba.saleem@student.edu', 'BBA101');
    try_enroll('areeba.saleem@student.edu', 'CS101');

    update students set status = 'On Leave' where email = 'talha.nawaz@student.edu';
    try_enroll('talha.nawaz@student.edu', 'CS102');

    try_grade(v_dropped, 70);
    try_grade(v_completed, 101);
    try_grade(-1, 70);
    try_drop(v_completed);

    rollback;
end;
/
--------------------------------------------------------------------------------
--Batch 4: Package
--------------------------------------------------------------------------------
--Task 01:
--Reports in one package: a printed transcript (explicit cursor) and a result set
--that an application can read (SYS_REFCURSOR).
create or replace package sms_report_pkg as
    procedure print_transcript (p_email in students.email%type);

    function course_results (p_course_code in courses.course_code%type)
    return sys_refcursor;
end sms_report_pkg;
/
show errors

create or replace package body sms_report_pkg as

    -- Private: only code inside this package can call it
    procedure print_line is
    begin
        dbms_output.put_line(rpad('-', 66, '-'));
    end print_line;

    procedure print_transcript (p_email in students.email%type) is
        v_profile vw_student_profile%rowtype;
        v_rows    pls_integer := 0;

        cursor c_courses (cp_student_id number) is
            select course_code, course_name, credit_hours, marks_obtained, grade_letter
            from   vw_student_transcript
            where  student_id = cp_student_id
            order by course_code;
    begin
        begin
            select * into v_profile from vw_student_profile where email = p_email;
        exception
            when no_data_found then
                raise_application_error(-20001, 'Student not found: ' || p_email);
        end;

        print_line;
        dbms_output.put_line('Student : ' || v_profile.student_name);
        dbms_output.put_line('Program : ' || v_profile.program_name);
        print_line;
        dbms_output.put_line(rpad('Code', 10) || rpad('Course', 34)
                             || lpad('Credits', 8) || lpad('Marks', 7) || lpad('Grade', 7));

        for r in c_courses(v_profile.student_id) loop
            v_rows := v_rows + 1;
            dbms_output.put_line(rpad(r.course_code, 10) || rpad(r.course_name, 34)
                                 || lpad(r.credit_hours, 8) || lpad(r.marks_obtained, 7)
                                 || lpad(r.grade_letter, 7));
        end loop;

        if v_rows = 0 then
            dbms_output.put_line('No graded courses yet.');
        end if;

        print_line;
        dbms_output.put_line('CGPA    : '
            || nvl(to_char(fn_student_cgpa(v_profile.student_id), 'FM0.00'), 'n/a'));
        print_line;
    end print_transcript;

    function course_results (p_course_code in courses.course_code%type)
    return sys_refcursor
    is
        v_result sys_refcursor;
    begin
        open v_result for
            select student_name, marks_obtained, grade_letter
            from   vw_student_transcript
            where  course_code = p_course_code
            order by marks_obtained desc, student_name;

        return v_result;
    end course_results;

end sms_report_pkg;
/
show errors
--------------------------------------------------------------------------------
--Task 02:
--Print the transcript of a student with two courses, and one with no grades.
begin
    sms_report_pkg.print_transcript('hamid.nawab@student.edu');
    sms_report_pkg.print_transcript('zeeshan.khalil@student.edu');
end;
/
--------------------------------------------------------------------------------
--Task 03:
--Read the result set returned by the package.
declare
    v_result sys_refcursor;
    v_name   varchar2(101);
    v_marks  grades.marks_obtained%type;
    v_letter grades.grade_letter%type;
begin
    v_result := sms_report_pkg.course_results('CS101');
    loop
        fetch v_result into v_name, v_marks, v_letter;
        exit when v_result%notfound;
        dbms_output.put_line(rpad(v_name, 20) || lpad(v_marks, 5) || lpad(v_letter, 5));
    end loop;
    close v_result;
end;
/
--------------------------------------------------------------------------------
--Task 04:
--Check that everything in this module compiled. Every status should be VALID.
  select object_name, object_type, status
  from user_objects
  where object_type in ('FUNCTION','PROCEDURE','PACKAGE','PACKAGE BODY')
  order by object_type, object_name;
--------------------------------------------------------------------------------
-- END OF MODULE 11
