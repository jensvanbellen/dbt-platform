-- This test is an adaption of the default relationship test in dbt.
-- It allows adding a condition before the relationship test is run.

{% test conditional_relationship(model, column_name, condition ,field, to) %}

WITH parent AS (
    SELECT {{ field }} as id
    FROM {{ to }}
),

child AS (
    SELECT {{ column_name }} AS id
    FROM {{ model }}
    WHERE {{ condition}}
)

SELECT *
FROM child
WHERE
    id IS NOT NULL
    AND id NOT IN (SELECT id FROM parent)

{% endtest %}
