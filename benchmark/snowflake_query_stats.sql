-- Snowflake: run time, bytes scanned and partitions pruned per dbt query.
-- dbt sets QUERY_TAG = 'student_retention_bench' (see dbt_project.yml).
-- ACCOUNT_USAGE can lag by up to about 45 minutes.
SELECT
  start_time,
  query_type,
  warehouse_size,
  total_elapsed_time                       AS elapsed_ms,
  ROUND(bytes_scanned / POWER(1024, 2), 1) AS mb_scanned,
  partitions_scanned,
  partitions_total,
  LEFT(query_text, 120)                    AS query_start
FROM SNOWFLAKE.ACCOUNT_USAGE.QUERY_HISTORY
WHERE query_tag = 'student_retention_bench'
  AND start_time > DATEADD(hour, -2, CURRENT_TIMESTAMP())
ORDER BY start_time;

-- Credits for the warehouse during the run window.
SELECT start_time, end_time, credits_used
FROM SNOWFLAKE.ACCOUNT_USAGE.WAREHOUSE_METERING_HISTORY
WHERE warehouse_name = 'TRANSFORM_XS'
  AND start_time > DATEADD(hour, -2, CURRENT_TIMESTAMP());
