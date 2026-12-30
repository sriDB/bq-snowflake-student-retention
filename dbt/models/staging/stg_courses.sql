select
    course_id,
    program_id,
    course_name,
    cast(credits as {{ dbt.type_int() }}) as credits
from {{ source('raw', 'courses') }}
