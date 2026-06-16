
/*
-- macros/dw_cleanup/drop_schemas_with_prefix.sql
This macro drops schemas with a specific prefix across all databases in the account.

Searches IN ACCOUNT so schemas in both YOUR_DATABASE_STG and YOUR_DATABASE_PRD are cleaned up.
Snowflake SHOW SCHEMAS columns (0-indexed): 1=name, 4=database_name.

Args:
    schema_prefix: the schema prefix to match (e.g. 'dbt_cloud_pr_')

Example:
    {{ drop_schemas_with_prefix('dbt_cloud_pr_') }}

*/

{% macro drop_schemas_with_prefix(schema_prefix) %}

    {% set schema_query %}
    SHOW schemas LIKE '{{ schema_prefix }}%' IN ACCOUNT
    {% endset %}

    {% if execute %}
    {{log("get results", info=True)}}
    {% set results = run_query(schema_query) %}
    {{log(results, info=True)}}
    {% set schema_names = results.columns[1].values() %}
    {% set db_names = results.columns[4].values() %}
    {% else %}
    {% set schema_names = [] %}
    {% set db_names = [] %}
    {% endif %}

    {% for i in range(schema_names | length) %}
    {% set schema = schema_names[i] %}
    {% set db = db_names[i] %}
    {% set query %}
      {{ log("Dropping: " ~ db ~ "." ~ schema , info=True) }}
      DROP SCHEMA {{ db }}.{{ schema }} CASCADE;
    {% endset %}

    {% do run_query(query) %}
    {% endfor %}

{% endmacro %}
