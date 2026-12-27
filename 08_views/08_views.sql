--------------------------------------------------------------------------------
-- PROJECT      : Student Management System (SMS) - Oracle SQL
-- MODULE       : 08 - Views
-- DESCRIPTION  : Creates 7 views for common reports and shows how to use them.
-- RUN AFTER    : install.sql (the user needs the CREATE VIEW privilege)
--------------------------------------------------------------------------------
/*
A view is a saved SELECT. It holds no data of its own, so it is always up to date.
Views are used to:
  - reuse a long join without writing it again
  - hide columns that a user should not see, such as cnic
  - control which rows can be changed (WITH CHECK OPTION, WITH READ ONLY)
CREATE OR REPLACE makes this script safe to run again.
*/
--------------------------------------------------------------------------------
--Batch 1: Simple join views
--------------------------------------------------------------------------------
--Task 01:
--Student profile with program and department. Leaves out cnic, phone and date of birth.
  create or replace view vw_student_profile as
  select s.student_id,
         s.first_name || ' ' || s.last_name as student_name,
         s.email, s.current_semester, s.status,
         p.program_code, p.program_name, d.dept_name
  from students s
  join programs p on s.program_id = p.program_id
  join departments d on p.dept_id = d.dept_id;

  select student_name, program_code, dept_name
  from vw_student_profile
  where dept_name = 'Computer Science'
  order by student_name;
--------------------------------------------------------------------------------
--Task 02:
--Course catalog. LEFT JOIN keeps courses that have no teacher.
  create or replace view vw_course_catalog as
  select c.course_id, c.course_code, c.course_name, c.credit_hours, c.semester,
         p.program_code,
         case when t.teacher_id is null then 'Not assigned'
              else t.first_name || ' ' || t.last_name end as teacher_name
  from courses c
  join programs p on c.program_id = p.program_id
  left join teachers t on c.teacher_id = t.teacher_id;

  select course_code, course_name, teacher_name
  from vw_course_catalog
  where semester = 'Fall 2025'
  order by course_code;
--------------------------------------------------------------------------------
--Batch 2: Report views
--------------------------------------------------------------------------------
--Task 01:
--Transcript: one row per graded course.
  create or replace view vw_student_transcript as
  select s.student_id,
         s.first_name || ' ' || s.last_name as student_name,
         c.course_code, c.course_name, c.semester, c.credit_hours,
         g.marks_obtained, g.grade_letter, g.grade_points
  from students s
  join enrollments e on s.student_id = e.student_id
  join courses c on e.course_id = c.course_id
  join grades g on e.enrollment_id = g.enrollment_id
  where e.enrollment_status = 'Completed';

  select course_code, course_name, marks_obtained, grade_letter
  from vw_student_transcript
  where student_name = 'Mariam Idrees'
  order by course_code;
--------------------------------------------------------------------------------
--Task 02:
--CGPA per student, weighted by credit hours. This view is built on another view.
--CGPA = sum(grade_points * credit_hours) / sum(credit_hours)
  create or replace view vw_student_cgpa as
  select student_id, student_name,
         count(*) as courses_graded,
         sum(credit_hours) as graded_credits,
         round(sum(grade_points * credit_hours) / sum(credit_hours), 2) as cgpa
  from vw_student_transcript
  where grade_points is not null      -- W and I grades carry no points
  group by student_id, student_name;

  select * from vw_student_cgpa
  order by cgpa desc, student_name
  fetch first 5 rows only;
--------------------------------------------------------------------------------
--Task 03:
--Attendance percentage per student and course.
--Same rule as Module 06: only 'Present' counts as attended.
  create or replace view vw_attendance_summary as
  select s.student_id,
         s.first_name || ' ' || s.last_name as student_name,
         c.course_code,
         count(*) as total_classes,
         sum(case when a.status = 'Present' then 1 else 0 end) as classes_present,
         round(sum(case when a.status = 'Present' then 1 else 0 end)
               / count(*) * 100, 2) as attendance_percentage
  from attendance a
  join students s on a.student_id = s.student_id
  join courses c on a.course_id = c.course_id
  group by s.student_id, s.first_name, s.last_name, c.course_code;

  select student_name, course_code, attendance_percentage
  from vw_attendance_summary
  where attendance_percentage < 50
  order by student_name;
--------------------------------------------------------------------------------
--Batch 3: Controlling changes through a view
--------------------------------------------------------------------------------
--Task 01:
--Active students only. WITH CHECK OPTION blocks any change through the view
--that would make a row disappear from it.
  create or replace view vw_active_students as
  select student_id, program_id, first_name, last_name, email,
         current_semester, status
  from students
  where status = 'Active'
  with check option constraint chk_vw_active_students;

--This works, because the student stays active. ROLLBACK undoes the test.
  update vw_active_students
  set current_semester = current_semester + 1
  where email = 'areeba.saleem@student.edu';
  rollback;

--This one fails with ORA-01402. Remove the dashes to try it.
--  update vw_active_students set status = 'Graduated'
--  where email = 'areeba.saleem@student.edu';
--------------------------------------------------------------------------------
--Task 02:
--Program summary. WITH READ ONLY blocks every change through the view.
--COUNT(DISTINCT) is needed because joining two child tables repeats rows.
  create or replace view vw_program_summary as
  select p.program_id, p.program_code, p.degree_level,
         count(distinct s.student_id) as student_count,
         count(distinct c.course_id) as course_count
  from programs p
  left join students s on p.program_id = s.program_id
  left join courses c on p.program_id = c.program_id
  group by p.program_id, p.program_code, p.degree_level
  with read only;

  select program_code, student_count, course_count
  from vw_program_summary
  order by student_count desc, program_code;
--------------------------------------------------------------------------------
--Batch 4: Looking up views in the data dictionary
--------------------------------------------------------------------------------
--Task 01:
--List the views in this schema and whether they are read-only.
  select view_name, read_only
  from user_views
  order by view_name;
--------------------------------------------------------------------------------
--Task 02:
--Check that every view is valid.
  select object_name, status
  from user_objects
  where object_type = 'VIEW'
  order by object_name;
--------------------------------------------------------------------------------
-- END OF MODULE 08
