-- Snowflake: load data/*.csv through an internal stage.
-- Run from SnowSQL or the Snowflake CLI in the repo root (PUT needs a client).
USE SCHEMA STUDENT_RETENTION.RAW;

CREATE OR REPLACE FILE FORMAT csv_header
  TYPE = CSV SKIP_HEADER = 1 FIELD_OPTIONALLY_ENCLOSED_BY = '"' EMPTY_FIELD_AS_NULL = TRUE;

CREATE OR REPLACE STAGE raw_stage FILE_FORMAT = csv_header;

PUT file://data/*.csv @raw_stage AUTO_COMPRESS = TRUE OVERWRITE = TRUE;

COPY INTO students                FROM @raw_stage/students.csv.gz;
COPY INTO programs                FROM @raw_stage/programs.csv.gz;
COPY INTO terms                   FROM @raw_stage/terms.csv.gz;
COPY INTO courses                 FROM @raw_stage/courses.csv.gz;
COPY INTO enrollments             FROM @raw_stage/enrollments.csv.gz;
COPY INTO lms_activity_daily      FROM @raw_stage/lms_activity_daily.csv.gz;
COPY INTO advising_notes          FROM @raw_stage/advising_notes.csv.gz;
COPY INTO student_program_history FROM @raw_stage/student_program_history.csv.gz;
