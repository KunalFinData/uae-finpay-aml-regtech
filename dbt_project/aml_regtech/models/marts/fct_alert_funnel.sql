{{ config(materialized='table') }}

-- Before/after alert funnel. The two v5.1 rows are documented reference values
-- (v5.1 cannot be recomputed after the label was removed); v6 rows are computed.
with r as (
    select is_fraud, aml_risk_score from {{ ref('int_paysim_aml_rules') }}
),
tot as (
    select count(*) as n, sum(is_fraud) as fraud from r
),
stages as (
    select 1 as sort_order, 'v5.1 as published (label in score)' as stage, 'documented' as value_source,
        3164056 as alerts, 8213 as fraud_hits
    union all
    select 2, 'v5.1 rules, label removed', 'documented', 3164040, 8197
    union all
    select 3, 'v6 CRITICAL (review queue)', 'computed',
        sum(case when aml_risk_score >= 55 then 1 else 0 end),
        sum(case when aml_risk_score >= 55 then is_fraud else 0 end)
    from r
    union all
    select 4, 'v6 HIGH', 'computed',
        sum(case when aml_risk_score >= 35 and aml_risk_score < 55 then 1 else 0 end),
        sum(case when aml_risk_score >= 35 and aml_risk_score < 55 then is_fraud else 0 end)
    from r
    union all
    select 5, 'v6 all alerts', 'computed',
        sum(case when aml_risk_score >= 35 then 1 else 0 end),
        sum(case when aml_risk_score >= 35 then is_fraud else 0 end)
    from r
    union all
    select 6, 'v6 not alerted', 'computed',
        sum(case when aml_risk_score < 35 then 1 else 0 end),
        sum(case when aml_risk_score < 35 then is_fraud else 0 end)
    from r
)
select
    s.sort_order,
    s.stage,
    s.value_source,
    s.alerts,
    round(100.0 * s.alerts / t.n, 2) as share_of_transactions_pct,
    s.fraud_hits,
    round(100.0 * s.fraud_hits / nullif(s.alerts, 0), 4) as precision_pct,
    round(100.0 * s.fraud_hits / nullif(t.fraud, 0), 2) as recall_pct,
    round((1.0 * s.fraud_hits / nullif(s.alerts, 0)) / (1.0 * t.fraud / t.n), 2) as lift
from stages s
cross join tot t