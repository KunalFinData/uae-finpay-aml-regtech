{{ config(materialized='table') }}

with ordered_txns as (
    select
        "nameDest" as beneficiary_account,
        step,
        amount * 3.67 as amount_aed,
        lag(step) over (partition by "nameDest" order by step, amount, "nameOrig") as prev_step
    from {{ source('raw', 'paysim_transactions') }}
    where type in ('CASH_OUT','TRANSFER')
)
select
    beneficiary_account,
    step,
    amount_aed,
    prev_step,
    (step - prev_step) / 24 as days_since_prior_txn,
    case
        when prev_step is not null
             and (step - prev_step) / 24 >= 7
             and amount_aed >= 100000
        then true else false
    end as is_dormant_reactivation_flag,
    case
        when prev_step is not null
             and (step - prev_step) / 24 >= 7
             and amount_aed >= 250000
        then true else false
    end as high_value_dormant_reactivation_flag
from ordered_txns
where prev_step is not null