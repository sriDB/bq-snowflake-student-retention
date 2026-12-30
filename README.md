# Student Retention Analytics on BigQuery and Snowflake

One dbt pipeline, two warehouses. It turns (synthetic) student records into
a governed retention mart: it joins daily LMS activity to term-level
enrollment, tracks program changes as a Type 2 dimension, and publishes
retention rates with FERPA-style small-cell suppression. The same models
build on **BigQuery**, **Snowflake**, and DuckDB for free local runs and CI.
The write-up compares the two warehouses, including how each one
approaches AI.

> All data here is made up by `data_generator/generate_students.py`. No real
> student, school or record is used.

## What it shows

- **BigQuery design**: day-partitioned and clustered tables,
  `insert_overwrite` incremental loads, row access policies, `INFORMATION_SCHEMA.JOBS`
  cost tracking, BigQuery ML (`CREATE MODEL`, `ML.EVALUATE`, `ML.PREDICT`),
  TimesFM forecasting with `AI.FORECAST`, and Gemini classification with
  `AI.CLASSIFY`.
- **Snowflake equivalents**: micro-partition pruning, `delete+insert`
  incremental loads, row access and masking policies, Cortex `AI_CLASSIFY`,
  and the `FORECAST` and `CLASSIFICATION` ML functions.
- **Joining data at different grains**: daily LMS rows are rolled up to the
  term before they meet enrollment, with a test that the totals reconcile.
- **Schema design**: staging, intermediate, marts, and separate `restricted`
  and `reporting` schemas for row-level and shareable data.
- **Small-cell suppression**: primary, complementary and rate suppression,
  covered by data tests and a dbt unit test.
- **Cross-warehouse dbt**: `adapter.dispatch` macros for dialect differences
  (`SAFE_DIVIDE` vs `DIV0NULL`, `EXCEPT` vs `EXCLUDE`, `MD5` output types).

## Architecture

```
data_generator ──► raw (CSV loaded per warehouse)
                    │
                    ▼
               staging (views: types, names)
                    │
        ┌───────────┼──────────────────────────┐
        ▼           ▼                          ▼
 fct_lms_activity_daily   int_enrollment_by_student_term   dim_student_program_scd2
 (daily, incremental)     (term grain)                     (Type 2 history)
        │                   │                          │
        ▼                   │                          │
 int_lms_activity_by_student_term (daily ► term)       │
        └─────────► restricted.fct_student_term ◄──────┘
                          │
                          ▼
         restricted.agg_retention_by_program_cohort_demo (raw counts)
                          │  suppression macros
                          ▼
        reporting.rpt_retention_by_program_cohort / rpt_retention_by_program
```

## Data

| Table | Grain | Rows (3,000 students) |
|---|---|---|
| students | student | 3,000 |
| programs | program | 12 |
| terms | ten-week term | 8 |
| enrollments | student × course × term | ~17,000 |
| lms_activity_daily | student × day | ~440,000 |
| advising_notes | note | ~4,200 |
| student_program_history | program change | ~3,300 |

## Run it

### Locally, free (DuckDB)

```bash
python -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
make local          # generate data, load DuckDB, dbt build
```

`dbt build` runs 18 models, a snapshot, 16 data tests and 1 unit test.
GitHub Actions runs the same build on every push.

### BigQuery

```bash
pip install dbt-bigquery
gcloud auth application-default login
bq query --use_legacy_sql=false < warehouse/bigquery/01_create_raw_tables.sql
PROJECT=your-gcp-project ./warehouse/bigquery/02_load_raw.sh
cp dbt/profiles.yml.example ~/.dbt/profiles.yml   # fill in your project
cd dbt && dbt build --target bigquery
```

Then try `warehouse/bigquery/03_ai_and_ml.sql` and
`04_governance.sql`.

### Snowflake

```bash
pip install dbt-snowflake
snowsql -f warehouse/snowflake/01_create_raw_tables.sql
snowsql -f warehouse/snowflake/02_load_raw.sql
cd dbt && dbt build --target snowflake
```

Then try `warehouse/snowflake/03_ai_and_ml.sql` and `04_governance.sql`.

## BigQuery vs Snowflake, in short

| | BigQuery | Snowflake |
|---|---|---|
| Compute | Serverless slots | Virtual warehouses you size |
| You pay for | Bytes scanned (on-demand) or slot capacity | Seconds a warehouse runs |
| Physical design | Declare partitions and clusters | Automatic micro-partitions |
| Clouds | Google Cloud (Omni for AWS, Azure) | AWS, Azure, Google Cloud |
| AI models | Gemini and TimesFM built in; partner models via Vertex AI | Many providers (OpenAI, Anthropic, Meta, Mistral, DeepSeek, xAI) inside Snowflake |
| Forecasting | `AI.FORECAST`, no training | `ML.FORECAST`, trains a model first |
| Natural-language queries | Conversational analytics, data agents | Cortex Analyst, Cortex Agents |

Full write-ups:

- [Platform comparison: design, dialect, cost, strengths and weaknesses](docs/platform-comparison.md)
- [How each platform approaches AI](docs/ai-approaches.md)
- [FERPA and small-cell suppression](docs/ferpa-and-suppression.md)
- [Benchmark results (to fill in after a run)](docs/benchmark-results.md)

## Repository layout

```
data_generator/        synthetic data (Python standard library only)
local/                 DuckDB loader for local runs and CI
dbt/                   one dbt project for all three warehouses
  macros/              dispatch macros, suppression, surrogate key
  models/staging/      sources and typed views
  models/intermediate/ grain changes (daily to term, course to term)
  models/marts/        dimensions, facts, restricted and reporting schemas
  snapshots/           Type 2 snapshot of student attributes
  tests/               suppression and reconciliation tests
warehouse/bigquery/    DDL, bq load, AI and ML, governance
warehouse/snowflake/   DDL, stage and COPY, Cortex and ML, governance
benchmark/             cost and timing queries for each warehouse
docs/                  comparison write-ups
```

## Next steps

- Port the dbt models to Dataform (BigQuery's built-in tool) to compare the
  two transformation tools.
- Add a semantic layer (Snowflake semantic view and a BigQuery data agent)
  over the reporting schema and compare text-to-SQL answers.
- Fill in the benchmark tables at 50,000 students.

## License

MIT
