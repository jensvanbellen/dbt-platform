{#
  Snowflake-specific override for the payment package select_metadata_columns macro.

  Context:
  - Fivetran payment package introduced a new select_metadata_columns macro
  - The default implementation uses adapter.quote(col) to reference metadata columns
  - This creates case-sensitive column references on Snowflake

  Problem:
  - Staging models extract metadata as unquoted columns
  - Snowflake automatically uppercases unquoted identifiers
  - The default macro quotes them as lowercase
  - This causes "invalid identifier" errors due to case mismatch

  Solution:
  - This override removes the adapter.quote() call for Snowflake
  - Unquoted references allow Snowflake to match columns case-insensitively
  - Preserves all metadata functionality while fixing the identifier resolution
#}

{% macro snowflake__select_metadata_columns(relation_alias, var_name, prefix=None) %}
  {%- set properties = var(var_name, []) -%}
  {%- set prefix = prefix if prefix is not none else relation_alias -%}

  {%- for property in properties -%}
    {%- if property is mapping -%}
      {%- set col = property.alias if property.alias else property.name -%}
    {%- else -%}
      {%- set col = property -%}
    {%- endif -%}

{{ relation_alias }}.{{ col }} as {{ prefix }}_{{ col }},
  {%- endfor -%}
{% endmacro %}
