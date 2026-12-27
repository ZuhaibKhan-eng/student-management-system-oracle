--------------------------------------------------------------------------------
-- WARNING: deletes the 8 SMS tables, all their data, and their sequences.
-- Other objects in the schema are not touched. Run install.sql afterwards.
--------------------------------------------------------------------------------
SET SERVEROUTPUT ON

DECLARE
    PROCEDURE drop_object (p_sql VARCHAR2) IS
    BEGIN
        EXECUTE IMMEDIATE p_sql;
    EXCEPTION
        WHEN OTHERS THEN
            -- -942: table does not exist, -2289: sequence does not exist
            IF SQLCODE NOT IN (-942, -2289) THEN
                RAISE;
            END IF;
    END drop_object;
BEGIN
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

    DBMS_OUTPUT.PUT_LINE('SMS tables and sequences removed.');
END;
/
