select
    cast(student_id as {{ dbt.type_string() }})      as student_id,
    cast(cohort_term_id as {{ dbt.type_string() }})  as cohort_term_id,
    age_band,
    gender,
    race_ethnicity,
    state,
    cast(first_generation as {{ dbt.type_boolean() }})                as is_first_generation,
    cast(pell_eligible as {{ dbt.type_boolean() }})                   as is_pell_eligible,
    cast(military_affiliated as {{ dbt.type_boolean() }})             as is_military_affiliated,
    enrollment_intensity
from {{ source('raw', 'students') }}
