/* -----------------------------------------------------
This is the macro that checks if an email address not a valid email address (true) or it is a valid email (false).

Arguments:
- email: The column with the email addresses as values

Output:
Boolean if the email is not a valid email address.


Usage:
  Example use case:
   email address is test@test.con than the macro returns True

*/ -----------------------------------------------------
{% macro is_email_not_valid(email) %}
CASE
    WHEN REGEXP_SUBSTR( {{ email }}, '@[^.]*') LIKE '%--%' THEN TRUE
    -- TLD not in the IANA root zone (catches typos like .con, .cpm, .rambo while passing .consulting, .amsterdam, etc.)
    WHEN LOWER(REGEXP_SUBSTR( {{ email }}, '\\.(\\w+)$', 1, 1, 'e')) NOT IN (
        SELECT tld FROM {{ ref('valid_tlds') }}
    ) THEN TRUE
    WHEN OCTET_LENGTH( {{ email }}) > LEN( {{ email }}) THEN TRUE
    WHEN CONTAINS(SPLIT_PART( {{ email }}, '@', 1), '$') THEN TRUE
    ELSE FALSE
END
{% endmacro %}
