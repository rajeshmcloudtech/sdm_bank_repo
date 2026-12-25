
{% macro dim_channel_dynamic_file_insert(file_name) %}

{#{% set pattern = '.*' ~ file_name ~ '_[0-9]{14}[.]txt' %}#}
{% set pattern = '^' ~ file_name ~ '_[0-9]{14}[.]txt$' %}

{% set truncate_stage_channel %}
truncate table stage_channel;

{% endset %}
{% set v_truncate_stage_channel=run_query(truncate_stage_channel) %}

    {% set copy_sql %}

        COPY INTO DBT_TUTORIAL.PUBLIC.STAGE_CHANNEL
        FROM @S3_STAGE
        PATTERN = '{{ pattern }}'
        FILE_FORMAT = (
            FORMAT_NAME = 'MY_CSV_FORMAT'
        )
        ON_ERROR = 'CONTINUE';

    {% endset %}

    {% do log("Starting S3 file loading..." ~ file_name, info=True) %}

    {% set result = run_query(copy_sql) %}

    {% do log("S3 file loading completed." ~ file_name ~ copy_sql, info=True) %}


    {% set truncate_stage_channel_derived %}

        TRUNCATE TABLE STAGE_CHANNEL_DERIVED;

    {% endset %}

    {% set v_truncate_stage_channel_derived = run_query(truncate_stage_channel_derived) %}


    {% set insert_into_stage_channel_derived %}

        INSERT INTO STAGE_CHANNEL_DERIVED
        (
            CHANNEL_SK,
            CHANNEL_ID,
            CHANNEL_CODE,
            CHANNEL_NAME,
            CHANNEL_CATEGORY,
            PAYMENT_RAIL,
            IS_DIGITAL,
            IS_ACTIVE,
            CREATED_AT,
            UPDATED_AT,
            PROCESSED_AT
        )

        WITH TRANSFORMED_DATA AS
        (
            SELECT
                CHANNEL_SK,
                TRIM(CHANNEL_ID) AS CHANNEL_ID,
                UPPER(TRIM(CHANNEL_CODE)) AS CHANNEL_CODE,
                INITCAP(TRIM(CHANNEL_NAME)) AS CHANNEL_NAME,
                UPPER(TRIM(CHANNEL_CATEGORY)) AS CHANNEL_CATEGORY,
                UPPER(TRIM(PAYMENT_RAIL)) AS PAYMENT_RAIL,
                TRY_TO_BOOLEAN(IS_DIGITAL) AS IS_DIGITAL,
                TRY_TO_BOOLEAN(IS_ACTIVE) AS IS_ACTIVE,
                TRY_TO_TIMESTAMP_NTZ(TO_VARCHAR(CREATED_AT)) AS CREATED_AT,
                TRY_TO_TIMESTAMP_NTZ(TO_VARCHAR(UPDATED_AT)) AS UPDATED_AT

            FROM STAGE_CHANNEL
        ),

        VALIDATED_DATA AS
        (
            SELECT *
            FROM TRANSFORMED_DATA

            WHERE CHANNEL_ID IS NOT NULL
              AND CHANNEL_CODE IS NOT NULL
              AND CHANNEL_NAME IS NOT NULL
              AND CHANNEL_CATEGORY IS NOT NULL
              AND PAYMENT_RAIL IS NOT NULL
              AND IS_DIGITAL IS NOT NULL
              AND IS_ACTIVE IS NOT NULL
        ),

        DEDUPLICATED_DATA AS
        (
            SELECT *
            FROM VALIDATED_DATA

            QUALIFY ROW_NUMBER() OVER
            (
                PARTITION BY CHANNEL_ID
                ORDER BY UPDATED_AT DESC,
                         CREATED_AT DESC
            ) = 1
        )

        SELECT
            CHANNEL_SK,
            CHANNEL_ID,
            CHANNEL_CODE,
            CHANNEL_NAME,
            CHANNEL_CATEGORY,
            PAYMENT_RAIL,
            IS_DIGITAL,
            IS_ACTIVE,
            CREATED_AT,
            UPDATED_AT,
            CURRENT_TIMESTAMP()::TIMESTAMP_NTZ

        FROM DEDUPLICATED_DATA;

    {% endset %}

    {% set v_stage_channel_derived = run_query(insert_into_stage_channel_derived) %}


    {% set delete_dim_channel %}

        DELETE FROM DIM_CHANNEL

        WHERE CHANNEL_ID IN
        (
            SELECT CHANNEL_ID
            FROM STAGE_CHANNEL_DERIVED
        );

    {% endset %}

    {% set v_delete_dim_channel = run_query(delete_dim_channel) %}


    {% set insert_dim_channel %}

        INSERT INTO DIM_CHANNEL
        (
            CHANNEL_SK,
            CHANNEL_ID,
            CHANNEL_CODE,
            CHANNEL_NAME,
            CHANNEL_CATEGORY,
            PAYMENT_RAIL,
            IS_DIGITAL,
            IS_ACTIVE,
            CREATED_AT,
            UPDATED_AT,
            DW_CREATED_AT,
            DW_UPDATED_AT
        )

        SELECT
            CHANNEL_SK,
            CHANNEL_ID,
            CHANNEL_CODE,
            CHANNEL_NAME,
            CHANNEL_CATEGORY,
            PAYMENT_RAIL,
            IS_DIGITAL,
            IS_ACTIVE,
            CREATED_AT,
            UPDATED_AT,
            CURRENT_TIMESTAMP()::TIMESTAMP_NTZ,
            CURRENT_TIMESTAMP()::TIMESTAMP_NTZ

        FROM STAGE_CHANNEL_DERIVED;

    {% endset %}

    {% set v_insert_dim_channel = run_query(insert_dim_channel) %}


    {% set archive_file %}

        COPY FILES INTO @S3_STAGE/Archived_Files/
        FROM @S3_STAGE/
        PATTERN = '{{ pattern }}'
        DETAILED_OUTPUT = TRUE;

    {% endset %}

    {% do log("Starting channel file archival...", info=True) %}

    {% set v_archive_file = run_query(archive_file) %}

    {% do log("Channel file archival completed.", info=True) %}

{% endmacro %}
