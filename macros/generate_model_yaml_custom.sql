/*
This macro will generate a yaml file with all for a model that has the description parameter filled
for both the model and its columns. The descriptions point towards a docs .md file that should include
the descriptions.

The table description should be called table_<table_name>
The column description should be called col_<column_name>

To run this macro use the following command: dbt run-operation generate_model_yaml_custom --args '{"model_names": ["<model_name>"],"include_data_types":True}'
*/

{% macro generate_column_yaml_custom(column, model_yaml, column_desc_dict, include_data_types, parent_column_name="") %}
    {% if parent_column_name %}
        {% set column_name = parent_column_name ~ "." ~ column.name %}
    {% else %}
        {% set column_name = column.name %}
    {% endif %}

    {% do model_yaml.append('      - name: ' ~ column_name  | lower ) %}
    {% if include_data_types %}
        {% do model_yaml.append('        data_type: ' ~ codegen.data_type_format_model(column)) %}
    {% endif %}
    {% do model_yaml.append('        description: \'{{ doc("col_' ~ column.name | lower ~ '") }}\'' ) %}

    {% do model_yaml.append('') %}

    {% do return(model_yaml) %}
{% endmacro %}

{% macro generate_model_yaml_custom(model_names=[], upstream_descriptions=False, include_data_types=True) %}

    {% set model_yaml=[] %}

    {% do model_yaml.append('version: 2') %}
    {% do model_yaml.append('') %}
    {% do model_yaml.append('models:') %}

    {% if model_names is string %}
        {{ exceptions.raise_compiler_error("The `model_names` argument must always be a list, even if there is only one model.") }}
    {% else %}
        {% for model in model_names %}
            {% do model_yaml.append('  - name: ' ~ model | lower) %}
            {% do model_yaml.append('    description: \'{{ doc("table_' ~ model | lower ~'") }}\'') %}
            {% do model_yaml.append('    columns:') %}

            {% set relation=ref(model) %}
            {%- set columns = adapter.get_columns_in_relation(relation) -%}
            {% set column_desc_dict =  codegen.build_dict_column_descriptions(model) if upstream_descriptions else {} %}

            {% for column in columns %}
                {% set model_yaml = generate_column_yaml_custom(column, model_yaml, column_desc_dict, include_data_types) %}
            {% endfor %}
        {% endfor %}
    {% endif %}

{% if execute %}

    {% set joined = model_yaml | join ('\n') %}
    {{ log(joined, info=True) }}
    {% do return(joined) %}

{% endif %}

{% endmacro %}
