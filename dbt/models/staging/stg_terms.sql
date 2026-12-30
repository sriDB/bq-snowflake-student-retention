select
    term_id,
    cast(term_seq as {{ dbt.type_int() }})  as term_seq,
    term_name,
    cast(start_date as date)                as term_start_date,
    cast(end_date as date)                  as term_end_date
from {{ source('raw', 'terms') }}
