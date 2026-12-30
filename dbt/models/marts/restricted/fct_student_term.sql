{#
  One row per student per term they enrolled in. This is row-level education
  data, so it lives in the restricted schema; only suppressed aggregates go
  to reporting.
#}
{{ config(
    partition_by=({'field': 'term_start_date', 'data_type': 'date', 'granularity': 'month'}
                  if target.type == 'bigquery' else none),
    cluster_by=['program_id', 'term_id']
) }}

with terms as (
    select * from {{ ref('stg_terms') }}
),

enrolled as (
    select e.*, t.term_seq, t.term_start_date
    from {{ ref('int_enrollment_by_student_term') }} as e
    inner join terms as t on e.term_id = t.term_id
),

program_at_term as (
    -- Program as of the first day of the term, from the SCD2 dimension.
    select
        e.student_id,
        e.term_id,
        p.program_id
    from enrolled as e
    inner join {{ ref('dim_student_program_scd2') }} as p
        on e.student_id = p.student_id
       and e.term_start_date >= p.valid_from
       and (p.valid_to is null or e.term_start_date < p.valid_to)
),

max_term as (
    select max(term_seq) as last_term_seq from terms
)

select
    e.student_id,
    e.term_id,
    e.term_seq,
    e.term_start_date,
    pt.program_id,
    e.courses_attempted,
    e.credits_attempted,
    e.credits_earned,
    e.courses_withdrawn,
    e.term_gpa,
    coalesce(a.active_days, 0)     as lms_active_days,
    coalesce(a.minutes_active, 0)  as lms_minutes_active,
    coalesce(a.submissions, 0)     as lms_submissions,
    e.term_seq - ds.cohort_term_seq + 1 as term_number_in_program,
    -- Retained = enrolled again in the very next term. Unknown for the last
    -- term in the data, because the next term has not happened yet.
    case
        when e.term_seq = mt.last_term_seq then null
        when nxt.student_id is not null then true
        else false
    end as is_retained_next_term
from enrolled as e
cross join max_term as mt
left join program_at_term as pt
    on e.student_id = pt.student_id and e.term_id = pt.term_id
left join {{ ref('int_lms_activity_by_student_term') }} as a
    on e.student_id = a.student_id and e.term_id = a.term_id
left join {{ ref('dim_student') }} as ds
    on e.student_id = ds.student_id
left join enrolled as nxt
    on e.student_id = nxt.student_id and nxt.term_seq = e.term_seq + 1
