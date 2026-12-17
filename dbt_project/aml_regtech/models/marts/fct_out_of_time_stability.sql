{{ config(materialized='table') }}

-- Temporal stability split: alert tiers and PaySim fraud rate in steps 1-372 versus 373+.
-- Thresholds are NOT retuned per period. The fraud label is used for evaluation only.
select
    case when step <= 372 then 'first_half' else 'second_half' end as period,
    case
        when aml_risk_score >= 55 then 'CRITICAL'
        when aml_risk_score >= 35 then 'HIGH'
        else 'NOT_ALERTED'
    end as tier,
    count(*) as n,
    sum(is_fraud) as fraud,
    round(cast(100.0 * sum(is_fraud) / count(*) as numeric), 4) as fraud_rate_pct
from {{ ref('int_paysim_aml_rules') }}
group by 1, 2