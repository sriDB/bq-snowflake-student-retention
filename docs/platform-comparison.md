# BigQuery vs Snowflake: what changes when the same pipeline runs on both

This project runs one dbt pipeline on both warehouses. The notes below come
from writing it, plus each vendor's documentation (checked December 2026).
Where a point depends on edition or pricing plan, it says so.

## At a glance

| | BigQuery | Snowflake |
|---|---|---|
| Compute model | Serverless. No cluster to size; Google allocates slots per query. | Virtual warehouses you size (XS to 6XL) that auto-suspend and resume. |
| Pricing | On-demand (per TiB scanned) or capacity (editions with autoscaling slots). | Credits per second a warehouse runs (60 s minimum), plus storage. |
| Clouds | Google Cloud; BigQuery Omni queries data in AWS and Azure. | AWS, Azure and Google Cloud. |
| Physical layout | You declare partitioning (date, timestamp or integer range) and up to 4 clustering columns. | Automatic micro-partitions; optional clustering keys for very large tables. |
| Semi-structured data | STRUCT and ARRAY (nested and repeated) columns, plus JSON type. | VARIANT, OBJECT, ARRAY with `:` path notation. |
| History and copies | Time travel (up to 7 days), table snapshots and clones. | Time Travel (up to 90 days on Enterprise), zero-copy cloning. |
| CDC and streaming | Storage Write API, change history, Datastream. | Streams, tasks, dynamic tables, Snowpipe Streaming. |
| Built-in transformation tool | Dataform. | None built in; dbt projects can run natively in Snowflake. |
| Sharing | Analytics Hub. | Secure data sharing and Marketplace. |
| Python | BigQuery DataFrames, notebooks. | Snowpark. |
| Query cost visibility | `INFORMATION_SCHEMA.JOBS` (bytes, slot ms). | `ACCOUNT_USAGE.QUERY_HISTORY`, `WAREHOUSE_METERING_HISTORY`. |

## How the design changed per warehouse

### 1. Cost follows bytes on BigQuery, and time on Snowflake

On BigQuery on-demand pricing, a query costs what it scans, so the design
work is in partitioning and clustering:

- `raw.lms_activity_daily` and `fct_lms_activity_daily` are partitioned by
  day and clustered by `student_id`. A term-level query reads ten weeks of
  partitions, not the whole history.
- `fct_student_term` is partitioned by month of term start and clustered by
  `program_id, term_id`, the columns every report filters on.
- The incremental model uses `insert_overwrite`, which swaps whole
  partitions. That is cheaper than a `MERGE`, which has to read the target.

On Snowflake, cost follows how long a warehouse runs. Micro-partitions and
pruning happen without any declaration, so the same models need no
`partition_by`. The design work moves to warehouse size and auto-suspend: an
XS warehouse with `AUTO_SUSPEND = 60` is enough for this data, and the
incremental model uses `delete+insert` on the natural key.

### 2. The SQL dialect differs in small, sharp ways

The dbt project hides these behind `adapter.dispatch` macros
(`dbt/macros/`), so each model is written once:

| Need | BigQuery | Snowflake | Macro |
|---|---|---|---|
| Divide without failing on 0 | `SAFE_DIVIDE(a, b)` | `DIV0NULL(a, b)` | `safe_divide` |
| All columns but a few | `SELECT * EXCEPT (...)` | `SELECT * EXCLUDE (...)` | `star_except` |
| MD5 surrogate key | `MD5` returns BYTES, so wrap in `TO_HEX` | `MD5` returns a hex string | `dbt_utils_surrogate_key` |
| Conditional count | `COUNTIF(x)` | `COUNT_IF(x)` | written per warehouse in `warehouse/` |
| Add days | `DATE_ADD(d, INTERVAL n DAY)` | `DATEADD(day, n, d)` | `dbt.dateadd` |
| Identifiers | Backticks, case kept | Unquoted names fold to upper case | handled by dbt |

### 3. Governance looks similar, with different building blocks

Both keep row-level student data in a `restricted` schema and give everyone
else the suppressed `reporting` schema.

- BigQuery: row access policies on the table, and column-level security
  through Data Catalog policy tags with data masking rules.
- Snowflake: row access policies and masking policies, both written as SQL
  and attached with `ALTER TABLE`.

See `warehouse/*/04_governance.sql`.

## Strengths and weaknesses

### BigQuery

Strengths
- Nothing to size or keep running. Idle cost is storage only.
- Very fast to start: load a CSV and query it, no warehouse to create.
- Deep links to the rest of Google Cloud: Vertex AI, Looker, Pub/Sub,
  Dataflow, Dataform, Sheets.
- ML and generative AI in SQL (BigQuery ML, TimesFM, Gemini functions), see
  [ai-approaches.md](ai-approaches.md).
- Nested and repeated fields suit event and API data well.

Weaknesses
- On-demand cost can surprise you: a `SELECT *` on a large unpartitioned
  table scans every byte. Guard rails (`require_partition_filter`, maximum
  bytes billed, capacity reservations) have to be set on purpose.
- Mostly tied to Google Cloud.
- Fewer physical-design choices are automatic: partitioning is your job.
- Partition and clustering limits (for example 4 clustering columns, a cap on
  partitions per table) shape table design.

### Snowflake

Strengths
- Runs on all three major clouds, with cross-cloud sharing.
- Automatic micro-partitioning and pruning; little physical tuning needed.
- Strong data sharing, zero-copy cloning and long Time Travel.
- Workload isolation: separate warehouses for loading, dbt and BI.
- Many LLM providers inside the Snowflake perimeter through Cortex.

Weaknesses
- Warehouses bill while running, so a warehouse without auto-suspend, or one
  sized too large, wastes credits.
- More knobs to manage: warehouse sizes, multi-cluster settings, resource
  monitors.
- Credit prices differ by edition, cloud and region, which makes cost
  estimates harder.
- Some AI features depend on region or cross-region inference settings.

## Which to choose

For a team already on Google Cloud, with spiky or unpredictable workloads,
BigQuery's serverless model and native Gemini and Vertex AI links are hard to
beat. For a team that spans clouds, shares data with partners, or wants many
LLM providers behind one governance model, Snowflake fits better. With dbt in
front of either, most of the transformation code carries over, as this repo
shows; the differences sit in physical design, cost controls and the AI
functions.
