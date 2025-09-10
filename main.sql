-- Drop table if exists (for re-run testing)
DROP TABLE IF EXISTS StudentEnrollments;

-- Step 1: Create Table with Unique Constraint (student_name + course_id)
CREATE TABLE StudentEnrollments (
    enrollment_id INT PRIMARY KEY,
    student_name VARCHAR(100) NOT NULL,
    course_id VARCHAR(10) NOT NULL,
    enrollment_date DATE,
    CONSTRAINT unique_student_course UNIQUE(student_name, course_id)
);

---------------------------------------------------------
-- Part A: Prevent Duplicate Enrollments Using Locking
---------------------------------------------------------
-- First user insert (works fine)
START TRANSACTION;
INSERT INTO StudentEnrollments (enrollment_id, student_name, course_id, enrollment_date)
VALUES (1, 'Ashish', 'CSE101', '2024-07-01');
COMMIT;

-- Second user tries same student + same course → ERROR (unique constraint violation)
START TRANSACTION;
INSERT INTO StudentEnrollments (enrollment_id, student_name, course_id, enrollment_date)
VALUES (2, 'Ashish', 'CSE101', '2024-07-01');
-- This will fail due to UNIQUE(student_name, course_id)
ROLLBACK;

-- Verify
SELECT 'After Part A' AS Stage, * FROM StudentEnrollments;

---------------------------------------------------------
-- Part B: Row-Level Locking with SELECT FOR UPDATE
---------------------------------------------------------
-- User A: Start transaction and lock Ashish’s row
START TRANSACTION;
SELECT * FROM StudentEnrollments
WHERE student_name = 'Ashish' AND course_id = 'CSE101'
FOR UPDATE;

-- (Keep this transaction open, don’t commit yet)
-- Now Ashish’s record is locked

-- User B (in another session):
-- This will BLOCK until User A commits/rolls back
UPDATE StudentEnrollments
SET enrollment_date = '2024-07-10'
WHERE student_name = 'Ashish' AND course_id = 'CSE101';

-- Once User A commits:
COMMIT;

-- User B update proceeds
COMMIT;

---------------------------------------------------------
-- Part C: Demonstrate Locking Preserving Consistency
---------------------------------------------------------
-- Without locking (race condition example)
-- Two users update same record concurrently
-- Whichever COMMITs last wins (lost update problem)

-- With locking (SELECT FOR UPDATE)
-- Only one user can hold the lock → updates are serialized
START TRANSACTION;
SELECT * FROM StudentEnrollments
WHERE student_name = 'Ashish' AND course_id = 'CSE101'
FOR UPDATE;

-- User A updates safely
UPDATE StudentEnrollments
SET enrollment_date = '2024-07-15'
WHERE student_name = 'Ashish' AND course_id = 'CSE101';
COMMIT;

-- Now User B can update (after lock released)
START TRANSACTION;
UPDATE StudentEnrollments
SET enrollment_date = '2024-07-20'
WHERE student_name = 'Ashish' AND course_id = 'CSE101';
COMMIT;

-- Final verification
SELECT 'Final State After Part C' AS Stage, * FROM StudentEnrollments;
