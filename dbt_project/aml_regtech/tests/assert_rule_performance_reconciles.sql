-- Fails if the rule-performance mart or the funnel disagrees with the alert table.
with p as (select * from {{ ref('fct_rule_performance') }}),
f as (select * from {{ ref('fct_alert_funnel') }}),
a as (
    select
        count(*) as n,
        sum(case when alert_risk_level = 'CRITICAL' then 1 else 0 end) as critical_n,
        sum(rule_high_value) as hv,
        sum(rule_balance_depletion) as dep
    from {{ ref('fct_aml_transaction_alerts') }}
)
select 'critical_volume' as failure from p, a where p.rule_name like 'CRITICAL tier%' and p.trigger_volume <> a.critical_n
union all
select 'alert_volume' from p, a where p.rule_name like 'All alerts%' and p.trigger_volume <> a.n
union all
select 'high_value_volume' from p, a where p.rule_name = 'High Value' and p.trigger_volume <> a.hv
union all
select 'depletion_volume' from p, a where p.rule_name = 'Balance Depletion' and p.trigger_volume <> a.dep
union all
select 'funnel_alerts' from f, a where f.stage = 'Revised Rules: all alerts' and f.alerts <> a.n