-- Fails if a program x cohort group has exactly one hidden cell (and more
-- than one cell): that cell could be recovered by subtracting from the total.
select program_id, cohort_term_id
from {{ ref('rpt_retention_by_program_cohort') }}
group by program_id, cohort_term_id
having sum(case when is_suppressed then 1 else 0 end) = 1
   and count(*) > 1
