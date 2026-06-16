{{
    config(
        materialized = 'table',
        tags = ['marts', 'example_domain', 'job_example_domain'],
        post_hook = "{{ apply_pii_tags() }}"
    )
}}

WITH customers AS (
    SELECT *
    FROM {{ ref('stg_example_customers') }}
),

subscriptions AS (
    SELECT
        customer_id,
        COUNT(*) AS total_subscriptions,
        MIN(created_at) AS first_subscription_date,
        MAX(created_at) AS latest_subscription_date,
        SUM(CASE WHEN status = 'active' THEN 1 ELSE 0 END) AS active_subscription_count
    FROM {{ ref('stg_example_subscriptions') }}
    GROUP BY customer_id
),

orders AS (
    SELECT
        customer_id,
        COUNT(*) AS total_orders,
        SUM(amount_usd) AS total_revenue_usd,
        MAX(ordered_at) AS last_order_date
    FROM {{ ref('stg_example_orders') }}
    GROUP BY customer_id
),

final AS (
    SELECT
        -- Customer identity
        customers.customer_id,
        customers.email_address,
        customers.first_name,
        customers.last_name,

        -- Status
        customers.subscription_status,
        customers.customer_type_name,

        -- Geography
        customers.country_code,
        customers.city,

        -- Subscription metrics
        COALESCE(subscriptions.total_subscriptions, 0) AS total_subscriptions,
        subscriptions.first_subscription_date,
        subscriptions.latest_subscription_date,
        COALESCE(subscriptions.active_subscription_count, 0) AS active_subscription_count,

        -- Revenue metrics
        COALESCE(orders.total_orders, 0) AS total_orders,
        COALESCE(orders.total_revenue_usd, 0) AS total_revenue_usd,
        orders.last_order_date,

        -- Lifecycle flags
        CASE
            WHEN orders.last_order_date >= CURRENT_DATE - 90
            THEN TRUE
            ELSE FALSE
        END AS is_active_last_90_days,

        -- Metadata
        customers.created_at,
        customers.updated_at

    FROM customers
    LEFT JOIN subscriptions USING (customer_id)
    LEFT JOIN orders USING (customer_id)
)

SELECT * FROM final
