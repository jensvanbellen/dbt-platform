-- This test is the inverse of the default relationship test in dbt.
-- The default test is adapted to serve the purpose.

{% test no_relationships(model, column_name, field, to) %}

with parent as (
    select {{ field }} as id
    from {{ to }}
),

child as (
    select {{ column_name }} as id
    from {{ model }}
)

select *
from child
where
    id is not null
    and id in (select id from parent)

{% endtest %}
