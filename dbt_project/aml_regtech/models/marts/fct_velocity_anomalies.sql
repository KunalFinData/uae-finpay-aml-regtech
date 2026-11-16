{{ config(materialized='table') }}

with dest_daily as (
    select
        "nameDest" as beneficiary_account,
        step / 24 as txn_day,
        sum(amount * 3.67) as daily_total_aed
    from {{ source('raw', 'paysim_transactions') }}
    group by 1, 2
),
baseline as (
    select
        beneficiary_account,
        avg(daily_total_aed) as avg_period_aed,
        stddev(daily_total_aed) as stddev_period_aed
    from dest_daily
    group by beneficiary_account
)
select
    d.beneficiary_account,
    d.txn_day,
    d.daily_total_aed,
    b.avg_period_aed,
    b.stddev_period_aed,
    case when b.stddev_period_aed > 0
        then round(((d.daily_total_aed - b.avg_period_aed) / b.stddev_period_aed)::numeric, 2)
        else 0
    end as z_score,
    case
        when b.stddev_period_aed > 0
             and ((d.daily_total_aed - b.avg_period_aed) / b.stddev_period_aed) >= 3
        then true else false
    end as is_velocity_anomaly
from dest_daily d
join baseline b on d.beneficiary_account = b.beneficiary_account