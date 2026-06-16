{#
  ============================================================================
  MACRO: apply_pii_tags
  ============================================================================

  Applies PII classification tags to columns based on YAML metadata.
  Runs as a post-hook after model build. Tags trigger automatic masking
  via Snowflake's tag-based masking policies.

  REPLACES the older apply_masking_policies_on_run_end approach.

  ============================================================================
  USAGE
  ============================================================================

  1. Add pii_tag to columns in your model YAML:

     columns:
       - name: email_address
         config:
           meta:
             pii_tag: pii_email
       - name: subscription_id
         config:
           meta:
             pii_tag: pii_trackers_string

  2. Add post-hook to your model:

     {{ config(post_hook="{{ apply_pii_tags() }}") }}

  ============================================================================
  WHICH TAG TO USE?
  ============================================================================

  ┌─────────────────────┬──────────────────────────────────────────────────────┐
  │ TAG                 │ USE FOR                                              │
  ├─────────────────────┼──────────────────────────────────────────────────────┤
  │ pii_email           │ Email addresses                                      │
  │                     │ → Masked: ********@****.***                          │
  ├─────────────────────┼──────────────────────────────────────────────────────┤
  │ pii_string          │ Personal identity & contact info:                    │
  │                     │   • Names (first, last, full)                        │
  │                     │   • Phone numbers                                    │
  │                     │   • Street addresses, cities, postal codes           │
  │                     │   • Bank accounts, IBAN, payment cards               │
  │                     │   • Government IDs (passport, drivers license)       │
  │                     │   • Demographics (gender, ethnicity, nationality)    │
  │                     │   • IP addresses, IMEI, VIN                          │
  │                     │ → Masked: ********                                   │
  ├─────────────────────┼──────────────────────────────────────────────────────┤
  │ pii_salary          │ Financial/compensation data:                         │
  │                     │   • Salaries, hourly rates                           │
  │                     │   • Salary scales, pay grades                        │
  │                     │ → Masked: ********                                   │
  ├─────────────────────┼──────────────────────────────────────────────────────┤
  │ pii_temporal        │ Sensitive date/time fields:                          │
  │                     │   • Date of birth, year of birth                     │
  │                     │   • Contract start/end dates                         │
  │                     │   • Absence dates (sick leave, etc.)                 │
  │                     │   • Employment service dates                         │
  │                     │ → Masked: 0001-01-01                                 │
  │                     │ → Works with: DATE, DATETIME, TIMESTAMP_TZ           │
  ├─────────────────────┼──────────────────────────────────────────────────────┤
  │ pii_numeric         │ Sensitive numeric fields:                            │
  │                     │   • Age                                              │
  │                     │   • GPS coordinates (latitude, longitude)            │
  │                     │ → Masked: 0 or 0.0                                   │
  │                     │ → Works with: NUMBER, FLOAT                          │
  ├─────────────────────┼──────────────────────────────────────────────────────┤
  │ pii_trackers_string │ Business identifiers (semi-sensitive):               │
  │                     │   • Subscription IDs (UUID)                          │
  │                     │   • Asset/product IDs (UUID)                         │
  │                     │   • Barcodes                                         │
  │                     │   • Serial numbers                                   │
  │                     │ → Masked: ********                                   │
  └─────────────────────┴──────────────────────────────────────────────────────┘

  TAG VALUES (set automatically):
    • HIGHLY CONFIDENTIAL: pii_email, pii_salary
    • CONFIDENTIAL:        pii_string, pii_temporal, pii_numeric
    • INTERNAL:            pii_trackers_string

  ============================================================================
  REQUIREMENTS
  ============================================================================

  - Snowflake tags must exist in YOUR_DATABASE_GOV.TAGS
  - User must have APPLY TAG privileges
  - Model must be table/view/incremental (not ephemeral)

#}

{% macro apply_pii_tags() %}
  {# --------------------------------------------------------------------------
     GUARD: Only run during execution phase (not parsing/compiling).
     -------------------------------------------------------------------------- #}
  {% if execute %}

    {# ==========================================================================
       STEP 1: GET MODEL CONTEXT
       Extract model identifiers needed for the ALTER statement.
       ========================================================================== #}
    {% set model = model %}
    {% set database = model.database | string %}
    {% set schema = model.schema | string %}
    {% set alias = model.alias | string %}  {# The actual object name in Snowflake #}
    {% set materialization = model.config.get('materialized', 'view') %}

    {# ==========================================================================
       STEP 2: CONFIGURATION
       Central configuration for tag resolution and values.
       ========================================================================== #}

    {# ANSI color codes for terminal output #}
    {% set GREEN = '\x1b[92m' %}
    {% set CYAN = '\x1b[96m' %}
    {% set RESET = '\x1b[0m' %}

    {# Prefix for short tag names. Allows users to write 'pii_email' instead of
       the full 'YOUR_DATABASE_GOV.TAGS.PII_EMAIL' path. #}
    {% set default_tag_prefix = 'YOUR_DATABASE_GOV.TAGS.' %}

    {# Tag value map: Maps each tag to its governance classification level.
       These values are applied as the tag's value in Snowflake and are used
       for data governance documentation. Keep in sync with the Snowflake tag map. #}
    {% set tag_value_map = {
      'PII_EMAIL': 'HIGHLY CONFIDENTIAL',
      'PII_SALARY': 'HIGHLY CONFIDENTIAL',
      'PII_STRING': 'CONFIDENTIAL',
      'PII_TRACKERS_STRING': 'INTERNAL',
      'PII_TEMPORAL': 'CONFIDENTIAL',
      'PII_NUMERIC': 'CONFIDENTIAL'
    } %}

    {# Materialization map: Converts dbt materialization types to Snowflake
       object types for the ALTER statement. Snowflake uses TABLE for most
       physical objects (tables, incremental, snapshots, dynamic tables). #}
    {% set materialization_map = {
      "table": "table",
      "view": "view",
      "incremental": "table",
      "snapshot": "table",
      "dynamic_table": "table"
    } %}
    {% set object_type = materialization_map.get(materialization, "table") %}

    {# ==========================================================================
       STEP 3: COLLECT COLUMNS WITH PII TAGS
       Iterate through model columns and find those with pii_tag metadata.
       ========================================================================== #}
    {% set pii_columns = [] %}

    {% for column_name, column_config in model.columns.items() %}
      {# Check if this column has pii_tag metadata defined in config.meta (dbt v1.10+ pattern) #}
      {% set column_meta = column_config.config.get('meta', {}) if column_config.config is defined else {} %}
      {% if column_meta.pii_tag is defined %}
        {% set tag_name = column_meta.pii_tag %}

        {# Add to list for processing #}
        {% do pii_columns.append({
          'column_name': column_name,
          'tag': tag_name
        }) %}
      {% endif %}
    {% endfor %}

    {# Log summary of columns found #}
    {{ log(CYAN ~ "PII Tagging: " ~ RESET ~ "Processing " ~ database ~ "." ~ schema ~ "." ~ alias ~ " (" ~ (pii_columns | length) ~ " columns with PII tags)", info=True) }}

    {# ==========================================================================
       STEP 4: APPLY TAGS TO COLUMNS
       For each column with PII metadata, execute ALTER ... SET TAG statement.
       ========================================================================== #}
    {% if pii_columns | length > 0 %}
      {% for pii_col in pii_columns %}
        {% set column_name = pii_col.column_name %}
        {% set tag_raw = pii_col.tag %}

        {# Resolve tag name: Handle both short names and fully qualified paths.
           Short names are converted to uppercase and prefixed automatically.
           Example: 'pii_email' → 'YOUR_DATABASE_GOV.TAGS.PII_EMAIL' #}
        {% if '.' in tag_raw %}
          {# Fully qualified path provided - just uppercase it #}
          {% set tag = tag_raw | upper %}
          {% set tag_short = (tag_raw.split('.')[-1]) | upper %}
        {% else %}
          {# Short name provided - uppercase and add prefix #}
          {% set tag_short = tag_raw | upper %}
          {% set tag = default_tag_prefix ~ tag_short %}
        {% endif %}

        {# Look up the tag value from central config. Empty string if not found. #}
        {% set tag_value = tag_value_map.get(tag_short, '') %}

        {# Build the Snowflake ALTER statement to apply the tag.
           This sets the tag on the column with its governance value. #}
        {% set alter_sql %}
          ALTER {{ object_type | upper }} {{ database }}.{{ schema }}.{{ alias }}
          MODIFY COLUMN {{ column_name }}
          SET TAG {{ tag }} = '{{ tag_value }}'
        {% endset %}

        {# Log which tag is being applied #}
        {{ log("  → Applying tag " ~ GREEN ~ tag ~ RESET ~ " to column " ~ CYAN ~ column_name ~ RESET ~
               ((" with value '" ~ tag_value ~ "'") if tag_value else ""),
               info=True) }}

        {# Execute the ALTER statement against Snowflake #}
        {% do run_query(alter_sql) %}
      {% endfor %}

      {# Log completion summary #}
      {{ log(GREEN ~ "PII Tagging: Completed" ~ RESET ~ " for " ~ alias ~ " (" ~ (pii_columns | length) ~ " tags applied)", info=True) }}
    {% endif %}

  {% endif %}
{% endmacro %}
