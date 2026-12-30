{#
  Small stand-in for dbt_utils.generate_surrogate_key, so the project has no
  package dependency. md5 exists on all three warehouses; BigQuery's returns
  BYTES, so it is hex-encoded there.
#}
{% macro dbt_utils_surrogate_key(columns) -%}
  {%- set parts = [] -%}
  {%- for c in columns -%}
    {%- do parts.append("coalesce(cast(" ~ c ~ " as " ~ dbt.type_string() ~ "), '_null_')") -%}
  {%- endfor -%}
  {{ return(adapter.dispatch('surrogate_key_hash')(parts | join(" || '|' || "))) }}
{%- endmacro %}

{% macro bigquery__surrogate_key_hash(expr) -%}
  to_hex(md5({{ expr }}))
{%- endmacro %}

{% macro default__surrogate_key_hash(expr) -%}
  md5({{ expr }})
{%- endmacro %}
