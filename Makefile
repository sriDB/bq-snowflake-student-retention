STUDENTS ?= 3000

.PHONY: data local test clean

data:
	python data_generator/generate_students.py --students $(STUDENTS) --out data

local: data
	python local/load_duckdb.py --data data --db retention.duckdb
	cd dbt && dbt build --profiles-dir ci

test:
	cd dbt && dbt test --profiles-dir ci

clean:
	rm -f data/*.csv retention.duckdb
	rm -rf dbt/target dbt/logs
