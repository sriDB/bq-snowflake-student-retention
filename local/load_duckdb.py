"""Load the generated CSVs into a local DuckDB file, as the `raw` schema.

This stands in for the BigQuery / Snowflake load scripts so the whole dbt
project can be built and tested for free, and in CI.

Usage: python local/load_duckdb.py --data data --db retention.duckdb
"""
import argparse
from pathlib import Path

import duckdb

TABLES = [
    "students", "programs", "terms", "courses", "enrollments",
    "lms_activity_daily", "advising_notes", "student_program_history",
]


def main() -> None:
    p = argparse.ArgumentParser()
    p.add_argument("--data", type=Path, default=Path("data"))
    p.add_argument("--db", type=Path, default=Path("retention.duckdb"))
    args = p.parse_args()
    con = duckdb.connect(str(args.db))
    con.execute("create schema if not exists raw")
    for t in TABLES:
        path = (args.data / f"{t}.csv").as_posix()
        con.execute(
            f"create or replace table raw.{t} as select * from read_csv_auto(?, header=true)",
            [path],
        )
        n = con.execute(f"select count(*) from raw.{t}").fetchone()[0]
        print(f"raw.{t}: {n} rows")
    con.close()


if __name__ == "__main__":
    main()
