--------------------------------------------------------------------------------
-- PROJECT      : Student Management System (SMS) - Oracle SQL
-- MODULE       : 07 - Subqueries
-- DESCRIPTION  : Queries inside queries: single-row, multi-row, correlated,
--                inline views and the WITH clause.
-- RUN AFTER    : install.sql
--------------------------------------------------------------------------------
/*
A subquery is a SELECT inside another statement.
  Single-row   : returns one value, used with =, <, >
  Multi-row    : returns a list, used with IN, ANY, ALL
  Correlated   : uses a column of the outer query, so it is evaluated per outer row
  Inline view  : a subquery in the FROM clause
  WITH (CTE)   : a named subquery, which keeps long queries readable
*/
--------------------------------------------------------------------------------
--Batch 1: Single-row subqueries
--------------------------------------------------------------------------------
--Task 01:
--Find the grades that are above the overall average marks.
  select g.enrollment_id, g.marks_obtained
  from grades g
  where g.marks_obtained > (select avg(marks_obtained) from grades)
  order by g.marks_obtained desc;
--------------------------------------------------------------------------------
--Task 02:
--Find the student (or students, if tied) with the highest marks, and the course.
  select s.first_name, s.last_name, c.course_name, g.marks_obtained
  from grades g
  join enrollments e on g.enrollment_id = e.enrollment_id
  join students s on e.student_id = s.student_id
  join courses c on e.course_id = c.course_id
  where g.marks_obtained = (select max(marks_obtained) from grades);
--------------------------------------------------------------------------------
--Task 03:
--Find all teachers in the same department as Ahmed Raza, without listing him.
  select t.first_name, t.last_name, t.designation
  from teachers t
  where t.dept_id = (select dept_id from teachers where email = 'ahmed.raza@sms.edu.pk')
  and t.email <> 'ahmed.raza@sms.edu.pk';
--------------------------------------------------------------------------------
--Batch 2: Multi-row subqueries (IN, NOT IN, ANY, ALL)
--------------------------------------------------------------------------------
--Task 01:
--Find students who have dropped at least one course.
  select first_name, last_name
  from students
  where student_id in (select student_id from enrollments
                       where enrollment_status = 'Dropped')
  order by last_name;
--------------------------------------------------------------------------------
--Task 02:
--Find programs that have no students.
--Careful: NOT IN returns no rows at all if the list contains a NULL.
--It is safe here because students.program_id is NOT NULL.
  select program_code, program_name
  from programs
  where program_id not in (select program_id from students)
  order by program_code;
--------------------------------------------------------------------------------
--Task 03:
--Find departments founded before every engineering department (ALL).
  select dept_name, established
  from departments
  where established < all (select established from departments
                           where dept_name like '%Engineering')
  order by established;
--------------------------------------------------------------------------------
--Task 04:
--Find undergraduate programs that need more credits than at least one other
--undergraduate program (ANY).
  select program_code, total_credits
  from programs
  where degree_level = 'Undergraduate'
  and total_credits > any (select total_credits from programs
                           where degree_level = 'Undergraduate')
  order by total_credits desc;
--------------------------------------------------------------------------------
--Batch 3: Correlated subqueries and EXISTS
--------------------------------------------------------------------------------
--Task 01:
--Find students who scored above the average of their own course.
  select s.first_name, s.last_name, c.course_code, g.marks_obtained
  from grades g
  join enrollments e on g.enrollment_id = e.enrollment_id
  join students s on e.student_id = s.student_id
  join courses c on e.course_id = c.course_id
  where g.marks_obtained > (select avg(g2.marks_obtained)
                            from grades g2
                            join enrollments e2 on g2.enrollment_id = e2.enrollment_id
                            where e2.course_id = e.course_id)
  order by c.course_code, g.marks_obtained desc;
--------------------------------------------------------------------------------
--Task 02:
--Find departments that offer at least one postgraduate program (EXISTS).
  select d.dept_name
  from departments d
  where exists (select 1 from programs p
                where p.dept_id = d.dept_id
                and p.degree_level = 'Postgraduate')
  order by d.dept_name;
--------------------------------------------------------------------------------
--Task 03:
--Find courses that nobody has enrolled in (NOT EXISTS).
--Unlike NOT IN, NOT EXISTS is not affected by NULLs.
  select c.course_code, c.course_name
  from courses c
  where not exists (select 1 from enrollments e
                    where e.course_id = c.course_id)
  order by c.course_code;
--------------------------------------------------------------------------------
--Task 04:
--Show each program with its number of students, using a scalar subquery in SELECT.
--Programs with no students show 0.
  select p.program_code,
         (select count(*) from students s
          where s.program_id = p.program_id) as student_count
  from programs p
  order by student_count desc, p.program_code;
--------------------------------------------------------------------------------
--Batch 4: Inline views and the WITH clause
--------------------------------------------------------------------------------
--Task 01:
--Find the average number of enrollments per course, using an inline view.
--Only courses with at least one enrollment are counted.
  select round(avg(enrollment_count), 2) as avg_enrollments
  from (select course_id, count(*) as enrollment_count
        from enrollments
        group by course_id);
--------------------------------------------------------------------------------
--Task 02:
--Show each student's marks next to the average of the course, using WITH.
  with course_avg as (
    select e.course_id, round(avg(g.marks_obtained), 2) as avg_marks
    from enrollments e
    join grades g on e.enrollment_id = g.enrollment_id
    group by e.course_id
  )
  select s.first_name, s.last_name, c.course_code, g.marks_obtained,
         ca.avg_marks, g.marks_obtained - ca.avg_marks as difference
  from grades g
  join enrollments e on g.enrollment_id = e.enrollment_id
  join students s on e.student_id = s.student_id
  join courses c on e.course_id = c.course_id
  join course_avg ca on e.course_id = ca.course_id
  order by c.course_code, difference desc;
--------------------------------------------------------------------------------
--Task 03 (the important one):
--Find departments with more students than the average department.
--Two CTEs: the second one reads from the first.
  with dept_students as (
    select d.dept_id, d.dept_name, count(s.student_id) as student_count
    from departments d
    left join programs p on d.dept_id = p.dept_id
    left join students s on p.program_id = s.program_id
    group by d.dept_id, d.dept_name
  ),
  overall as (
    select avg(student_count) as avg_count from dept_students
  )
  select ds.dept_name, ds.student_count, round(o.avg_count, 2) as avg_count
  from dept_students ds
  cross join overall o
  where ds.student_count > o.avg_count
  order by ds.student_count desc, ds.dept_name;
--------------------------------------------------------------------------------
-- END OF MODULE 07
