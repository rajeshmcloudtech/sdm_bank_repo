{% snapshot dim_branch_scdtype2 %}

{{
    config(
        target_schema='public',
        unique_key='branch_id',
        strategy='check',
        check_cols='all',
        post_hook="{{update_snapshot_active_flag(this)}}"
    )
}}

select 
BRANCH_ID
,IFSC_CODE
,BRANCH_NAME
,CITY
,REGION_ZONE
,BRANCH_MANAGER_ID
,BRANCH_TIER
,CONTACT_PHONE
,IS_ACTIVE
,UPDATED_AT
from {{ref('stage_branch')}}

{% endsnapshot %}