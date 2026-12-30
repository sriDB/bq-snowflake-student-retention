{#
  The largest table, so it is built incrementally. Each warehouse gets the
  strategy that suits it:
    - BigQuery: partitioned by day, insert_overwrite replaces only the
      partitions that changed, which keeps bytes scanned (and cost) down.
    - Snowflake and DuckDB: delete+insert on the natural key.
#}
{{ config(
    materialized='incremental',
    incremental_strategy=('insert_overwrite' if target.type == 'bigquery' else 'delete+insert'),
    unique_key=(none if target.type == 'bigquery' else ['student_id', 'activity_date']),
    partition_by=({'field': 'activity_date', 'data_type': 'date', 'granularity': 'day'}
                  if target.type == 'bigquery' else none),
    cluster_by=['student_id'],
    on_schema_change='append_new_columns'
) }}

select
    student_id,
    activity_date,
    logins,
    minutes_active,
    submissions
from {{ ref('stg_lms_activity_daily') }}

{% if is_incremental() %}
-- Reprocess the last 3 days to pick up late-arriving activity.
where activity_date >= (
    select cast({{ dbt.dateadd('day', -3, 'max(activity_date)') }} as date) from {{ this }}
)
{% endif %}
