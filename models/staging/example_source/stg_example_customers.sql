{{
    config(
        materialized = 'view',
        tags = ['staging', 'example_source'],
        post_hook = "{{ apply_pii_tags() }}"
    )
}}

WITH source AS (
    SELECT *
    FROM {{ source('source_schema_1', 'customers') }}
),

renamed AS (
    SELECT
        -- Primary key
        id::VARCHAR AS customer_id,

        -- PII fields — tagged via YAML config.meta.pii_tag
        email::VARCHAR AS email_address,
        first_name::VARCHAR AS first_name,
        last_name::VARCHAR AS last_name,
        date_of_birth::DATE AS date_of_birth,

        -- Status & classification
        LOWER(status)::VARCHAR AS subscription_status,
        customer_type::VARCHAR AS customer_type_name,

        -- Geography
        UPPER(country_code)::VARCHAR AS country_code,
        city::VARCHAR AS city,

        -- Timestamps
        created_at::TIMESTAMP_TZ AS created_at,
        updated_at::TIMESTAMP_TZ AS updated_at,
        _fivetran_synced::TIMESTAMP_TZ AS _fivetran_synced

    FROM source
    WHERE _fivetran_deleted IS NULL OR _fivetran_deleted = FALSE
),

-- Deduplicate on primary key, keeping the most recently updated record
deduplicated AS (
    SELECT *
    FROM renamed
    QUALIFY ROW_NUMBER() OVER (
        PARTITION BY customer_id
        ORDER BY updated_at DESC NULLS LAST
    ) = 1
)

SELECT * FROM deduplicated
