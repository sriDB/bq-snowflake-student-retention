select
    student_id,
    term_id,
    count(*)                                                        as courses_attempted,
    sum(credits_attempted)                                          as credits_attempted,
    sum(case when enrollment_status = 'Completed' then credits_attempted else 0 end)
                                                                    as credits_earned,
    sum(case when enrollment_status = 'Withdrawn' then 1 else 0 end) as courses_withdrawn,
    {{ safe_divide(
        "sum(case when grade_points is not null then grade_points * credits_attempted end)",
        "sum(case when grade_points is not null then credits_attempted end)"
    ) }}                                                            as term_gpa
from {{ ref('stg_enrollments') }}
group by student_id, term_id
