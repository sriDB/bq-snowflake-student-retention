-- Snowflake: database, warehouse and raw landing tables.
USE ROLE SYSADMIN;

CREATE WAREHOUSE IF NOT EXISTS TRANSFORM_XS
  WAREHOUSE_SIZE = 'XSMALL' AUTO_SUSPEND = 60 AUTO_RESUME = TRUE INITIALLY_SUSPENDED = TRUE;

CREATE DATABASE IF NOT EXISTS STUDENT_RETENTION;
CREATE SCHEMA IF NOT EXISTS STUDENT_RETENTION.RAW
  COMMENT = 'Synthetic student data (not real records)';
USE SCHEMA STUDENT_RETENTION.RAW;

CREATE OR REPLACE TABLE students (
  student_id STRING NOT NULL, cohort_term_id STRING, age_band STRING, gender STRING,
  race_ethnicity STRING, state STRING, first_generation BOOLEAN, pell_eligible BOOLEAN,
  military_affiliated BOOLEAN, enrollment_intensity STRING
);
CREATE OR REPLACE TABLE programs (program_id STRING, program_name STRING, school STRING, degree_level STRING);
CREATE OR REPLACE TABLE terms (term_id STRING, term_seq INTEGER, term_name STRING, start_date DATE, end_date DATE);
CREATE OR REPLACE TABLE courses (course_id STRING, program_id STRING, course_name STRING, credits INTEGER);
CREATE OR REPLACE TABLE enrollments (
  student_id STRING, term_id STRING, course_id STRING,
  credits_attempted INTEGER, grade_points FLOAT, status STRING
);
-- Snowflake partitions storage into micro-partitions automatically; a
-- clustering key helps only on very large tables, so none is set here.
CREATE OR REPLACE TABLE lms_activity_daily (
  student_id STRING, activity_date DATE, logins INTEGER, minutes_active INTEGER, submissions INTEGER
);
CREATE OR REPLACE TABLE advising_notes (note_id STRING, student_id STRING, note_date DATE, note_text STRING);
CREATE OR REPLACE TABLE student_program_history (student_id STRING, program_id STRING, changed_at DATE);
