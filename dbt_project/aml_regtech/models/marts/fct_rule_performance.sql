{{ config(materialized='table') }}

-- Rule performance against the PaySim fraud label (evaluation only).
-- overlap_rows: rule fires together with another scored behavioural rule (for High Risk Type: with High Value or Depletion).
-- marginal_fraud_hits: fraud caught by this rule and not by the other scored rule(s).
with r as (
    select
        is_fraud,
        rule_high_risk_transaction_type as t,
        rule_high_value as hv,
        rule_balance_depletion as dep,
        diag_balance_inconsistency as bi,
        diag_full_drain_reconciling as fd,
        aml_risk_score as score
    from {{ ref('int_paysim_aml_rules') }}
),
tot as (
    select count(*) as n, sum(is_fraud) as fraud from r
),
agg as (
    select 'High Risk Type' as rule_name, 'SCORED' as rule_role, 1 as sort_order,
        sum(t) as trigger_volume,
        sum(case when t = 1 then is_fraud else 0 end) as fraud_hits,
        sum(case when t = 1 and (hv + dep) > 0 then 1 else 0 end) as overlap_rows,
        sum(case when t = 1 and (hv + dep) = 0 then is_fraud else 0 end) as marginal_fraud_hits
    from r
    union all
    select 'High Value', 'SCORED', 2,
        sum(hv),
        sum(case when hv = 1 then is_fraud else 0 end),
        sum(case when hv = 1 and dep = 1 then 1 else 0 end),
        sum(case when hv = 1 and dep = 0 then is_fraud else 0 end)
    from r
    union all
    select 'Balance Depletion', 'SCORED', 3,
        sum(dep),
        sum(case when dep = 1 then is_fraud else 0 end),
        sum(case when dep = 1 and hv = 1 then 1 else 0 end),
        sum(case when dep = 1 and hv = 0 then is_fraud else 0 end)
    from r
    union all
    select 'Balance Inconsistency (diagnostic)', 'DIAGNOSTIC_ANTI_SIGNAL', 4,
        sum(bi), sum(case when bi = 1 then is_fraud else 0 end), cast(null as bigint), cast(null as bigint)
    from r
    union all
    select 'Full Drain Reconciling (diagnostic)', 'DIAGNOSTIC_SIMULATOR_ARTEFACT', 5,
        sum(fd), sum(case when fd = 1 then is_fraud else 0 end), cast(null as bigint), cast(null as bigint)
    from r
    union all
    select 'CRITICAL tier (score 55+)', 'TIER', 6,
        sum(case when score >= 55 then 1 else 0 end),
        sum(case when score >= 55 then is_fraud else 0 end),
        cast(null as bigint), cast(null as bigint)
    from r
    union all
    select 'HIGH tier (score 35-54)', 'TIER', 7,
        sum(case when score >= 35 and score < 55 then 1 else 0 end),
        sum(case when score >= 35 and score < 55 then is_fraud else 0 end),
        cast(null as bigint), cast(null as bigint)
    from r
    union all
    select 'All alerts (score 35+)', 'TIER', 8,
        sum(case when score >= 35 then 1 else 0 end),
        sum(case when score >= 35 then is_fraud else 0 end),
        cast(null as bigint), cast(null as bigint)
    from r
)
select
    a.rule_name,
    a.rule_role,
    a.sort_order,
    a.trigger_volume,
    round(100.0 * a.trigger_volume / t.n, 3) as share_of_transactions_pct,
    a.fraud_hits,
    round(100.0 * a.fraud_hits / nullif(a.trigger_volume, 0), 4) as precision_pct,
    round(100.0 * a.fraud_hits / nullif(t.fraud, 0), 2) as recall_pct,
    round((1.0 * a.fraud_hits / nullif(a.trigger_volume, 0)) / (1.0 * t.fraud / t.n), 2) as lift,
    a.overlap_rows,
    a.marginal_fraud_hits
from agg a
cross join tot t