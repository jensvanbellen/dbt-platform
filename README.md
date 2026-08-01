# dbt Platform

Production dbt + Snowflake data platform for a subscription-based business. Transforms raw SaaS source data into cross-domain reporting models, a MetricFlow semantic layer, and reverse ETL syncs.

## Stack

- **dbt 1.10+** on Snowflake (dbt Cloud + dbt Core CLI via uv)
- **MetricFlow** semantic layer with cross-domain metrics (HR, Finance, Operations)
- **Hightouch** reverse ETL — warehouse-to-CRM data activation
- **Monte Carlo** data observability
- **Fivetran** source integrations (HubSpot, Stripe, Jira, ad platforms)

## Highlights

### Custom Macro Suite (`macros/`)
- **`apply_pii_tags.sql`** — Crown jewel: post-hook macro that reads `pii_tag` metadata from column YAML and issues `ALTER ... SET TAG` statements against Snowflake's tag-based masking system. Replaces the older policy-per-model approach with a single, centrally-governed macro.
- **`cortex_ai_try_complete.sql`** — Thin wrapper around `SNOWFLAKE.CORTEX.TRY_COMPLETE` for inline AI enrichment inside dbt models.
- **Custom test suite** — `test_not_null_percentage`, `test_unique_percentage`, `test_null_where`, `test_not_relationships`, `test_values_in_one_of_two_columns`, and more.
- **`payment_overrides/`** — Snowflake-specific overrides for Fivetran Stripe package macros (case-sensitivity fix for metadata column resolution).
- **`generate_model_yaml_custom.sql`** — YAML scaffold generator using `codegen` + `doc()` blocks.

### MetricFlow Semantic Layer (`models/semantic/`, `models/metrics/`)
- Human Resources domain: headcount, absence rate, sickness rate, FTE (worked and paid), tenure, turnover, time-to-hire, active openings.
- Ratio metrics, filtered simple metrics, and cross-model dimensions — all queryable via the dbt Semantic Layer API.

### AI-Native Development (`CLAUDE.md`, `.github/workflows/pr_police_code_reviewer.yml`)
- `@pr-police`: GitHub Action that invokes Claude as a PR reviewer. Validates that every modified model is covered by a dbt Cloud job (using the dbt MCP), posts structured review comments, and requests changes or approves based on coverage.
- `CLAUDE.md` / `AGENTS.md`: detailed agent instructions for any AI coding assistant working in this repo.

### Full Layered Architecture
```
staging → intermediate → marts → semantic / metrics → reverse ETL (Hightouch)
```
- Staging: source cleaning, deduplication, PII tagging
- Marts: business-domain reporting tables (materialized as tables)
- Reverse ETL: dbt contract-enforced models synced back to CRM/ad platforms

## Local Setup

```bash
# Install Python dependencies (requires uv)
uv sync

# Install dbt packages
uv run dbt deps

# Run a model
uv run dbt run --select stg_example_customers

# Run tests
uv run dbt test --select stg_example_customers

# Serve docs
uv run dbt docs generate && uv run dbt docs serve
```

Configure your Snowflake credentials in `~/.dbt/profiles.yml` targeting `YOUR_SNOWFLAKE_ACCOUNT`.

## License

Licensed under the [Apache License 2.0](LICENSE). See [NOTICE](NOTICE) for
copyright information.
