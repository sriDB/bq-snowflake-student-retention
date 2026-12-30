{#
  In production the student system only exposes the current record, so a
  dbt snapshot keeps the Type 2 history of changes (enrollment intensity,
  military affiliation, and so on) between runs.
#}
{% snapshot snap_students %}
{{ config(
    target_schema='snapshots',
    unique_key='student_id',
    strategy='check',
    check_cols=['enrollment_intensity', 'is_military_affiliated', 'is_pell_eligible'],
    hard_deletes='invalidate'
) }}
select * from {{ ref('stg_students') }}
{% endsnapshot %}
