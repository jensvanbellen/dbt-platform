-- macros/grants/grant_select_permission_group.sql

{% macro grant_select_permission_group(schema_suffix, role_or_group) %}
        create schema if not exists {{ target.schema }}_{{ schema_suffix }};
        grant usage on schema {{ target.schema }}_{{ schema_suffix }} to group {{  role_or_group  }};
        grant select on all tables in schema {{ target.schema }}_{{ schema_suffix }} to group {{  role_or_group  }};
        alter default privileges in schema {{ target.schema }}_{{ schema_suffix }} grant select on tables to group {{  role_or_group  }};

        {% if execute %}
        {{ log("Granted select permissions on " ~ target.schema ~ "_" ~ schema_suffix ~ " to group " ~ role_or_group, info=False) }}
        {% endif %}
{% endmacro %}
