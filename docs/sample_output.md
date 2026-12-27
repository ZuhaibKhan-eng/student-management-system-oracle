# Sample output

Real results from running [run_modules.sql](../run_modules.sql) on Oracle Database 21c XE with the sample data. `...` marks a table that has been shortened.

## Dean's list

Module 13, report 01: students with a CGPA of 3.5 or higher.

```text
  POSITION STUDENT_NAME       PROGRAM_CODE       CGPA
---------- ------------------ ------------ ----------
         1 Abdullah Sarwar    MSECO                 4
         1 Anum Bashir        BSSE                  4
         1 Areeba Saleem      BSCS                  4
         1 Asad Rafiq         MSMATH                4
         1 Hafsa Tanveer      BSDS                  4
         1 Haris Junejo       MSCS                  4
         1 Hira Sultan        BSMATH                4
         1 Mehak Fatima       BSCS                  4
         1 Salman Tahir       BARCH                 4
         1 Shayan Qadir       BBA                   4
         2 Burhan Liaqat      MSECO               3.7
         2 Iqra Naveed        BBA                 3.7
         2 Komal Yasir        MSCS                3.7
         3 Hamid Nawab        BAENG              3.65
```

## Course results

Module 13, report 04.

```text
COURSE_CODE  COURSE_NAME                            GRADED  AVG_MARKS    HIGHEST  PASS_RATE
------------ ---------------------------------- ---------- ---------- ---------- ----------
ENG101       British Literature                          2         86         92        100
ARCH101      Architectural Design Studio I               2         85         96        100
DS101        Big Data Analytics                          1         85         85        100
MATH101      Calculus I                                  2       84.5         90        100
PHY101       Classical Mechanics                         2         82         93        100
BBA101       Principles of Management                    4       79.5         94        100
CS201        Data Structures and Algorithms              3      79.33         86        100
ECO201       Macroeconomics                              3      78.33         89        100
...
```

## Students per department and program

Module 13, report 07, using `ROLLUP` for the totals.

```text
DEPARTMENT                     PROGRAM      STUDENT_COUNT
------------------------------ ------------ -------------
Architecture                   BARCH                    2
Architecture                   Total                    2
Artificial Intelligence        BSAI                     2
Artificial Intelligence        Total                    2
Business Administration        BBA                      4
Business Administration        Total                    4
Computer Science               BSCS                     5
Computer Science               MSCS                     3
Computer Science               Total                    8
Data Science                   BSDS                     1
Data Science                   MSDS                     1
Data Science                   Total                    2
Economics                      MSECO                    3
Economics                      Total                    3
English Literature             BAENG                    2
English Literature             Total                    2
Environmental Science          BSES                     2
Environmental Science          Total                    2
Mathematics                    BSMATH                   2
Mathematics                    MSMATH                   3
Mathematics                    Total                    5
Physics                        BSPHY                    2
Physics                        Total                    2
Software Engineering           BSSE                     4
Software Engineering           Total                    4
Telecommunication Engineering  BSTE                     1
Telecommunication Engineering  MSTE                     1
Telecommunication Engineering  Total                    2
ALL DEPARTMENTS                                        38
```

## Enrollment status per semester

Module 13, report 08, using `PIVOT`.

```text
SEMESTER               ENROLLED  COMPLETED    DROPPED
-------------------- ---------- ---------- ----------
Fall 2025                     0         28          2
Spring 2026                  12          9          2
```

## Grade distribution

Module 13, report 09.

```text
GRADE     GRADES    PERCENT CHART
----- ---------- ---------- ------------
A+             4      10.81 ****
A              8      21.62 ********
A-             4      10.81 ****
B+             4      10.81 ****
B              5      13.51 *****
C+             4      10.81 ****
C              5      13.51 *****
D              2       5.41 **
F              1        2.7 *
```

## Top 2 students of each course

Module 10, batch 1 task 03, using `DENSE_RANK`.

```text
COURSE_CODE  STUDENT_NAME       MARKS_OBTAINED COURSE_RANK
------------ ------------------ -------------- -----------
AI101        Ibrahim Ansari                 59           1
ARCH101      Salman Tahir                   96           1
ARCH101      Kiran Aftab                    74           2
BBA101       Shayan Qadir                   94           1
BBA101       Iqra Naveed                    84           2
CS101        Mehak Fatima                   91           1
CS101        Areeba Saleem                  88           2
CS201        Haris Junejo                   86           1
CS201        Komal Yasir                    82           2
DS101        Hafsa Tanveer                  85           1
...
```

## Printed transcript

Module 11: `sms_report_pkg.print_transcript`.

```text
------------------------------------------------------------------
Student : Hamid Nawab
Program : BA English Literature
------------------------------------------------------------------
Code      Course                             Credits  Marks  Grade
ENG101    British Literature                       3     92      A
ENG102    American Literature                      3     77     B+
------------------------------------------------------------------
CGPA    : 3.65
------------------------------------------------------------------
```

## Business rules enforced by the procedures

Module 11, batch 3 task 02. Each call breaks a rule on purpose.

```text
ORA-20001: Student not found: nobody@student.edu
ORA-20003: Course not found: XX999
ORA-20004: BBA101 is not part of the student's program
ORA-20005: Student already has this course with status Completed
ORA-20002: Student is not active: On Leave
ORA-20007: Cannot grade a dropped course
ORA-20008: Marks must be between 0 and 100
ORA-20006: Enrollment not found: -1
ORA-20009: A completed course cannot be dropped
```

## Grade change recorded by triggers

Module 12, batch 2 task 02. Only the marks were changed, and the triggers did the rest.

```text
Grade  : 94 A+ 4
Audit  : UPDATE 76 -> 94
Audit  : DELETE 94 -> (none)
```

## Execution plan using an index

Module 09, batch 3 task 04: a last-name search in any letter case.

```text
-----------------------------------------------------------------------
| Id  | Operation                           | Name                    |
-----------------------------------------------------------------------
|   0 | SELECT STATEMENT                    |                         |
|   1 |  TABLE ACCESS BY INDEX ROWID BATCHED| STUDENTS                |
|   2 |   INDEX RANGE SCAN                  | IDX_STUDENTS_UPPER_LAST |
-----------------------------------------------------------------------
```
