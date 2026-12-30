select
    s.student_id,
    s.cohort_term_id,
    t.term_seq        as cohort_term_seq,
    t.term_start_date as cohort_start_date,
    s.age_band,
    s.gender,
    s.race_ethnicity,
    s.state,
    s.is_first_generation,
    s.is_pell_eligible,
    s.is_military_affiliated,
    s.enrollment_intensity
from {{ ref('stg_students') }} as s
left join {{ ref('stg_terms') }} as t
    on s.cohort_term_id = t.term_id
