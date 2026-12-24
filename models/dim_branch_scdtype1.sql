{{
    config(materialized='incremental',
    unique_key='branch_id',
    incremental_strategy='merge')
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
