-- BigQuery: raw landing tables for the synthetic student data.
-- Run in your own project:  bq query --use_legacy_sql=false < 01_create_raw_tables.sql
-- Replace `your-gcp-project` with your project id.

CREATE SCHEMA IF NOT EXISTS `your-gcp-project.raw`
OPTIONS (location = 'US', description = 'Synthetic student data (not real records)');

CREATE OR REPLACE TABLE `your-gcp-project.raw.students` (
  student_id STRING NOT NULL,
  cohort_term_id STRING,
  age_band STRING,
  gender STRING,
  race_ethnicity STRING,
  state STRING,
  first_generation BOOL,
  pell_eligible BOOL,
  military_affiliated BOOL,
  enrollment_intensity STRING
);

CREATE OR REPLACE TABLE `your-gcp-project.raw.programs` (
  program_id STRING NOT NULL, program_name STRING, school STRING, degree_level STRING
);

CREATE OR REPLACE TABLE `your-gcp-project.raw.terms` (
  term_id STRING NOT NULL, term_seq INT64, term_name STRING, start_date DATE, end_date DATE
);

CREATE OR REPLACE TABLE `your-gcp-project.raw.courses` (
  course_id STRING NOT NULL, program_id STRING, course_name STRING, credits INT64
);

CREATE OR REPLACE TABLE `your-gcp-project.raw.enrollments` (
  student_id STRING, term_id STRING, course_id STRING,
  credits_attempted INT64, grade_points FLOAT64, status STRING
);

-- The big daily table is partitioned by day and clustered by student, so a
-- query for one term scans only that term's partitions.
CREATE OR REPLACE TABLE `your-gcp-project.raw.lms_activity_daily` (
  student_id STRING, activity_date DATE, logins INT64, minutes_active INT64, submissions INT64
)
PARTITION BY activity_date
CLUSTER BY student_id
OPTIONS (require_partition_filter = FALSE);

CREATE OR REPLACE TABLE `your-gcp-project.raw.advising_notes` (
  note_id STRING, student_id STRING, note_date DATE, note_text STRING
);

CREATE OR REPLACE TABLE `your-gcp-project.raw.student_program_history` (
  student_id STRING, program_id STRING, changed_at DATE
);
