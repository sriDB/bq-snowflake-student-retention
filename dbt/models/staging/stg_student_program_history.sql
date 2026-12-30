select
    student_id,
    program_id,
    cast(changed_at as date) as changed_at
from {{ source('raw', 'student_program_history') }}
