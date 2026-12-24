<<<<<<< HEAD

{% macro dim_accounts_dynamic_file_load(file_name) %}

{#{% set pattern = '.*' ~ file_name ~ '_[0-9]{14}[.]txt' %}#}
{% set pattern = '^' ~ file_name ~ '_[0-9]{14}[.]txt$' %}

    {% set copy_sql %}

        COPY INTO DBT_TUTORIAL.PUBLIC.PRE_STAGE_ACCOUNT
        FROM @S3_STAGE
        PATTERN = '{{ pattern }}'
        FILE_FORMAT = (
            FORMAT_NAME = 'MY_CSV_FORMAT'
        )
        ON_ERROR = 'CONTINUE';

    {% endset %}

    {% do log("Starting S3 file loading..." ~ file_name, info=True) %}

    {% set result = run_query(copy_sql) %}

    {% do log("S3 file loading completed." ~ file_name ~copy_sql, info=True) %}

{% endmacro %}
=======

{% macro dim_accounts_dynamic_file_load(file_name) %}

{#{% set pattern = '.*' ~ file_name ~ '_[0-9]{14}[.]txt' %}#}
{% set pattern = '^' ~ file_name ~ '_[0-9]{14}[.]txt$' %}

    {% set copy_sql %}

        COPY INTO DBT_TUTORIAL.PUBLIC.PRE_STAGE_ACCOUNT
        FROM @S3_STAGE
        PATTERN = '{{ pattern }}'
        FILE_FORMAT = (
            FORMAT_NAME = 'MY_CSV_FORMAT'
        )
        ON_ERROR = 'CONTINUE';

    {% endset %}

    {% do log("Starting S3 file loading..." ~ file_name, info=True) %}

    {% set result = run_query(copy_sql) %}

    {% do log("S3 file loading completed." ~ file_name ~copy_sql, info=True) %}

{% endmacro %}
>>>>>>> origin/main
