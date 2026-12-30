#!/usr/bin/env bash
# Load data/*.csv into the BigQuery raw dataset with the bq CLI.
# Usage: PROJECT=your-gcp-project ./warehouse/bigquery/02_load_raw.sh
set -euo pipefail
: "${PROJECT:?set PROJECT to your GCP project id}"
DATA_DIR="${DATA_DIR:-data}"

for table in students programs terms courses enrollments lms_activity_daily \
             advising_notes student_program_history; do
  echo "Loading ${table}"
  bq load \
    --project_id="${PROJECT}" \
    --source_format=CSV \
    --skip_leading_rows=1 \
    --replace \
    "raw.${table}" \
    "${DATA_DIR}/${table}.csv"
done
