{% macro update_snapshot_active_flag(snapshot_table) %}

update {{snapshot_table}}
    set IS_ACTIVE=case 
        when dbt_valid_to is null then TRUE
        else false
        end;
{% endmacro %}