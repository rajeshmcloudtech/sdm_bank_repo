{% macro fact_dynamic_load(file_name) %}

{% set pattern='^' ~file_name ~ '_[0-9]{14}[.]txt$' %}

{% set copy_sql %}
copy into PRE_STAGE_amlalerts
from @s3_stage 
pattern='{{pattern}}'
file_format=(format_name=MY_CSV_FORMAT)

{% endset %}
{% set result=run_query(copy_sql) %}
{% endmacro %}