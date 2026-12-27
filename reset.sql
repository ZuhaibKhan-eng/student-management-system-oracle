--------------------------------------------------------------------------------
-- WARNING: deletes everything the project creates: the SMS tables, all their data,
-- and their sequences, views, triggers, procedures, functions and package.
-- Other objects in the schema are not touched. Run install.sql afterwards.
--------------------------------------------------------------------------------
SET SERVEROUTPUT ON

DECLARE
    PROCEDURE drop_object (p_sql VARCHAR2) IS
    BEGIN
        EXECUTE IMMEDIATE p_sql;
    EXCEPTION
        WHEN OTHERS THEN
            -- -942: no such table or view, -2289: no such sequence,
            -- -4043: no such procedure, function or package
            IF SQLCODE NOT IN (-942, -2289, -4043) THEN
                RAISE;
            END IF;
    END drop_object;
BEGIN
    drop_object('DROP PACKAGE sms_report_pkg');
    drop_object('DROP PROCEDURE enroll_student');
    drop_object('DROP PROCEDURE drop_course');
    drop_object('DROP PROCEDURE record_grade');

    FOR v IN (
        SELECT column_value AS name
        FROM   TABLE(sys.odcivarchar2list(
                   'VW_PROGRAM_SUMMARY', 'VW_ACTIVE_STUDENTS', 'VW_ATTENDANCE_SUMMARY',
                   'VW_STUDENT_CGPA', 'VW_STUDENT_TRANSCRIPT', 'VW_COURSE_CATALOG',
                   'VW_STUDENT_PROFILE'))
    ) LOOP
        drop_object('DROP VIEW ' || v.name);
    END LOOP;

    -- Child tables first, so no foreign key blocks a drop. Triggers go with their table
    FOR t IN (
        SELECT column_value AS name
        FROM   TABLE(sys.odcivarchar2list(
                   'GRADE_AUDIT', 'ATTENDANCE', 'GRADES', 'ENROLLMENTS', 'STUDENTS',
                   'COURSES', 'TEACHERS', 'PROGRAMS', 'DEPARTMENTS'))
    ) LOOP
        drop_object('DROP TABLE ' || t.name || ' CASCADE CONSTRAINTS PURGE');
    END LOOP;

    FOR s IN (
        SELECT column_value AS name
        FROM   TABLE(sys.odcivarchar2list(
                   'GRADE_AUDIT_SEQ', 'ATTENDANCE_SEQ', 'GRADES_SEQ', 'ENROLLMENTS_SEQ', 'STUDENTS_SEQ',
                   'COURSES_SEQ', 'TEACHERS_SEQ', 'PROGRAMS_SEQ', 'DEPT_SEQ'))
    ) LOOP
        drop_object('DROP SEQUENCE ' || s.name);
    END LOOP;

    drop_object('DROP FUNCTION fn_student_cgpa');
    drop_object('DROP FUNCTION fn_grade_points');
    drop_object('DROP FUNCTION fn_grade_letter');

    DBMS_OUTPUT.PUT_LINE('All SMS objects removed.');
END;
/
