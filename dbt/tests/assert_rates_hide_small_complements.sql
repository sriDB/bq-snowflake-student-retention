-- Fails if a published rate would reveal a small number of students who
-- were (or were not) retained.
select r.*
from {{ ref('rpt_retention_by_program_cohort') }} as r
inner join {{ ref('agg_retention_by_program_cohort_demo') }} as a
    on  r.program_id = a.program_id
    and r.cohort_term_id = a.cohort_term_id
    and r.race_ethnicity = a.race_ethnicity
where r.retention_rate is not null
  and (a.retained_students < {{ var('suppression_threshold') }}
       or a.students - a.retained_students < {{ var('suppression_threshold') }})
