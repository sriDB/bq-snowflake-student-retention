{#
  Program-level totals across all cohorts and groups, with the same
  threshold. There is no published total above these rows, so no
  complementary step is needed.
#}
with base as (
    select
        program_id,
        sum(students)          as students,
        sum(retained_students) as retained_students
    from {{ ref('agg_retention_by_program_cohort_demo') }}
    group by program_id
)

select
    b.program_id,
    p.program_name,
    p.school,
    case when b.students < {{ var('suppression_threshold') }} then null else b.students end as students,
    {{ suppressed_rate('b.retained_students', 'b.students') }} as retention_rate
from base as b
inner join {{ ref('dim_program') }} as p
    on b.program_id = p.program_id
