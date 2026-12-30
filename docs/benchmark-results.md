# Benchmark results

**Not run yet.** These tables are filled in after running the same dbt
project on each warehouse with the same synthetic data. No numbers here are
estimates.

How to run:

```bash
python data_generator/generate_students.py --students 50000 --out data
# BigQuery
PROJECT=your-gcp-project ./warehouse/bigquery/02_load_raw.sh
cd dbt && dbt build --target bigquery && cd ..
bq query --use_legacy_sql=false < benchmark/bigquery_job_stats.sql
# Snowflake
snowsql -f warehouse/snowflake/02_load_raw.sql
cd dbt && dbt build --target snowflake && cd ..
snowsql -f benchmark/snowflake_query_stats.sql
```

| Model | BigQuery MB billed | BigQuery slot s | BigQuery elapsed ms | Snowflake MB scanned | Snowflake elapsed ms |
|---|---|---|---|---|---|
| fct_lms_activity_daily (full) | | | | | |
| fct_lms_activity_daily (incremental) | | | | | |
| fct_student_term | | | | | |
| rpt_retention_by_program_cohort | | | | | |

| Run | BigQuery cost | Snowflake credits |
|---|---|---|
| Full `dbt build` | | |
