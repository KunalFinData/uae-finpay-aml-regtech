{{ config(materialized='table') }}

with dest_daily as (
    select
        "nameDest" as beneficiary_account,
        step / 24 as txn_day,
        count(*) as txn_count,
        sum(amount) as total_amount,
        sum(amount * 3.67) as total_aed
    from {{ source('raw', 'paysim_transactions') }}
    where type in ('CASH_OUT','TRANSFER')
    group by 1, 2
)
select
    beneficiary_account,
    txn_day,
    txn_count,
    total_amount,
    total_aed,
    case
        when txn_count >= 3
             and total_aed < 40000
             and (total_aed / nullif(txn_count,0)) < 40000
        then true else false
    end as is_structuring_flag,
    'CBUAE_2026_STRUCTURING_RULE' as rule_reference
from dest_daily
where txn_count >= 3