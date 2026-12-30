{#
  Shareable report: first-term retention by program, cohort and
  race/ethnicity, with small-cell and complementary suppression applied.
  Suppressed cells show NULL counts and rates; the flags say why.
#}
with base as (
    select * from {{ ref('agg_retention_by_program_cohort_demo') }}
),

suppressed as (
    {{ suppress_cells('base', 'students', ['program_id', 'cohort_term_id']) }}
)

select
    s.program_id,
    p.program_name,
    s.cohort_term_id,
    s.race_ethnicity,
    case when s.is_primary_suppressed or s.is_complementary_suppressed
         then null else s.students end                          as students,
    case when s.is_primary_suppressed or s.is_complementary_suppressed
         then null
         else {{ suppressed_rate('s.retained_students', 's.students') }}
    end                                                         as retention_rate,
    s.is_primary_suppressed,
    s.is_complementary_suppressed,
    (s.is_primary_suppressed or s.is_complementary_suppressed)  as is_suppressed
from suppressed as s
inner join {{ ref('dim_program') }} as p
    on s.program_id = p.program_id
