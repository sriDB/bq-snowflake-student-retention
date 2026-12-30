select
    note_id,
    student_id,
    cast(note_date as date) as note_date,
    note_text
from {{ source('raw', 'advising_notes') }}
