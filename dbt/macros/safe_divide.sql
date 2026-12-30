{#
  Division that returns NULL instead of failing on a zero denominator.
  Each warehouse has its own native function, so dispatch picks it.
#}
{% macro safe_divide(numerator, denominator) -%}
  {{ return(adapter.dispatch('safe_divide')(numerator, denominator)) }}
{%- endmacro %}

{% macro bigquery__safe_divide(numerator, denominator) -%}
  safe_divide({{ numerator }}, {{ denominator }})
{%- endmacro %}

{% macro snowflake__safe_divide(numerator, denominator) -%}
  div0null({{ numerator }}, {{ denominator }})
{%- endmacro %}

{% macro default__safe_divide(numerator, denominator) -%}
  ({{ numerator }}) / nullif({{ denominator }}, 0)
{%- endmacro %}
