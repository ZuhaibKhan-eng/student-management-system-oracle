--------------------------------------------------------------------------------
-- PROJECT      : Student Management System (SMS) - Oracle SQL
-- MODULE       : 10 - Window Functions
-- DESCRIPTION  : Ranking, comparing rows, running totals and shares of a total.
-- RUN AFTER    : install.sql, then 08_views.sql (uses its views)
--------------------------------------------------------------------------------
/*
A window function calculates over a set of related rows but keeps every row.
GROUP BY would collapse them into one.
  function(...) OVER (PARTITION BY ... ORDER BY ... ROWS ...)
  PARTITION BY : restarts the calculation for each group
  ORDER BY     : the order of the rows inside the group
  ROWS         : which rows around the current one to include
Window functions run after WHERE, so filter on their result in an outer query.
*/
--------------------------------------------------------------------------------
--Batch 1: Ranking
--------------------------------------------------------------------------------
--Task 01:
--Compare the three ranking functions on CGPA.
--ROW_NUMBER never repeats, RANK leaves gaps after a tie, DENSE_RANK does not.
  select student_name, cgpa,
         row_number() over (order by cgpa desc, student_name) as row_num,
         rank()       over (order by cgpa desc) as rank_num,
         dense_rank() over (order by cgpa desc) as dense_num
  from vw_student_cgpa
  order by row_num;
--------------------------------------------------------------------------------
--Task 02:
--Rank the students inside each course.
  select course_code, student_name, marks_obtained,
         rank() over (partition by course_code order by marks_obtained desc) as course_rank
  from vw_student_transcript
  order by course_code, course_rank, student_name;
--------------------------------------------------------------------------------
--Task 03 (the important one):
--Show the top 2 students of every course. This is the classic "top N per group".
  select course_code, student_name, marks_obtained, course_rank
  from (select course_code, student_name, marks_obtained,
               dense_rank() over (partition by course_code
                                  order by marks_obtained desc) as course_rank
        from vw_student_transcript)
  where course_rank <= 2
  order by course_code, course_rank, student_name;
--------------------------------------------------------------------------------
--Task 04:
--Split the graded students into 4 equal groups by CGPA (1 = top quarter).
  select student_name, cgpa,
         ntile(4) over (order by cgpa desc, student_name) as quarter
  from vw_student_cgpa
  order by quarter, cgpa desc, student_name;
--------------------------------------------------------------------------------
--Batch 2: Aggregates as window functions
--------------------------------------------------------------------------------
--Task 01:
--Show each mark next to its course average. Compare with Module 07, Batch 4,
--Task 02, which needed a WITH clause and an extra join for the same result.
  select course_code, student_name, marks_obtained,
         round(avg(marks_obtained) over (partition by course_code), 2) as course_avg,
         marks_obtained
           - round(avg(marks_obtained) over (partition by course_code), 2) as difference
  from vw_student_transcript
  order by course_code, difference desc;
--------------------------------------------------------------------------------
--Task 02:
--Show each department's share of all students.
  select dept_name, count(*) as student_count,
         round(ratio_to_report(count(*)) over () * 100, 2) as percent_of_total
  from vw_student_profile
  group by dept_name
  order by student_count desc, dept_name;
--------------------------------------------------------------------------------
--Task 03:
--Running total of teachers hired, year by year.
  select hire_year, hired,
         sum(hired) over (order by hire_year
                          rows between unbounded preceding and current row) as total_so_far
  from (select extract(year from joining_date) as hire_year, count(*) as hired
        from teachers
        group by extract(year from joining_date))
  order by hire_year;
--------------------------------------------------------------------------------
--Batch 3: Comparing rows (LAG, LEAD, FIRST_VALUE, LAST_VALUE)
--------------------------------------------------------------------------------
--Task 01:
--For each student and course, show the previous class status next to this one.
  select s.first_name || ' ' || s.last_name as student_name,
         c.course_code, a.attendance_date, a.status,
         lag(a.status) over (partition by a.student_id, a.course_id
                             order by a.attendance_date) as previous_status
  from attendance a
  join students s on a.student_id = s.student_id
  join courses c on a.course_id = c.course_id
  order by student_name, c.course_code, a.attendance_date;
--------------------------------------------------------------------------------
--Task 02:
--How many days passed between one department being founded and the next?
  select dept_name, established,
         lead(established) over (order by established, dept_name) as next_founded,
         lead(established) over (order by established, dept_name) - established as days_until_next
  from departments
  order by established, dept_name;
--------------------------------------------------------------------------------
--Task 03:
--Show the best and worst mark of the course on every row.
--LAST_VALUE needs the ROWS clause: by default the window ends at the current row.
  select course_code, student_name, marks_obtained,
         first_value(marks_obtained) over (partition by course_code
                                           order by marks_obtained desc) as best_mark,
         last_value(marks_obtained) over (partition by course_code
                                          order by marks_obtained desc
                                          rows between unbounded preceding
                                               and unbounded following) as worst_mark
  from vw_student_transcript
  order by course_code, marks_obtained desc, student_name;
--------------------------------------------------------------------------------
--Batch 4: Putting it together
--------------------------------------------------------------------------------
--Task 01:
--Find students who missed two classes in a row in the same course.
--'Late' and 'Excused' do not count as missed.
  select distinct student_name, course_code
  from (select s.first_name || ' ' || s.last_name as student_name,
               c.course_code, a.status,
               lag(a.status) over (partition by a.student_id, a.course_id
                                   order by a.attendance_date) as previous_status
        from attendance a
        join students s on a.student_id = s.student_id
        join courses c on a.course_id = c.course_id)
  where status = 'Absent' and previous_status = 'Absent'
  order by student_name;
--------------------------------------------------------------------------------
--Task 02:
--Merit list: CGPA rank inside each department, with the gap to the top student.
  select p.dept_name, g.student_name, g.cgpa,
         dense_rank() over (partition by p.dept_name order by g.cgpa desc) as dept_rank,
         max(g.cgpa) over (partition by p.dept_name) - g.cgpa as gap_to_top
  from vw_student_cgpa g
  join vw_student_profile p on g.student_id = p.student_id
  order by p.dept_name, dept_rank, g.student_name;
--------------------------------------------------------------------------------
-- END OF MODULE 10
