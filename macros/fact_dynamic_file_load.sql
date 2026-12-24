{% macro fact_dynamic_file_load() %}

{% set copy_sql %}
CREATE OR REPLACE TABLE  PRE_STAGE_amlalerts 
USING TEMPLATE (
    SELECT ARRAY_AGG(OBJECT_CONSTRUCT(*))
    FROM TABLE(
        INFER_SCHEMA(
            LOCATION    => '@s3_stage/fact_aml_alerts_20261212091313.txt',
            FILE_FORMAT => 'MY_CSV_INFER_FORMAT',
            IGNORE_CASE => TRUE
        )
    )
)

{% endset %}

{% set copy_sql %}

copy into PRE_STAGE_amlalerts from 
@s3_stage/fact_aml_alerts_20261212091313.txt
FILE_FORMAT=(format_name=MY_CSV_FORMAT)
{% endset %}

{% set results =run_query(copy_sql) %}

{% endmacro %}