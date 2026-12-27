--------------------------------------------------------------------------------
-- PROJECT      : Student Management System (SMS) - Oracle SQL
-- MODULE       : 13 - Reports
-- DESCRIPTION  : Ten reports a university office would ask for. They bring together
--                joins, aggregates, views and window functions, and add ROLLUP,
--                PIVOT and LISTAGG.
-- RUN AFTER    : install.sql, then 08_views.sql (uses its views)
--------------------------------------------------------------------------------
--Batch 1: Student reports
--------------------------------------------------------------------------------
--Report 01: Dean's list
--Students with a CGPA of 3.5 or higher.
  select dense_rank() over (order by g.cgpa desc) as position,
         g.student_name, p.program_code, g.cgpa
  from vw_student_cgpa g
  join vw_student_profile p on g.student_id = p.student_id
  where g.cgpa >= 3.5
  order by position, g.student_name;
--------------------------------------------------------------------------------
--Report 02: Students who need support
--CGPA below 2.0, or attendance below 50% across all courses.
  with overall_attendance as (
    select student_id,
           round(sum(classes_present) / sum(total_classes) * 100, 2) as attendance_pct
    from vw_attendance_summary
    group by student_id
  )
  select p.student_name, p.program_code, g.cgpa, a.attendance_pct,
         case when g.cgpa < 2 and a.attendance_pct < 50 then 'Grades and attendance'
              when g.cgpa < 2 then 'Grades'
              else 'Attendance' end as reason
  from vw_student_profile p
  left join vw_student_cgpa g on p.student_id = g.student_id
  left join overall_attendance a on p.student_id = a.student_id
  where g.cgpa < 2 or a.attendance_pct < 50
  order by reason, p.student_name;
--------------------------------------------------------------------------------
--Report 03: Progress towards the degree
--Credits earned so far. A course graded F earns none.
  select p.student_name, p.program_code, pr.total_credits as credits_required,
         nvl(sum(case when t.grade_points > 0 then t.credit_hours end), 0) as credits_earned
  from vw_student_profile p
  join programs pr on p.program_code = pr.program_code
  left join vw_student_transcript t on p.student_id = t.student_id
  group by p.student_id, p.student_name, p.program_code, pr.total_credits
  order by credits_earned desc, p.student_name;
--------------------------------------------------------------------------------
--Batch 2: Course and teacher reports
--------------------------------------------------------------------------------
--Report 04: Course results
--Average, highest mark and pass rate for every course with grades. F is a fail.
  select course_code, course_name, count(*) as graded,
         round(avg(marks_obtained), 2) as avg_marks,
         max(marks_obtained) as highest,
         round(sum(case when grade_letter <> 'F' then 1 else 0 end)
               / count(*) * 100, 2) as pass_rate
  from vw_student_transcript
  group by course_code, course_name
  order by avg_marks desc, course_code;
--------------------------------------------------------------------------------
--Report 05: Teacher workload
--Courses, credit hours and current students. LISTAGG joins the codes in one cell.
  with course_load as (
    select c.course_id, c.teacher_id, c.course_code, c.credit_hours,
           count(e.enrollment_id) as students
    from courses c
    left join enrollments e on c.course_id = e.course_id
                           and e.enrollment_status <> 'Dropped'
    group by c.course_id, c.teacher_id, c.course_code, c.credit_hours
  )
  select t.first_name || ' ' || t.last_name as teacher_name, t.designation,
         count(cl.course_id) as courses,
         nvl(sum(cl.credit_hours), 0) as credit_hours,
         nvl(sum(cl.students), 0) as student_seats,
         listagg(cl.course_code, ', ') within group (order by cl.course_code) as course_codes
  from teachers t
  left join course_load cl on t.teacher_id = cl.teacher_id
  group by t.teacher_id, t.first_name, t.last_name, t.designation
  order by credit_hours desc, student_seats desc, teacher_name;
--------------------------------------------------------------------------------
--Report 06: Courses with no enrollments
  select course_code, course_name, semester, teacher_name
  from vw_course_catalog cc
  where not exists (select 1 from enrollments e where e.course_id = cc.course_id)
  order by course_code;
--------------------------------------------------------------------------------
--Batch 3: University reports
--------------------------------------------------------------------------------
--Report 07: Students per department and program, with totals
--ROLLUP adds a subtotal for each department and a grand total.
  select case when grouping(dept_name) = 1 then 'ALL DEPARTMENTS'
              else dept_name end as department,
         case when grouping(dept_name) = 1 then null
              when grouping(program_code) = 1 then 'Total'
              else program_code end as program,
         count(*) as student_count
  from vw_student_profile
  group by rollup (dept_name, program_code)
  order by grouping(dept_name), dept_name, grouping(program_code), program_code;
--------------------------------------------------------------------------------
--Report 08: Enrollment status per semester
--PIVOT turns the status values into columns.
  select *
  from (select c.semester, e.enrollment_status
        from enrollments e
        join courses c on e.course_id = c.course_id)
  pivot (count(*) for enrollment_status in ('Enrolled' as enrolled,
                                            'Completed' as completed,
                                            'Dropped' as dropped))
  order by semester;
--------------------------------------------------------------------------------
--Report 09: Grade distribution
  select grade_letter, count(*) as grades,
         round(ratio_to_report(count(*)) over () * 100, 2) as percent,
         rpad('*', count(*), '*') as chart
  from grades
  group by grade_letter
  order by max(grade_points) desc, max(marks_obtained) desc;
--------------------------------------------------------------------------------
--Report 10: Attendance by class date
  select attendance_date,
         count(case when status = 'Present' then 1 end) as present,
         count(case when status = 'Late'    then 1 end) as late,
         count(case when status = 'Absent'  then 1 end) as absent,
         count(case when status = 'Excused' then 1 end) as excused,
         round(count(case when status = 'Present' then 1 end)
               / count(*) * 100, 2) as present_pct
  from attendance
  group by attendance_date
  order by attendance_date;
--------------------------------------------------------------------------------
-- END OF MODULE 13
