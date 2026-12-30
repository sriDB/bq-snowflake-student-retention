-- Fails if any published cell shows fewer students than the threshold.
select *
from {{ ref('rpt_retention_by_program_cohort') }}
where students is not null
  and students < {{ var('suppression_threshold') }}
