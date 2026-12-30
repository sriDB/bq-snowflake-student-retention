-- Snowflake Cortex AI and ML functions on the retention marts.
-- Run after `dbt build --target snowflake`. Needs the SNOWFLAKE.CORTEX_USER
-- (or AI_FUNCTIONS_USER) database role. These calls use credits.
USE DATABASE STUDENT_RETENTION;

------------------------------------------------------------------------------
-- 1. Classify advising notes with Cortex AI_CLASSIFY.
--    It returns an object like {"labels": ["Financial"]}.
------------------------------------------------------------------------------
CREATE OR REPLACE TABLE restricted.advising_note_topics AS
SELECT
  n.note_id,
  n.student_id,
  n.note_date,
  AI_CLASSIFY(
    n.note_text,
    ['Financial', 'Academic', 'Personal or work', 'No concern']
  ):labels[0]::STRING AS note_topic
FROM staging.stg_advising_notes AS n;

SELECT
  t.note_topic,
  COUNT(DISTINCT f.student_id) AS students,
  ROUND(DIV0NULL(COUNT_IF(f.is_retained_next_term), COUNT(*)), 3) AS retention_rate
FROM restricted.fct_student_term AS f
JOIN restricted.advising_note_topics AS t
  ON f.student_id = t.student_id
 AND t.note_date BETWEEN f.term_start_date AND DATEADD(day, 69, f.term_start_date)
WHERE f.is_retained_next_term IS NOT NULL
GROUP BY t.note_topic
HAVING COUNT(DISTINCT f.student_id) >= 10;

------------------------------------------------------------------------------
-- 2. Forecast headcount per program with the FORECAST ML function.
--    Unlike BigQuery's TimesFM, this trains a model on your series first.
------------------------------------------------------------------------------
CREATE OR REPLACE VIEW restricted.v_program_headcount AS
SELECT program_id, term_start_date::TIMESTAMP_NTZ AS term_start_ts, COUNT(*)::FLOAT AS headcount
FROM restricted.fct_student_term
GROUP BY program_id, term_start_date;

CREATE OR REPLACE SNOWFLAKE.ML.FORECAST restricted.headcount_forecast(
  INPUT_DATA => TABLE(restricted.v_program_headcount),
  SERIES_COLNAME => 'program_id',
  TIMESTAMP_COLNAME => 'term_start_ts',
  TARGET_COLNAME => 'headcount'
);

CALL restricted.headcount_forecast!FORECAST(
  FORECASTING_PERIODS => 3,
  CONFIG_OBJECT => {'prediction_interval': 0.9}
);

------------------------------------------------------------------------------
-- 3. Retention-risk classifier with the CLASSIFICATION ML function.
------------------------------------------------------------------------------
CREATE OR REPLACE VIEW restricted.v_retention_training AS
SELECT
  f.is_retained_next_term::STRING AS label,
  f.credits_attempted, f.courses_withdrawn, f.term_gpa,
  f.lms_active_days, f.lms_minutes_active, f.lms_submissions,
  f.term_number_in_program,
  d.enrollment_intensity, d.is_first_generation, d.is_military_affiliated
FROM restricted.fct_student_term AS f
JOIN marts.dim_student AS d USING (student_id)
WHERE f.is_retained_next_term IS NOT NULL;

CREATE OR REPLACE SNOWFLAKE.ML.CLASSIFICATION restricted.retention_risk(
  INPUT_DATA => SYSTEM$REFERENCE('view', 'restricted.v_retention_training'),
  TARGET_COLNAME => 'label'
);

CALL restricted.retention_risk!SHOW_EVALUATION_METRICS();
CALL restricted.retention_risk!SHOW_FEATURE_IMPORTANCE();

CREATE OR REPLACE TABLE restricted.retention_risk_scores AS
SELECT
  f.student_id,
  f.term_id,
  restricted.retention_risk!PREDICT(INPUT_DATA => OBJECT_CONSTRUCT(
    'credits_attempted', f.credits_attempted,
    'courses_withdrawn', f.courses_withdrawn,
    'term_gpa', f.term_gpa,
    'lms_active_days', f.lms_active_days,
    'lms_minutes_active', f.lms_minutes_active,
    'lms_submissions', f.lms_submissions,
    'term_number_in_program', f.term_number_in_program,
    'enrollment_intensity', d.enrollment_intensity,
    'is_first_generation', d.is_first_generation,
    'is_military_affiliated', d.is_military_affiliated
  )) AS prediction
FROM restricted.fct_student_term AS f
JOIN marts.dim_student AS d USING (student_id)
WHERE f.is_retained_next_term IS NULL;
