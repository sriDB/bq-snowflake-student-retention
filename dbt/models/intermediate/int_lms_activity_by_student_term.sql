{#
  LMS activity arrives one row per student per day. Enrollment is one row per
  student per course per term. To compare them, the daily rows are rolled up
  to the term grain first, by matching each day to the term whose dates
  contain it. Joining the two raw grains directly would multiply rows.
#}
select
    a.student_id,
    t.term_id,
    count(*)                    as active_days,
    sum(a.logins)               as logins,
    sum(a.minutes_active)       as minutes_active,
    sum(a.submissions)          as submissions,
    min(a.activity_date)        as first_activity_date,
    max(a.activity_date)        as last_activity_date
from {{ ref('fct_lms_activity_daily') }} as a
inner join {{ ref('stg_terms') }} as t
    on a.activity_date between t.term_start_date and t.term_end_date
group by a.student_id, t.term_id
