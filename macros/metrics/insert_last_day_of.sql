/*
    @precondition: Input must be the name of the date dimension
    @postcondition: Output will be lines of the last day of time levels
 */

{% macro insert_last_day_of(date_name) %}
    {%set time_levels = ['week', 'month', 'year'] %}

    {% for time_level in time_levels %}
        CASE
            WHEN DATE({{ date_name}}) = {{ last_day(date_name,  time_level)}} THEN 1
            ELSE 0
        END AS last_day_of_{{ time_level }}
    {% if not loop.last%}, {%endif%}
    {% endfor %}

{% endmacro %}
