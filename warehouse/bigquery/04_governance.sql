-- BigQuery: keeping row-level student data away from people who don't need it.
-- Replace the project, groups and program ids with your own.

-- Row-level security: nursing advisors only see nursing students' rows.
CREATE OR REPLACE ROW ACCESS POLICY nursing_advisors
ON `your-gcp-project.restricted.fct_student_term`
GRANT TO ('group:nursing-advisors@example.edu')
FILTER USING (program_id = 'P300');

-- Institutional research sees every row.
CREATE OR REPLACE ROW ACCESS POLICY institutional_research
ON `your-gcp-project.restricted.fct_student_term`
GRANT TO ('group:institutional-research@example.edu')
FILTER USING (TRUE);

-- Column-level: attach a policy tag (from a Data Catalog taxonomy such as
-- "FERPA > Demographic") to race_ethnicity, then add a data masking rule
-- so users without Fine-Grained Reader see a masked value. Policy tags are
-- set on the table schema (bq update --schema, Terraform, or the console),
-- not in SQL.

-- Everyone else reads only the suppressed reporting dataset.
GRANT `roles/bigquery.dataViewer`
ON SCHEMA `your-gcp-project.reporting`
TO 'group:all-staff@example.edu';
