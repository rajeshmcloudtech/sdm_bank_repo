

{% macro dim_accounts_dynamic_file_insert(file_name) %}

{#{% set pattern = '.*' ~ file_name ~ '_[0-9]{14}[.]txt' %}#}
{% set pattern = '^' ~ file_name ~ '_[0-9]{14}[.]txt$' %}

    {% set copy_sql %}

        COPY INTO DBT_TUTORIAL.PUBLIC.STAGE_ACCOUNT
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

{% set truncate_stage_account_derived %}

truncate table stage_account_derived ;

{% endset %}

{% set v_truncate_stage_account_derived =run_query(truncate_stage_account_derived) %} 

{% set insert_into_stage_account_derived %}


    INSERT INTO STAGE_ACCOUNT_DERIVED
    (
        ACCOUNT_SK,
        ACCOUNT_ID,
        CUSTOMER_SK,
        BRANCH_SK,
        PRODUCT_SK,
        ACCOUNT_NUMBER_MASKED,
        ACCOUNT_TYPE,
        ACCOUNT_STATUS,
        CURRENCY_CODE,
        OPEN_DATE,
        CLOSE_DATE,
        INTEREST_RATE_PCT,
        OVERDRAFT_LIMIT_AMT,
        IS_JOINT_ACCOUNT,
        EFFECTIVE_FROM_TS,
        EFFECTIVE_TO_TS,
        IS_CURRENT,
        CREATED_AT,
        UPDATED_AT,
        PROCESSED_AT
    )

    WITH TRANSFORMED_DATA AS
    (
        SELECT
            ACCOUNT_SK,
            TRIM(ACCOUNT_ID) AS ACCOUNT_ID,
            CUSTOMER_SK,
            BRANCH_SK,
            PRODUCT_SK,
            TRIM(ACCOUNT_NUMBER_MASKED) AS ACCOUNT_NUMBER_MASKED,
            UPPER(TRIM(ACCOUNT_TYPE)) AS ACCOUNT_TYPE,
            UPPER(TRIM(ACCOUNT_STATUS)) AS ACCOUNT_STATUS,
            UPPER(TRIM(CURRENCY_CODE)) AS CURRENCY_CODE,
            OPEN_DATE,
            CLOSE_DATE,
            INTEREST_RATE_PCT,
            OVERDRAFT_LIMIT_AMT,
            TRY_TO_BOOLEAN(IS_JOINT_ACCOUNT) AS IS_JOINT_ACCOUNT,
            EFFECTIVE_FROM_TS,
            EFFECTIVE_TO_TS,
            TRY_TO_BOOLEAN(IS_CURRENT) AS IS_CURRENT,
            TRY_TO_TIMESTAMP_NTZ(TO_VARCHAR(CREATED_AT)) AS CREATED_AT,
            TRY_TO_TIMESTAMP_NTZ(TO_VARCHAR(UPDATED_AT)) AS UPDATED_AT

        FROM STAGE_ACCOUNT
    ),

    VALIDATED_DATA AS
    (
        SELECT *
        FROM TRANSFORMED_DATA

        WHERE ACCOUNT_ID IS NOT NULL
          AND ACCOUNT_NUMBER_MASKED IS NOT NULL
          AND ACCOUNT_TYPE IS NOT NULL
          AND ACCOUNT_STATUS IS NOT NULL
          AND CURRENCY_CODE IS NOT NULL
          AND OPEN_DATE IS NOT NULL
          AND EFFECTIVE_FROM_TS IS NOT NULL
          AND IS_CURRENT IS NOT NULL
    ),

    DEDUPLICATED_DATA AS
    (
        SELECT *
        FROM VALIDATED_DATA

        QUALIFY ROW_NUMBER() OVER
        (
            PARTITION BY ACCOUNT_ID
            ORDER BY EFFECTIVE_FROM_TS DESC,
                     EFFECTIVE_TO_TS DESC
        ) = 1
    )

    SELECT
        ACCOUNT_SK,
        ACCOUNT_ID,
        CUSTOMER_SK,
        BRANCH_SK,
        PRODUCT_SK,
        ACCOUNT_NUMBER_MASKED,
        ACCOUNT_TYPE,
        ACCOUNT_STATUS,
        CURRENCY_CODE,
        OPEN_DATE,
        CLOSE_DATE,
        INTEREST_RATE_PCT,
        OVERDRAFT_LIMIT_AMT,
        IS_JOINT_ACCOUNT,
        EFFECTIVE_FROM_TS,
        EFFECTIVE_TO_TS,
        IS_CURRENT,
        CREATED_AT,
        UPDATED_AT,
        CURRENT_TIMESTAMP()::TIMESTAMP_NTZ

    FROM DEDUPLICATED_DATA;
{% endset %}


{% set v_stage_account_derived = run_query(insert_into_stage_account_derived) %}

{% set delete_dim_account %}
 DELETE FROM DIM_ACCOUNT

    WHERE ACCOUNT_ID IN
    (
        SELECT ACCOUNT_ID
        FROM STAGE_ACCOUNT_DERIVED
    );

{% endset %}
{% set v_delete_dim_account=run_query(delete_dim_account) %}

{% set insert_dim_account %}

    INSERT INTO DIM_ACCOUNT
    (
        ACCOUNT_SK,
        ACCOUNT_ID,
        CUSTOMER_SK,
        BRANCH_SK,
        PRODUCT_SK,
        ACCOUNT_NUMBER_MASKED,
        ACCOUNT_TYPE,
        ACCOUNT_STATUS,
        CURRENCY_CODE,
        OPEN_DATE,
        CLOSE_DATE,
        INTEREST_RATE_PCT,
        OVERDRAFT_LIMIT_AMT,
        IS_JOINT_ACCOUNT,
        EFFECTIVE_FROM_TS,
        EFFECTIVE_TO_TS,
        IS_CURRENT,
        CREATED_AT,
        UPDATED_AT,
        DW_CREATED_AT,
        DW_UPDATED_AT
    )

    SELECT
        ACCOUNT_SK,
        ACCOUNT_ID,
        CUSTOMER_SK,
        BRANCH_SK,
        PRODUCT_SK,
        ACCOUNT_NUMBER_MASKED,
        ACCOUNT_TYPE,
        ACCOUNT_STATUS,
        CURRENCY_CODE,
        OPEN_DATE,
        CLOSE_DATE,
        INTEREST_RATE_PCT,
        OVERDRAFT_LIMIT_AMT,
        IS_JOINT_ACCOUNT,
        EFFECTIVE_FROM_TS,
        EFFECTIVE_TO_TS,
        IS_CURRENT,
        CREATED_AT,
        UPDATED_AT,
        CURRENT_TIMESTAMP()::TIMESTAMP_NTZ,
        CURRENT_TIMESTAMP()::TIMESTAMP_NTZ

    FROM STAGE_ACCOUNT_DERIVED;
{% endset %}

{% set v_insert_dim_account=run_query(insert_dim_account) %}


{% set archive_file %}

    COPY FILES INTO @S3_STAGE/Archived_Files/
    FROM @S3_STAGE/
    PATTERN = '{{ pattern }}'
    DETAILED_OUTPUT = TRUE

{% endset %}

{% do log("Starting account file archival...", info=True) %}

{% set v_archive_file = run_query(archive_file) %}

{% do log("Account file archival completed.", info=True) %}

{% endmacro %}
