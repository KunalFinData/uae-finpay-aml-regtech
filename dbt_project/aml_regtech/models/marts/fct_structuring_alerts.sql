{{ config(materialized='table') }}

-- Standard sub-threshold aggregation: 3+ CASH_OUT/TRANSFER per beneficiary-day,
-- each transaction below AED 40,000, aggregate at or above AED 40,000.
with dest_daily as (
    select
        "nameDest" as beneficiary_account,
        step / 24 as txn_day,
        count(*) as txn_count,
        sum(amount) as total_amount,
        sum(amount * 3.67) as total_aed,
        max(amount * 3.67) as max_txn_aed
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
    max_txn_aed,
    case
        when txn_count >= 3
             and max_txn_aed < 40000
             and total_aed >= 40000
        then true else false
    end as is_structuring_flag,
    'PROJECT_DEFINED_ILLUSTRATIVE_PATTERN' as rule_reference
from dest_daily
where txn_count >= 3