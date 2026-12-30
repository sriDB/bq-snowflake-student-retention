# How BigQuery and Snowflake approach AI

Both vendors now put AI inside SQL, so an analyst can classify, summarize or
forecast without moving data out of the warehouse. They get there from
different starting points.

- **Google (BigQuery)** builds on its own models: Gemini for language and
  images, and TimesFM, a pretrained time-series foundation model. Other
  models (Anthropic Claude, Mistral, Llama, open models such as Gemma) are
  reached as remote models through Vertex AI.
- **Snowflake (Cortex)** has no flagship model of its own at the centre.
  It hosts models from several providers (OpenAI, Anthropic, Meta, Mistral
  AI, DeepSeek, xAI) inside the Snowflake security perimeter and exposes
  them through the same SQL functions.

Facts below were checked on each vendor's documentation in December 2026
(links at the end). AI features change quickly, and several are in preview,
so check the current status before relying on one.

## Feature map

| Task | BigQuery | Snowflake |
|---|---|---|
| General prompt in SQL | `AI.GENERATE` (Gemini; can return a STRUCT matching a schema), `AI.GENERATE_TEXT` (remote models incl. partner models), `AI.GENERATE_TABLE` | `AI_COMPLETE` (choose the model per call; `response_format` for JSON schema output) |
| Classify rows | `AI.CLASSIFY` (returns the category as STRING) | `AI_CLASSIFY` (returns `{"labels": [...]}`) |
| Filter rows by meaning | `AI.IF` | `AI_FILTER` |
| Rank rows | `AI.SCORE` | (use `AI_COMPLETE` or `AI_SIMILARITY`) |
| Aggregate text across rows | `AI.AGG` | `AI_AGG`, `AI_SUMMARIZE_AGG` |
| Extraction, sentiment, translation | Task-specific Cloud AI API functions | `AI_EXTRACT`, `AI_SENTIMENT`, `AI_TRANSLATE` |
| Remove PII before analysis | (Sensitive Data Protection, outside SQL) | `AI_REDACT` |
| Documents and audio | Multimodal input to `AI.GENERATE`; document and transcription functions | `AI_PARSE_DOCUMENT`, `AI_TRANSCRIBE` |
| Embeddings and search | Embedding generation and vector search | `AI_EMBED`, `AI_MULTI_EMBED`, Cortex Search |
| Token estimate | `AI.COUNT_TOKENS` | `AI_COUNT_TOKENS` |
| Forecasting | `AI.FORECAST` with TimesFM: no training needed; also `AI.DETECT_ANOMALIES`, `AI.EVALUATE`; `ARIMA_PLUS` for tunable models | `SNOWFLAKE.ML.FORECAST`: trains a model on your series, then `!FORECAST` |
| Classic ML in SQL | BigQuery ML `CREATE MODEL` (logistic and linear regression, boosted trees, k-means, and more), `ML.EVALUATE`, `ML.PREDICT`, `ML.GLOBAL_EXPLAIN` | ML Functions (`CLASSIFICATION`, `ANOMALY_DETECTION`, `FORECAST`); Snowflake ML for custom Python models, feature store and model registry |
| Ask questions in plain English | Conversational analytics and data agents (Gemini for Google Cloud) | Cortex Analyst (text-to-SQL over semantic views), Cortex Agents, Snowflake Intelligence |
| Coding assistant | Gemini in BigQuery: SQL and Python code assist, data canvas, data insights, data preparation | Cortex Code in Snowsight and a CLI |

## What this repo uses

`warehouse/bigquery/03_ai_and_ml.sql` and `warehouse/snowflake/03_ai_and_ml.sql`
run the same three jobs on each platform:

1. **Classify advising notes** (synthetic) into Financial, Academic,
   Personal or work, and No concern, then compare retention by topic.
2. **Forecast next terms' headcount** per program.
3. **Train a retention-risk classifier** from term GPA, withdrawals, LMS
   activity and enrollment intensity.

What came out of writing them:

- **Forecasting is the sharpest difference.** BigQuery's `AI.FORECAST`
  forecasts straight from a query, because TimesFM is already trained.
  Snowflake's `FORECAST` trains a model object per run first. TimesFM is
  quicker to try; a trained model gives evaluation metrics and exogenous
  variables out of the box.
- **Classification output shapes differ.** BigQuery returns a plain string.
  Snowflake returns an object, so you read `:labels[0]::STRING`.
- **Model choice.** Snowflake picks the model per `AI_COMPLETE` call from
  several providers. BigQuery's managed functions (`AI.IF`, `AI.CLASSIFY`,
  `AI.SCORE`, `AI.AGG`) pick a Gemini model for you; choosing another
  provider means setting up a remote model.
- **Cost control.** BigQuery's `AI.IF` and `AI.CLASSIFY` have an optimized
  mode that trains a small distilled model on a sample and uses it for most
  rows, cutting tokens. On Snowflake, the cost of a Cortex call depends on
  the model chosen, so picking a smaller model is the main lever.
- **Access setup.** Snowflake needs a role grant (`SNOWFLAKE.CORTEX_USER` or
  `AI_FUNCTIONS_USER`) and a supported region. BigQuery needs Vertex AI
  enabled and, for some functions, a connection with the right IAM roles.

## Strengths and weaknesses

### BigQuery
- Strong: TimesFM forecasting with no training; mature BigQuery ML for
  classic models in SQL; native multimodal Gemini; optimized mode to cut
  token cost; wide Google Cloud tie-ins (Vertex AI, Looker).
- Weak: Gemini first, other providers only through remote models; setup of
  connections and IAM; Google's own page notes that Gemini in BigQuery
  "doesn't support the same compliance and security offerings as BigQuery",
  which matters for regulated data.

### Snowflake
- Strong: many model providers behind one SQL interface and one role model;
  models run inside the Snowflake perimeter; `AI_REDACT` for PII; Cortex
  Analyst and semantic views for governed text-to-SQL.
- Weak: features and models vary by region; forecasting and classification
  need trained model objects; Cortex Analyst bills per message on top of
  warehouse time.

## Using AI on student data (FERPA)

Advising notes and grades are education records. Before sending any text to
an LLM:

1. Keep the call inside the warehouse's own governed service, not an outside
   API.
2. Strip names and identifiers first (`AI_REDACT` on Snowflake; Sensitive
   Data Protection on Google Cloud).
3. Write model outputs (topics, risk scores) to the **restricted** schema,
   because a per-student risk score is part of the record.
4. Publish only suppressed aggregates (see
   [ferpa-and-suppression.md](ferpa-and-suppression.md)).

Snowflake's Cortex page says it never uses customer data to train models
offered to its customers. Google's Gemini in BigQuery page says the data and
metadata it reads are not used to train or fine-tune models. Confirm the
current terms for your own contract.

## Sources (checked December 30, 2026)

- BigQuery generative AI overview: https://docs.cloud.google.com/bigquery/docs/generative-ai-overview
- BigQuery AI.CLASSIFY: https://docs.cloud.google.com/bigquery/docs/reference/standard-sql/bigqueryml-syntax-ai-classify
- BigQuery AI.FORECAST: https://docs.cloud.google.com/bigquery/docs/reference/standard-sql/bigqueryml-syntax-ai-forecast
- BigQuery TimesFM model: https://docs.cloud.google.com/bigquery/docs/timesfm-model
- Gemini in BigQuery overview: https://docs.cloud.google.com/bigquery/docs/gemini-overview
- BigQuery conversational analytics: https://docs.cloud.google.com/bigquery/docs/conversational-analytics
- Snowflake Cortex overview: https://docs.snowflake.com/en/user-guide/snowflake-cortex/overview
- Snowflake Cortex AI Functions: https://docs.snowflake.com/en/user-guide/snowflake-cortex/aisql
- Snowflake AI_COMPLETE: https://docs.snowflake.com/sql-reference/functions/ai_complete
- Snowflake AI_CLASSIFY: https://docs.snowflake.com/en/sql-reference/functions/ai_classify
- Snowflake Cortex Analyst: https://docs.snowflake.com/user-guide/snowflake-cortex/cortex-analyst
- Snowflake FORECAST: https://docs.snowflake.com/en/sql-reference/classes/forecast/commands/create-forecast
- Snowflake CLASSIFICATION: https://docs.snowflake.com/en/user-guide/ml-functions/classification
