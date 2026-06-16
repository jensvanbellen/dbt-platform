-- This is a simple macro which applies the Snowflake Cortex AI TRY_COMPLETE function
-- TRY_COMPLETE will run your LLM prompt, the same as COMPLETE, but will return a NULL value in case of an error
-- This macro further casts the LLM output to a string and trims leading/trailing spaces as needed
{% macro cortex_ai_try_complete(model, prompt) %}

TRIM(
    SNOWFLAKE.CORTEX.TRY_COMPLETE(
        '{{ model }}',
        {{ prompt | safe }}
    )
)::TEXT

{% endmacro %}
