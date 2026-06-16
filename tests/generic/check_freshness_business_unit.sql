{% test check_freshness_business_unit(model, interval) %}

WITH business_units_with_data AS (
    SELECT
        business_unit,
        country,
        MAX(load_date_time) AS latest_load_date_time
    FROM {{ model }}
    GROUP BY business_unit, country
)

SELECT
    business_unit,
    country,
    latest_load_date_time
FROM business_units_with_data
WHERE latest_load_date_time < CURRENT_DATE - INTERVAL '{{ interval }}'
ORDER BY country

{% endtest %}
