{% macro test_values_in_one_of_two_columns(model, column_name, field) %}
    -- This macro compares two columns.
    -- In each row there should only be a value in one of the two columns, the other should be null.

    select
        count(*)

    from {{ model }}
    where {{ column_name }} is not null and {{ field }} is not null

{% endmacro %}
