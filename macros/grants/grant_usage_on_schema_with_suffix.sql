/*
-- macros/grants/grant_usage_on_schema_with_suffix.sql
This macro grants usage privileges to a specific schema with indicated suffix to a user or role.

Args:
    schema_suffix: the schema suffix that comes after the target schema
    user_or_role: user or role to give usage to. If you want to give usage to a role,
        add 'role ' in front of role name.

Example:
    Granting usage privileges to user 'analyst' to schema_suffix 'reporting': grant_usage_on_schema_with_suffix('reporting', 'analyst')
    Granting usage privileges to role 'data_consumers' to schema_suffix 'metrics': grant_usage_on_schema_with_suffix('metrics', 'role data_consumers')

*/

{% macro grant_usage_on_schema_with_suffix(schema_suffix, user_or_role) %}
        grant usage on schema {{ target.schema }}_{{ schema_suffix }} to {{  user_or_role  }};

        {% if execute %}
        {{ log("Granted usage privileges on " ~ target.schema ~ "_" ~ schema_suffix ~ " to " ~ user_or_role, info=False) }}
        {% endif %}
{% endmacro %}
