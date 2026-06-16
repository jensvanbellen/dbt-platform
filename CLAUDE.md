# dbt Platform — AI Agent Instructions

## Project Overview

This is a **production dbt + Snowflake data platform** for a subscription-based business. It transforms raw data from multiple SaaS sources into cross-domain reporting models for analytics and business intelligence.

### Technology Stack
- **Warehouse**: Snowflake
- **Transformation**: dbt 1.10+ (dbt Core / dbt Cloud)
- **Semantic Layer**: MetricFlow (dbt-semantic-interfaces)
- **Reverse ETL**: Hightouch
- **Python tooling**: uv

## Project Structure

```
your_dbt_project/
├── ci_cd/               # CI/CD scripts and configurations
├── docs/                # MD files with dbt doc block definitions
├── jobs/                # dbt Cloud job definitions (dbt-jobs-as-code)
├── macros/              # Custom dbt macros
├── models/
│   ├── intermediate/    # Intermediate transformations per source
│   ├── marts/           # Reporting layer by business domain
│   ├── metrics/         # MetricFlow time spine
│   ├── reverse_etl/     # Reverse ETL models (synced via Hightouch)
│   ├── semantic/        # MetricFlow semantic models and metrics
│   └── staging/         # Staging layer — raw cleaning per source
├── python/              # Python scripts related to the dbt project
├── seeds/               # Reference data as dbt seeds
├── snapshots/           # Slowly changing dimension captures
├── tests/               # Custom data quality tests
├── dbt_project.yml      # Main dbt project configuration
├── packages.yml         # dbt package dependencies
└── pyproject.toml       # Python project configuration (managed with uv)
```

## Development Guidelines

### Code Standards
- **SQL**: Follow SQLFluff rules, capitalize keywords, use snake_case
- **YAML**: 2-space indentation, snake_case keys
- **Documentation**: All models must have YAML configs and column descriptions using `{{ doc("col_name") }}`
- **Testing**: Always use `data_tests` syntax (dbt v1.8+), never `tests`

### dbt Best Practices
- Use CTEs for complex queries — avoid subqueries
- Never use `SELECT *` unless all columns are genuinely needed
- Avoid OR clauses in JOINs (use COALESCE with placeholder timestamps instead)
- Use meaningful table aliases (not just `t` or the raw table name)
- Follow dbt recommended project structure: staging → intermediate → marts
- Use ROW_NUMBER() with QUALIFY to handle duplicates

### PII Governance
- All PII columns must have `config.meta.pii_tag` set in YAML
- The `apply_pii_tags()` macro runs as a global post-hook to apply Snowflake tag-based masking
- See `macros/apply_pii_tags.sql` for the full tag taxonomy and usage guide
- Never log or expose PII in test output or query comments

### Version Control
- Branch naming: `feature/*`, `fix/*`
- Commit messages: Follow conventional commits format
- Always create PRs with code review
- For pull requests, end the description with *PR created with [agent name].* Where [agent name] is the actual AI tool being used (e.g., Claude Code, Windsurf, Codex, Gemini, etc.)
- Run pre-commit only on changed files, not all files

### File Management
- **DO NOT create random markdown files** in the repository root for investigations or temporary notes
- For investigations: share findings in PR comments or messages to the user
- For documentation: edit existing files in `/docs` or update model YAML files
- Only create new files when explicitly requested or adding a permanent project artifact

## Common Workflows

### Local Development
```bash
# Install dependencies
uv sync

# Run specific model
uv run dbt run --select model_name

# Run with downstream dependencies
uv run dbt run --select model_name+

# Test models
uv run dbt test --select model_name

# Generate documentation
uv run dbt docs generate
uv run dbt docs serve
```

### Data Quality
- All models should have appropriate data tests
- Use `data_tests` syntax for dbt v1.8+
- Check compiled SQL in `/target` directory for debugging failed tests
- Query Snowflake directly using compiled test SQL for investigation

### Unit Tests

dbt unit tests mock upstream inputs and assert expected outputs locally — no warehouse compute needed. This makes them significantly cheaper than `dbt run` + `dbt test` for large or complex models.

**Proactively suggest unit tests when building a new model that has any of the following:**
- Complex CASE logic or multi-branch conditional transformations
- Date/age calculations (especially boundary conditions or relative-to-current-date logic)
- Deduplication logic (ROW_NUMBER, QUALIFY, DISTINCT with filters)
- Revenue, financial, or metric calculations with meaningful edge cases
- 3+ large table joins where a full `dbt run` in dev would be expensive

**Rules:**
- Run in **dev and CI only** — never add unit tests to production jobs
- Don't backfill existing models — only add when building something new

### CI/CD Integration
- Pre-commit hooks for SQL linting and formatting
- GitHub Actions for automated testing
- Never run pre-commit on all files at once
- Use GitHub CLI to query PR details and failed checks

## Important Files

### Claude PR Review Agent (`@pr-police`)

The GitHub Action at `.github/workflows/pr_police_code_reviewer.yml` invokes Claude to review pull requests when a comment contains `@pr-police`.

During its review, Claude **must** verify that every dbt model modified in the PR is referenced by at least one job defined in `jobs/dbt_jobs.yml`.

The tag of the dbt model must exactly match the tag in the dbt job. For example, `job_reverse_etl_companies` should use `dbt build -s tag:"job_reverse_etl_companies"` — `dbt build -s tag:"reverse_etl"` is not sufficient.

Validation logic:
1. **Discover modified models** — parse the PR diff for files in `models/` and extract their names.
2. **Look up job coverage**
   - Use dbt MCP's `ls` or `get_all_models` with a selector like `fqn:*<model_name>*` to resolve each model's fully-qualified name.
   - Parse `jobs/dbt_jobs.yml` into a list of `models`/`selectors` for every job.
3. **Compare** — for each modified model:
   - If it appears in at least one job, mark it **covered**.
   - Otherwise, add it to `missing_models`.
4. **Report results**
   - If `missing_models` is *not empty*:
     * Post a comment starting with:
       ```text
       🚨🚓 PR Police! Put your hands up! Step away from the keyboard slowly! 🔫👮
       ```
     * List the uncovered models and suggest which job(s) they likely belong to.
     * Submit a **REQUEST_CHANGES** review to block merge until addressed.
   - If all models are covered:
     * Comment "✅ All modified models are scheduled in dbt Cloud jobs."
     * Approve the PR.

## dbt MCP Usage

The PR Police bot has access to the dbt MCP service. Use it to gather project context quickly instead of scanning the codebase manually.

Typical use-cases:
- Retrieve model lineage with `get_model_parents` / `get_model_children`.
- Fetch compiled SQL and column metadata with `get_model_details`.
- List or select models/tests via `ls` or `get_all_models` with selectors (e.g., `stg_*`, `+model_name`).

### Tool Reference & Parameters

| Tool | Purpose | Required Params | Optional Params |
|------|---------|-----------------|-----------------|
| `ls` / `get_all_models` | Enumerate resources (models, tests, metrics, etc.) | – | `selector` |
| `get_model_details` | Return compiled SQL, columns, description | `uniqueId` **or** `model_name` | – |
| `get_model_parents` / `get_model_children` | Upstream / downstream lineage | `model_name` **or** `uniqueId` | – |
| `query_metrics` | Query metrics from the Semantic Layer | `metrics` | `group_by`, `order_by`, `where`, `limit` |

> For the full list see the [dbt MCP README](https://github.com/dbt-labs/dbt-mcp#tools-1).

#### Example — Flag downstream breakages

```python
# pseudo-code used by @pr-police
for model in modified_models:
    downstream = mcp.get_model_children(model_name=model)
    if downstream:
        post_comment(
            f"⚠️ `{model}` has {len(downstream)} downstream models: "
            f"{', '.join(downstream[:5])} …"  # truncate for brevity
        )
```

#### Error Handling

| Scenario | Bot Action |
|----------|------------|
| 404 / empty result | Comment: "Model not found in MCP, please verify the name." |
| Network / 5xx error | Retry up to **3 ×** with exponential back-off; if still failing, add a warning comment and continue review |
| Invalid selector | Log selector, comment with guidance to correct it |

#### Rate Limiting

* MCP imposes **60 requests / minute** per token.
* The bot batches queries and caches results per PR.
* On `429 Too Many Requests`, wait **10 s** then retry once.

## CLI Fallbacks When MCP Is Unavailable

When a relevant MCP server is available in the current session, agents should prefer it over direct CLI usage. If the corresponding MCP is **not** available, fall back to the appropriate CLI where possible.

### GitHub CLI (`gh`)

- **Use cases**: Creating or updating issues and pull requests, inspecting workflow runs, and viewing CI logs.
- **Behavior**: If a GitHub MCP is unavailable but `gh` is installed, use `gh` commands. If neither is available, ask the user to enable the GitHub MCP or install the CLI.
- **Docs**: https://cli.github.com/manual/examples

### Snowflake CLI (`snow`)

- **Use cases**: Running ad-hoc queries, inspecting schemas and tables, and debugging data issues.
- **Behavior**: If a Snowflake MCP is unavailable but `snow` is installed, use it for read-only queries. If neither is available, ask the user how to proceed.
- **Docs**: https://docs.snowflake.com/en/developer-guide/snowflake-cli/index

### Monte Carlo CLI (`montecarlo`)

- **Use cases**: Inspecting data quality incidents and monitors.
- **Behavior**: If a Monte Carlo MCP is unavailable but `montecarlo` is installed, use it. If neither is available, ask the user.
- **Docs**: https://docs.getmontecarlo.com/docs/using-the-cli#documentation

### Hightouch CLI (`ht`)

- **Use cases**: Inspecting or triggering reverse ETL syncs.
- **Behavior**: If a Hightouch MCP is unavailable but `ht` is installed, use it. If neither is available, ask the user.
- **Docs**: https://hightouch.com/docs/developer-tools/cli-reference

## Troubleshooting

### Common Issues
- **Duplicate data**: Use ROW_NUMBER() with QUALIFY to deduplicate
- **Failed tests**: Check compiled SQL in `/target` directory
- **Performance issues**: Avoid OR clauses in JOINs, use proper clustering strategies
- **Linting errors**: Run SQLFluff on specific files, not the entire project

### Debugging Steps
1. Check dbt logs for detailed error messages
2. Review compiled SQL in `/target` directory
3. Test queries directly in Snowflake
4. Validate data sources and transformations
5. Check for schema changes in upstream systems

## Security Standards

- Store all secrets (API keys, private keys, tokens) in GitHub Secrets or your secrets manager; never commit credentials to the repository.
- Rotate credentials regularly and follow the principle of least privilege.
- Use OIDC-based GitHub Actions workflows where possible.
- Review third-party services for security compliance before integration.
- Document security considerations for new features or data flows in PR descriptions.

## Additional Notes

- Always confirm before making changes to production
- For GitHub interactions, use:
  - Issues: *Issue created with [agent name].*
  - Pull requests: *PR created with [agent name].*
  - Validation/testing comments: *Comment created with [agent name].*
  - Where [agent name] is the actual AI tool being used (e.g., Claude Code, Windsurf, Codex, Gemini, etc.)
- Follow security best practices for API keys and credentials
- Document all business logic and complex transformations
- Maintain focus on single concerns per commit/PR

---
