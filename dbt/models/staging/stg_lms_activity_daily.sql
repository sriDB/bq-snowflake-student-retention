select
    student_id,
    cast(activity_date as date)                   as activity_date,
    cast(logins as {{ dbt.type_int() }})          as logins,
    cast(minutes_active as {{ dbt.type_int() }})  as minutes_active,
    cast(submissions as {{ dbt.type_int() }})     as submissions
from {{ source('raw', 'lms_activity_daily') }}
