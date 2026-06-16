/*
    @precondition: Input must be an expression which includes all the metrics and the general expression_string
    @postcondition: Output will be string containing where value. The string is one or more metrics not equal to zero.


    This macro will return the where_value which sets all metric not equal to zero, independent of whether there is only one macro or there are multiple macros.
    The input is the metric name and the expression string.
    The macro returns the where_value in where = < where_value >.

 */
{% macro get_where_statement(metric_name, metric) %}

    {% set ns = namespace()%}
    {% set my_string = metric  %}
    {% set s3_path_pattern = 'nvl|\(|(?!2)\d|\*|\+|,|\/|\)|\(|\.|\-|\%' %}
    {% set re = modules.re %}
    {% set cleaned_string = re.sub(s3_path_pattern, '', my_string) %}
    {% set metric_list = cleaned_string.split()|unique|list%}

    {% set ns.where_statement =  metric_name + ' <> 0' %}

    {%- if metric_list|length > 1 -%}
        {%- for single_metric in metric_list -%}
            {% set ns.where_statement = ns.where_statement + ' or ' + single_metric + ' <> 0 ' %}
        {%- endfor -%}
    {# 'Add a quotation mark if there are no metrics' #}
    {%- else -%}
        {% set ns.where_statement =  metric_name + ' <> 0' %}
    {%- endif -%}


    {{return(ns.where_statement)}}

{% endmacro %}
