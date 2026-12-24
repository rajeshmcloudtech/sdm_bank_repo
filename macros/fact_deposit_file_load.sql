{% macro fact_deposit_file_load() %}
{% set copy_sql %}
create or replace table pre_stage_deposit 
using TEMPLATE(
    select array_agg(object_construct(*))
    from table(
    infer_schema(
        location =>'@s3_stage/fact_deposits_20261212091313.txt',
        file_format=>'my_csv_infer_format'
    )
    )
)

{% endset %}
{% set result=run_query(copy_sql) %}

{% set load_sql %}
copy into pre_stage_deposit from @s3_stage/fact_deposits_20261212091313.txt 
file_format=(format_name=MY_CSV_FORMAT)

{% endset %}

{% set result=run_query(load_sql) %}

{% endmacro %}





