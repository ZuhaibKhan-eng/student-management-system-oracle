# Entity relationship diagram

This diagram matches the tables in [02_create_tables.sql](../02_create_tables/02_create_tables.sql).
GitHub draws it from the text below, so update it here whenever a table changes. [SMS_ERD_v3.png](SMS_ERD_v3.png) is a picture of the same diagram.

```mermaid
erDiagram
    DEPARTMENTS ||--o{ PROGRAMS : offers
    DEPARTMENTS ||--o{ TEACHERS : employs
    PROGRAMS ||--o{ COURSES : contains
    TEACHERS |o--o{ COURSES : teaches
    PROGRAMS ||--o{ STUDENTS : admits
    STUDENTS ||--o{ ENROLLMENTS : makes
    COURSES ||--o{ ENROLLMENTS : has
    ENROLLMENTS ||--o| GRADES : receives
    STUDENTS ||--o{ ATTENDANCE : records
    COURSES ||--o{ ATTENDANCE : tracks
    DEPARTMENTS {
        NUMBER dept_id PK
        VARCHAR2 dept_name
        VARCHAR2 dept_code UK
        DATE established
    }
    PROGRAMS {
        NUMBER program_id PK
        NUMBER dept_id FK
        VARCHAR2 program_name
        VARCHAR2 program_code UK
        VARCHAR2 degree_level
        NUMBER duration_years
        NUMBER total_credits
    }
    TEACHERS {
        NUMBER teacher_id PK
        NUMBER dept_id FK
        VARCHAR2 first_name
        VARCHAR2 last_name
        VARCHAR2 email UK
        VARCHAR2 phone
        VARCHAR2 designation
        DATE joining_date
    }
    COURSES {
        NUMBER course_id PK
        NUMBER program_id FK
        NUMBER teacher_id FK
        VARCHAR2 course_name
        VARCHAR2 course_code UK
        NUMBER credit_hours
        VARCHAR2 semester
    }
    STUDENTS {
        NUMBER student_id PK
        NUMBER program_id FK
        VARCHAR2 first_name
        VARCHAR2 last_name
        VARCHAR2 email UK
        VARCHAR2 phone
        VARCHAR2 cnic
        DATE date_of_birth
        VARCHAR2 gender
        DATE admission_date
        NUMBER current_semester
        VARCHAR2 status
    }
    ENROLLMENTS {
        NUMBER enrollment_id PK
        NUMBER student_id FK
        NUMBER course_id FK
        DATE enrollment_date
        VARCHAR2 enrollment_status
    }
    GRADES {
        NUMBER grade_id PK
        NUMBER enrollment_id FK, UK
        NUMBER marks_obtained
        VARCHAR2 grade_letter
        NUMBER grade_points
        VARCHAR2 remarks
        DATE graded_on
    }
    ATTENDANCE {
        NUMBER attendance_id PK
        NUMBER student_id FK
        NUMBER course_id FK
        DATE attendance_date
        VARCHAR2 status
        VARCHAR2 remarks
    }
```

`SMS_ERD_v2.png` is the earlier design sketch. Some of its columns changed when the tables were built.

## Design notes

- A course belongs to one program, and its department is reached through that program.
- A course can have no teacher. Deleting a teacher leaves the course unassigned.
- An enrollment has at most one grade, because `GRADES.enrollment_id` is unique.
- Attendance links to the student and course, not to the enrollment, so the tables alone don't stop attendance being recorded for a student who isn't enrolled. The trigger in [module 12](../12_triggers/12_triggers.sql) does.
- Module 12 also adds `GRADE_AUDIT`, a history table with no foreign keys, so it is not in the diagram.
