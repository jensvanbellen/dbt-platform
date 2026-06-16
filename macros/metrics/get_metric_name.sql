/*
    @precondition: Input must be a metric name ending with a '_' + suffix
    @postcondition: Output will be a metric name without a suffix

    The input is the file_name, such as 'actions.sql', 'cancelled_dropoff_count_day.sql', 'repair_rolling_sum_window' and 'l1_repair_ratio_day.sql'.
    This macro returns the file_name without the time_level part. It outputs the only the metric_name.

 */
{% macro get_metric_name(file_name) %}
  {% set suffix_list = ['day', 'week', 'month', 'year', 'days', 'days', 'weeks', 'months', 'years', 'window'] %}

    {%- for suffix in suffix_list -%}
          /* If there has been a change in the name, it means that is was that particular suffix -> return output*/
        {% if file_name.replace('_' + suffix, '') != file_name %}
            {{ return(file_name.replace('_'  + suffix, '')) }}
        {%- endif -%}
    {%- endfor -%}

    {{return(file_name)}}

{% endmacro %}
