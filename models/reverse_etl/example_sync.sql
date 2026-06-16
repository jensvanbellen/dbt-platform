{{
    config(
        materialized = 'table',
        tags = ['reverse_etl', 'job_reverse_etl_crm_sync'],
        -- Contracts enforce schema stability for downstream Hightouch syncs.
        -- Any column removal or type change will cause a build failure before
        -- data reaches the destination system.
        contract = {"enforced": true}
    )
}}

{#
  Reverse ETL model: CRM Customer Sync
  =====================================
  Purpose:
    Syncs enriched customer data from the data warehouse back to the CRM system
    via Hightouch. This provides the CRM with warehouse-computed attributes that
    are not natively available there (e.g., lifetime value, churn risk score).

  Destination: CRM Contact object
  Sync key: email_address (must be unique and non-null)
  Hightouch sync: crm_contact_enrichment (defined in reverse-etl repo)

  Constraints:
    - All columns must be stable (names + types) — enforced by dbt contract above.
    - No PII beyond what the CRM already holds (email is the join key).
    - Hightouch reads this table on a schedule; do not break column contracts.
#}

WITH customers AS (
    SELECT *
    FROM {{ ref('mart_customers') }}
    WHERE subscription_status IN ('active', 'paused')
),

enriched AS (
    SELECT
        -- Sync key (must match CRM identifier)
        email_address,

        -- Computed attributes to enrich the CRM
        customer_id,
        subscription_status,
        country_code,
        total_subscriptions,
        active_subscription_count,
        total_revenue_usd,
        total_orders,
        is_active_last_90_days,
        first_subscription_date,
        last_order_date,

        -- Segment for marketing automation
        CASE
            WHEN total_revenue_usd >= 1000 AND active_subscription_count >= 1 THEN 'high_value'
            WHEN total_revenue_usd >= 250 THEN 'mid_value'
            ELSE 'low_value'
        END AS customer_segment,

        -- Churn risk flag (simple heuristic — replace with ML score if available)
        CASE
            WHEN subscription_status = 'paused' AND last_order_date < CURRENT_DATE - 60
            THEN TRUE
            ELSE FALSE
        END AS is_churn_risk,

        -- Metadata for audit
        CURRENT_TIMESTAMP AS synced_at

    FROM customers
)

SELECT * FROM enriched
