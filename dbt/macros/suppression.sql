{#
  Small-cell suppression for published student counts.

  FERPA lets a school publish aggregate statistics only when no student can be
  identified from them. A common rule is to hide any cell with fewer than
  `threshold` students. Hiding one cell is not enough when a total is also
  shown: the hidden value can be worked out by subtraction. So when a group
  has exactly one hidden cell, the next smallest cell in that group is hidden
  too (complementary suppression).

  suppress_cells() expects a relation/CTE with:
    - one row per published cell
    - `n_col`: the cell's student count
    - `group_cols`: the columns that define a group whose cells add up to a
      published total (for example program + cohort when the cells are
      demographic groups)
  It adds:
    - is_primary_suppressed, is_complementary_suppressed
#}
{% macro suppress_cells(relation, n_col, group_cols, threshold=none) %}
  {%- set k = threshold if threshold is not none else var('suppression_threshold') -%}
  {%- set grp = group_cols | join(', ') -%}
  with flagged as (
    select
      *,
      {{ n_col }} < {{ k }} as is_primary_suppressed
    from {{ relation }}
  ),
  ranked as (
    select
      *,
      sum(case when is_primary_suppressed then 1 else 0 end)
        over (partition by {{ grp }}) as primary_in_group,
      count(*) over (partition by {{ grp }}) as cells_in_group,
      row_number() over (
        partition by {{ grp }}
        order by case when is_primary_suppressed then 1 else 0 end, {{ n_col }}
      ) as rank_unsuppressed_smallest_first
    from flagged
  )
  select
    {{ star_except(['primary_in_group', 'cells_in_group', 'rank_unsuppressed_smallest_first']) }},
    (
      not is_primary_suppressed
      and primary_in_group = 1
      and cells_in_group > 1
      and rank_unsuppressed_smallest_first = 1
    ) as is_complementary_suppressed
  from ranked
{% endmacro %}

{#
  Hide a rate when either side of it is a small count. A 97% retention rate
  over 40 students says that one student left, which is a disclosure.
#}
{% macro suppressed_rate(numerator, denominator, threshold=none) -%}
  {%- set k = threshold if threshold is not none else var('suppression_threshold') -%}
  case
    when {{ denominator }} < {{ k }} then null
    when {{ numerator }} < {{ k }} then null
    when ({{ denominator }} - {{ numerator }}) < {{ k }} then null
    else round({{ safe_divide(numerator, denominator) }}, 3)
  end
{%- endmacro %}
