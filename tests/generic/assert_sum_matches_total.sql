-- A test that checks the validity of estimated sums.
-- TEST: asserts that an estimated sum (e.g., estimated_worked_hours) for a record on a date
-- matches a given total (e.g., estimated_presence from a reference model).

{% test assert_sum_matches_total (
    model,
    estimated_sum,
    compare_to_reference_value,
    from_reference_model,
    exclude_source_system=''
) %}

WITH table_1 AS (
    SELECT SUM( {{ estimated_sum }} ) AS total_estimated_sum
    FROM {{ model }}
    WHERE
        source_system NOT IN ( '{{exclude_source_system}}' )
),

reference_table AS (
    SELECT SUM( {{ compare_to_reference_value }} ) AS expected_total
    FROM {{ ref(from_reference_model) }}
)

SELECT total_estimated_sum, expected_total, ABS(expected_total-total_estimated_sum) As difference
FROM table_1 , reference_table
HAVING ROUND(expected_total, 2) <> ROUND(total_estimated_sum, 2)

{% endtest %}
