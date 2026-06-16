{% macro test_unique_percentage(model) %}

{% set column_name = kwargs.get('column_name', kwargs.get('arg')) %}
{% set at_least = kwargs.get('at_least', kwargs.get('arg')) %}
{% set at_most = kwargs.get('at_most', kwargs.get('arg', 1)) %}

with validation as (
select cast(count(distinct {{ column_name }}) as numeric) as unique_value,
       cast(count(*) as numeric) as total,
       cast(unique_value / total as numeric (18,3)) as result
from {{ model }}
),

validation_unique as (
select
  result
from validation
where result < {{ at_least }} or result > {{ at_most }}

)

select
  *
from validation_unique


{% endmacro %}
