{% macro test_not_relationships(model, to, field) %}

{% set column_name = kwargs.get('column_name', kwargs.get('from')) %}


select *
from (
    select {{ column_name }} as id from {{ model }}
) as child

inner join (
    select {{ field }} as id from {{ to }}
) as parent on parent.id = child.id


{% endmacro %}
