{#
  "Every column except these" is written differently per warehouse:
  BigQuery says SELECT * EXCEPT (...), Snowflake and DuckDB say * EXCLUDE (...).
#}
{% macro star_except(columns) -%}
  {{ return(adapter.dispatch('star_except')(columns)) }}
{%- endmacro %}

{% macro bigquery__star_except(columns) -%}
  * except ({{ columns | join(', ') }})
{%- endmacro %}

{% macro default__star_except(columns) -%}
  * exclude ({{ columns | join(', ') }})
{%- endmacro %}
