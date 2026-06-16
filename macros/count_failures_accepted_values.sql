{% macro count_failures_accepted_values(schema_name, table_name, column_name) %}

accepted_values_{{ table_name }}_{{ column_name }} AS (

    SELECT
        '{{ table_name }}' AS table_name,
        '{{ column_name }}' AS column_name,
        'accepted_value' AS test_type,
        CAST({{ column_name }} AS VARCHAR) AS value_field,
        CASE
            WHEN {{ column_name }} NOT IN {{ get_accepted_values( column_name ) }}
            THEN count(*) ELSE 0
        END AS n_failures

    FROM {{ schema_name }}.{{ table_name}}
    WHERE {{ column_name }} IS NOT NULL
    GROUP BY
        table_name,
        column_name,
        test_type,
        {{ column_name }},
        value_field

)


{% endmacro %}
