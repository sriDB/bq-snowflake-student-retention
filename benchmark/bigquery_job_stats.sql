-- BigQuery: bytes, slot time and run time for each model in the last dbt run.
-- dbt adds the query comment as a job label (query-comment.job-label: true).
SELECT
  REGEXP_EXTRACT(query, r'(?i)create or replace table `[^`]+`\.`[^`]+`\.`([^`]+)`') AS model_name,
  statement_type,
  ROUND(total_bytes_processed / POW(1024, 2), 1) AS mb_processed,
  ROUND(total_bytes_billed / POW(1024, 2), 1)    AS mb_billed,
  ROUND(total_slot_ms / 1000, 1)                 AS slot_seconds,
  TIMESTAMP_DIFF(end_time, start_time, MILLISECOND) AS elapsed_ms
FROM `region-us`.INFORMATION_SCHEMA.JOBS_BY_PROJECT
WHERE creation_time > TIMESTAMP_SUB(CURRENT_TIMESTAMP(), INTERVAL 1 HOUR)
  AND EXISTS (SELECT 1 FROM UNNEST(labels) AS l WHERE l.value LIKE '%student_retention%')
ORDER BY creation_time;
