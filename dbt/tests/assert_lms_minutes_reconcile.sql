-- The term-level LMS minutes must add up to the daily rows inside term
-- dates. Catches fan-out or dropped rows in the cross-grain join.
with daily as (
    select sum(a.minutes_active) as minutes
    from {{ ref('fct_lms_activity_daily') }} as a
    inner join {{ ref('stg_terms') }} as t
        on a.activity_date between t.term_start_date and t.term_end_date
),
term_level as (
    select sum(minutes_active) as minutes
    from {{ ref('int_lms_activity_by_student_term') }}
)
select *
from daily cross join term_level
where daily.minutes <> term_level.minutes
