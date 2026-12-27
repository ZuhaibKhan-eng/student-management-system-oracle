--------------------------------------------------------------------------------
-- WARNING: deletes the 8 SMS tables, all their data, their sequences and views.
-- Other objects in the schema are not touched. Run install.sql afterwards.
--------------------------------------------------------------------------------
SET SERVEROUTPUT ON

DECLARE
    PROCEDURE drop_object (p_sql VARCHAR2) IS
    BEGIN
        EXECUTE IMMEDIATE p_sql;
    EXCEPTION
        WHEN OTHERS THEN
            -- -942: table or view does not exist, -2289: sequence does not exist
            IF SQLCODE NOT IN (-942, -2289) THEN
                RAISE;
            END IF;
    END drop_object;
BEGIN
    FOR v IN (
        SELECT column_value AS name
        FROM   TABLE(sys.odcivarchar2list(
                   'VW_PROGRAM_SUMMARY', 'VW_ACTIVE_STUDENTS', 'VW_ATTENDANCE_SUMMARY',
                   'VW_STUDENT_CGPA', 'VW_STUDENT_TRANSCRIPT', 'VW_COURSE_CATALOG',
                   'VW_STUDENT_PROFILE'))
    ) LOOP
        drop_object('DROP VIEW ' || v.name);
    END LOOP;

    -- Child tables first, so no foreign key blocks a drop
    FOR t IN (
        SELECT column_value AS name
        FROM   TABLE(sys.odcivarchar2list(
                   'ATTENDANCE', 'GRADES', 'ENROLLMENTS', 'STUDENTS',
                   'COURSES', 'TEACHERS', 'PROGRAMS', 'DEPARTMENTS'))
    ) LOOP
        drop_object('DROP TABLE ' || t.name || ' CASCADE CONSTRAINTS PURGE');
    END LOOP;

    FOR s IN (
        SELECT column_value AS name
        FROM   TABLE(sys.odcivarchar2list(
                   'ATTENDANCE_SEQ', 'GRADES_SEQ', 'ENROLLMENTS_SEQ', 'STUDENTS_SEQ',
                   'COURSES_SEQ', 'TEACHERS_SEQ', 'PROGRAMS_SEQ', 'DEPT_SEQ'))
    ) LOOP
        drop_object('DROP SEQUENCE ' || s.name);
    END LOOP;

    DBMS_OUTPUT.PUT_LINE('SMS tables, sequences and views removed.');
END;
/
