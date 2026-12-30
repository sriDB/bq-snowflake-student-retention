-- Snowflake: row access and masking policies for row-level student data.
USE ROLE SECURITYADMIN;
CREATE ROLE IF NOT EXISTS IR_ANALYST;       -- institutional research
CREATE ROLE IF NOT EXISTS NURSING_ADVISOR;
CREATE ROLE IF NOT EXISTS REPORT_READER;    -- everyone else

USE ROLE SYSADMIN;
USE DATABASE STUDENT_RETENTION;

-- Row access: nursing advisors only see nursing rows; IR sees all.
CREATE OR REPLACE ROW ACCESS POLICY restricted.program_rows
AS (program_id STRING) RETURNS BOOLEAN ->
  IS_ROLE_IN_SESSION('IR_ANALYST')
  OR (IS_ROLE_IN_SESSION('NURSING_ADVISOR') AND program_id = 'P300');

ALTER TABLE restricted.fct_student_term
  ADD ROW ACCESS POLICY restricted.program_rows ON (program_id);

-- Masking: only IR sees race/ethnicity at row level.
CREATE OR REPLACE MASKING POLICY marts.mask_demographic
AS (val STRING) RETURNS STRING ->
  CASE WHEN IS_ROLE_IN_SESSION('IR_ANALYST') THEN val ELSE '** masked **' END;

ALTER TABLE marts.dim_student
  MODIFY COLUMN race_ethnicity SET MASKING POLICY marts.mask_demographic;

-- Everyone else reads only the suppressed reporting schema.
GRANT USAGE ON DATABASE STUDENT_RETENTION TO ROLE REPORT_READER;
GRANT USAGE ON SCHEMA reporting TO ROLE REPORT_READER;
GRANT SELECT ON ALL TABLES IN SCHEMA reporting TO ROLE REPORT_READER;
