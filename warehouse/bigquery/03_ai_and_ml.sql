-- BigQuery AI and ML on the retention marts.
-- Run after `dbt build --target bigquery`. Replace `your-gcp-project`.
-- These calls cost money (Gemini tokens, BigQuery ML training). Try them on
-- the synthetic data only, and check pricing in your own project first.

------------------------------------------------------------------------------
-- 1. Classify advising notes with a managed AI function (Gemini).
--    AI.CLASSIFY returns the best-fitting category as a STRING.
--    Needs a Vertex AI connection or the default connection set up in the
--    project; see the AI.CLASSIFY reference page.
------------------------------------------------------------------------------
CREATE OR REPLACE TABLE `your-gcp-project.restricted.advising_note_topics` AS
SELECT
  n.note_id,
  n.student_id,
  n.note_date,
  AI.CLASSIFY(
    n.note_text,
    ['Financial', 'Academic', 'Personal or work', 'No concern']
  ) AS note_topic
FROM `your-gcp-project.staging.stg_advising_notes` AS n;

-- Do students whose advisor recorded a financial concern stop out more often?
-- Shown as a suppressed aggregate, never row by row.
SELECT
  t.note_topic,
  COUNT(DISTINCT f.student_id) AS students,
  ROUND(SAFE_DIVIDE(COUNTIF(f.is_retained_next_term), COUNT(*)), 3) AS retention_rate
FROM `your-gcp-project.restricted.fct_student_term` AS f
JOIN `your-gcp-project.restricted.advising_note_topics` AS t
  ON f.student_id = t.student_id
 AND t.note_date BETWEEN f.term_start_date AND DATE_ADD(f.term_start_date, INTERVAL 69 DAY)
WHERE f.is_retained_next_term IS NOT NULL
GROUP BY t.note_topic
HAVING COUNT(DISTINCT f.student_id) >= 10;

------------------------------------------------------------------------------
-- 2. Forecast next terms' headcount per program with TimesFM.
--    AI.FORECAST needs no model training: TimesFM is a pretrained
--    foundation model built into BigQuery ML.
------------------------------------------------------------------------------
SELECT *
FROM AI.FORECAST(
  (
    SELECT program_id, term_start_date, COUNT(*) AS headcount
    FROM `your-gcp-project.restricted.fct_student_term`
    GROUP BY program_id, term_start_date
  ),
  data_col => 'headcount',
  timestamp_col => 'term_start_date',
  id_cols => ['program_id'],
  horizon => 3,
  confidence_level => 0.9
);

------------------------------------------------------------------------------
-- 3. Train a retention-risk model in SQL with BigQuery ML.
------------------------------------------------------------------------------
CREATE OR REPLACE MODEL `your-gcp-project.restricted.retention_risk_logreg`
OPTIONS (
  model_type = 'LOGISTIC_REG',
  input_label_cols = ['is_retained_next_term'],
  auto_class_weights = TRUE,
  data_split_method = 'RANDOM',
  data_split_eval_fraction = 0.2
) AS
SELECT
  f.is_retained_next_term,
  f.credits_attempted,
  f.courses_withdrawn,
  f.term_gpa,
  f.lms_active_days,
  f.lms_minutes_active,
  f.lms_submissions,
  f.term_number_in_program,
  d.enrollment_intensity,
  d.is_first_generation,
  d.is_military_affiliated
FROM `your-gcp-project.restricted.fct_student_term` AS f
JOIN `your-gcp-project.marts.dim_student` AS d USING (student_id)
WHERE f.is_retained_next_term IS NOT NULL;

-- Precision, recall, ROC AUC on the held-out 20%.
SELECT * FROM ML.EVALUATE(MODEL `your-gcp-project.restricted.retention_risk_logreg`);

-- Which inputs matter most.
SELECT * FROM ML.GLOBAL_EXPLAIN(MODEL `your-gcp-project.restricted.retention_risk_logreg`);

-- Score the latest term. Results stay in the restricted dataset, because a
-- per-student risk score is part of the education record.
CREATE OR REPLACE TABLE `your-gcp-project.restricted.retention_risk_scores` AS
SELECT student_id, term_id, predicted_is_retained_next_term, predicted_is_retained_next_term_probs
FROM ML.PREDICT(
  MODEL `your-gcp-project.restricted.retention_risk_logreg`,
  (
    SELECT f.*, d.enrollment_intensity, d.is_first_generation, d.is_military_affiliated
    FROM `your-gcp-project.restricted.fct_student_term` AS f
    JOIN `your-gcp-project.marts.dim_student` AS d USING (student_id)
    WHERE f.is_retained_next_term IS NULL
  )
);
