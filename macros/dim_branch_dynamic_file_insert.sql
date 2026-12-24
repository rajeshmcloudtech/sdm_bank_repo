
{% macro dim_branch_dynamic_file_insert(file_name) %}

{#{% set pattern = '.*' ~ file_name ~ '_[0-9]{14}[.]txt' %}#}
{% set pattern = '^' ~ file_name ~ '_[0-9]{14}[.]txt$' %}

    {% set copy_sql %}

        COPY INTO DBT_TUTORIAL.PUBLIC.STAGE_BRANCH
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


    {% set truncate_stage_branch_derived %}

        TRUNCATE TABLE STAGE_BRANCH_DERIVED;

    {% endset %}

    {% set v_truncate_stage_branch_derived = run_query(truncate_stage_branch_derived) %}


    {% set insert_into_stage_branch_derived %}

        INSERT INTO STAGE_BRANCH_DERIVED
        (
            BRANCH_SK,
            BRANCH_ID,
            GEOGRAPHY_SK,
            IFSC_CODE,
            BRANCH_NAME,
            BRANCH_TYPE,
            BRANCH_TIER,
            REGION_ZONE,
            BRANCH_MANAGER_EMP_ID,
            CONTACT_PHONE,
            ADDRESS_LINE_1,
            OPEN_DATE,
            IS_ACTIVE,
            CREATED_AT,
            UPDATED_AT,
            PROCESSED_AT
        )

        WITH TRANSFORMED_DATA AS
        (
            SELECT
                BRANCH_SK,
                TRIM(BRANCH_ID) AS BRANCH_ID,
                GEOGRAPHY_SK,
                UPPER(TRIM(IFSC_CODE)) AS IFSC_CODE,
                INITCAP(TRIM(BRANCH_NAME)) AS BRANCH_NAME,
                UPPER(TRIM(BRANCH_TYPE)) AS BRANCH_TYPE,
                UPPER(TRIM(BRANCH_TIER)) AS BRANCH_TIER,
                UPPER(TRIM(REGION_ZONE)) AS REGION_ZONE,
                TRIM(BRANCH_MANAGER_EMP_ID) AS BRANCH_MANAGER_EMP_ID,
                TRIM(CONTACT_PHONE) AS CONTACT_PHONE,
                INITCAP(TRIM(ADDRESS_LINE_1)) AS ADDRESS_LINE_1,
                OPEN_DATE,
                TRY_TO_BOOLEAN(IS_ACTIVE) AS IS_ACTIVE,
                TRY_TO_TIMESTAMP_NTZ(TO_VARCHAR(CREATED_AT)) AS CREATED_AT,
                TRY_TO_TIMESTAMP_NTZ(TO_VARCHAR(UPDATED_AT)) AS UPDATED_AT

            FROM STAGE_BRANCH
        ),

        VALIDATED_DATA AS
        (
            SELECT *
            FROM TRANSFORMED_DATA

            WHERE BRANCH_ID IS NOT NULL
              AND IFSC_CODE IS NOT NULL
              AND BRANCH_NAME IS NOT NULL
              AND BRANCH_TYPE IS NOT NULL
              AND BRANCH_TIER IS NOT NULL
              AND OPEN_DATE IS NOT NULL
              AND IS_ACTIVE IS NOT NULL
        ),

        DEDUPLICATED_DATA AS
        (
            SELECT *
            FROM VALIDATED_DATA

            QUALIFY ROW_NUMBER() OVER
            (
                PARTITION BY BRANCH_ID
                ORDER BY UPDATED_AT DESC,
                         CREATED_AT DESC
            ) = 1
        )

        SELECT
            BRANCH_SK,
            BRANCH_ID,
            GEOGRAPHY_SK,
            IFSC_CODE,
            BRANCH_NAME,
            BRANCH_TYPE,
            BRANCH_TIER,
            REGION_ZONE,
            BRANCH_MANAGER_EMP_ID,
            CONTACT_PHONE,
            ADDRESS_LINE_1,
            OPEN_DATE,
            IS_ACTIVE,
            CREATED_AT,
            UPDATED_AT,
            CURRENT_TIMESTAMP()::TIMESTAMP_NTZ

        FROM DEDUPLICATED_DATA;

    {% endset %}

    {% set v_stage_branch_derived = run_query(insert_into_stage_branch_derived) %}


    {% set delete_dim_branch %}

        DELETE FROM DIM_BRANCH

        WHERE BRANCH_ID IN
        (
            SELECT BRANCH_ID
            FROM STAGE_BRANCH_DERIVED
        );

    {% endset %}

    {% set v_delete_dim_branch = run_query(delete_dim_branch) %}


    {% set insert_dim_branch %}

        INSERT INTO DIM_BRANCH
        (
            BRANCH_SK,
            BRANCH_ID,
            GEOGRAPHY_SK,
            IFSC_CODE,
            BRANCH_NAME,
            BRANCH_TYPE,
            BRANCH_TIER,
            REGION_ZONE,
            BRANCH_MANAGER_EMP_ID,
            CONTACT_PHONE,
            ADDRESS_LINE_1,
            OPEN_DATE,
            IS_ACTIVE,
            CREATED_AT,
            UPDATED_AT,
            DW_CREATED_AT,
            DW_UPDATED_AT
        )

        SELECT
            BRANCH_SK,
            BRANCH_ID,
            GEOGRAPHY_SK,
            IFSC_CODE,
            BRANCH_NAME,
            BRANCH_TYPE,
            BRANCH_TIER,
            REGION_ZONE,
            BRANCH_MANAGER_EMP_ID,
            CONTACT_PHONE,
            ADDRESS_LINE_1,
            OPEN_DATE,
            IS_ACTIVE,
            CREATED_AT,
            UPDATED_AT,
            CURRENT_TIMESTAMP()::TIMESTAMP_NTZ,
            CURRENT_TIMESTAMP()::TIMESTAMP_NTZ

        FROM STAGE_BRANCH_DERIVED;

    {% endset %}

    {% set v_insert_dim_branch = run_query(insert_dim_branch) %}


    {% set archive_file %}

        COPY FILES INTO @S3_STAGE/Archived_Files/
        FROM @S3_STAGE/
        PATTERN = '{{ pattern }}'
        DETAILED_OUTPUT = TRUE;

    {% endset %}

    {% do log("Starting branch file archival...", info=True) %}

    {% set v_archive_file = run_query(archive_file) %}

    {% do log("Branch file archival completed.", info=True) %}

{% endmacro %}
