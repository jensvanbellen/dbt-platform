{% macro test_null_where(model, condition, column_name) %}
    -- This macro checks if values are null with a certain condition

    select
        *

    from {{ model }}
    where {{ condition }} and {{ column_name }} is not null

{% endmacro %}
