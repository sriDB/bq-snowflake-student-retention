select
    program_id,
    program_name,
    school,
    degree_level
from {{ source('raw', 'programs') }}
