{#
  Type 2 slowly changing dimension: one row per student per program spell.
  The raw feed already holds every program change, so the history is rebuilt
  with LEAD() instead of a dbt snapshot. (A snapshot is the right tool when
  the source only shows the current program; see snapshots/.)
#}
with changes as (
    select
        student_id,
        program_id,
        changed_at,
        row_number() over (
            partition by student_id, changed_at order by program_id
        ) as same_day_rank
    from {{ ref('stg_student_program_history') }}
),

deduped as (
    select student_id, program_id, changed_at
    from changes
    where same_day_rank = 1
)

select
    {{ dbt_utils_surrogate_key(['student_id', 'changed_at']) }} as student_program_sk,
    student_id,
    program_id,
    changed_at as valid_from,
    lead(changed_at) over (partition by student_id order by changed_at) as valid_to,
    lead(changed_at) over (partition by student_id order by changed_at) is null as is_current
from deduped
