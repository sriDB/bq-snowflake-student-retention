select
    student_id,
    term_id,
    course_id,
    cast(credits_attempted as {{ dbt.type_int() }})   as credits_attempted,
    cast(grade_points as {{ dbt.type_float() }})      as grade_points,
    status                                            as enrollment_status
from {{ source('raw', 'enrollments') }}
