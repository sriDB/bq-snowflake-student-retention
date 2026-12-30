{#
  Unsuppressed counts at the finest published grain: program x cohort x
  race/ethnicity, for each student's first term. Restricted: these counts
  include small cells.
#}
with first_term as (
    select f.*
    from {{ ref('fct_student_term') }} as f
    where f.term_number_in_program = 1
      and f.is_retained_next_term is not null
)

select
    f.program_id,
    d.cohort_term_id,
    d.race_ethnicity,
    count(*)                                                   as students,
    sum(case when f.is_retained_next_term then 1 else 0 end)  as retained_students
from first_term as f
inner join {{ ref('dim_student') }} as d
    on f.student_id = d.student_id
group by f.program_id, d.cohort_term_id, d.race_ethnicity
