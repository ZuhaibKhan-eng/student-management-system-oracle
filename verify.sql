--------------------------------------------------------------------------------
-- Checks the sample data. Read-only, so it is safe to run at any time.
--------------------------------------------------------------------------------

-- Row counts per table
SELECT 'DEPARTMENTS' AS table_name, COUNT(*) AS row_count FROM departments
UNION ALL SELECT 'PROGRAMS',    COUNT(*) FROM programs
UNION ALL SELECT 'TEACHERS',    COUNT(*) FROM teachers
UNION ALL SELECT 'COURSES',     COUNT(*) FROM courses
UNION ALL SELECT 'STUDENTS',    COUNT(*) FROM students
UNION ALL SELECT 'ENROLLMENTS', COUNT(*) FROM enrollments
UNION ALL SELECT 'GRADES',      COUNT(*) FROM grades
UNION ALL SELECT 'ATTENDANCE',  COUNT(*) FROM attendance;

-- Rules that the table constraints cannot enforce. Every count should be 0.
SELECT 'Enrolled outside own program' AS check_name, COUNT(*) AS problems
FROM   enrollments e
JOIN   students s ON e.student_id = s.student_id
JOIN   courses  c ON e.course_id  = c.course_id
WHERE  s.program_id <> c.program_id
UNION ALL
SELECT 'Grade on an unfinished course', COUNT(*)
FROM   grades g
JOIN   enrollments e ON g.enrollment_id = e.enrollment_id
WHERE  e.enrollment_status <> 'Completed'
UNION ALL
SELECT 'Completed course with no grade', COUNT(*)
FROM   enrollments e
LEFT JOIN grades g ON e.enrollment_id = g.enrollment_id
WHERE  e.enrollment_status = 'Completed'
AND    g.grade_id IS NULL
UNION ALL
SELECT 'Graded before enrolling', COUNT(*)
FROM   grades g
JOIN   enrollments e ON g.enrollment_id = e.enrollment_id
WHERE  g.graded_on < e.enrollment_date
UNION ALL
SELECT 'Attendance without enrollment', COUNT(*)
FROM   attendance a
LEFT JOIN enrollments e
       ON  a.student_id = e.student_id
       AND a.course_id  = e.course_id
WHERE  e.enrollment_id IS NULL
UNION ALL
SELECT 'Semester beyond program length', COUNT(*)
FROM   students s
JOIN   programs p ON s.program_id = p.program_id
WHERE  s.current_semester > p.duration_years * 2;
