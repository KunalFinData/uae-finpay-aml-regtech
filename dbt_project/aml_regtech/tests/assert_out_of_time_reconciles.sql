-- Fails if the temporal split table does not reconcile to the monitored population, the alert tiers and the fraud total.
select 'row_count' as failure
where (select count(*) from {{ ref('fct_out_of_time_stability') }}) <> 6
union all
select 'total_rows'
where (select sum(n) from {{ ref('fct_out_of_time_stability') }}) <> (select count(*) from {{ ref('int_paysim_aml_rules') }})
union all
select 'alert_rows'
where (select sum(n) from {{ ref('fct_out_of_time_stability') }} where tier in ('CRITICAL','HIGH')) <> (select count(*) from {{ ref('fct_aml_transaction_alerts') }})
union all
select 'fraud_rows'
where (select sum(fraud) from {{ ref('fct_out_of_time_stability') }}) <> (select sum(is_fraud) from {{ ref('int_paysim_aml_rules') }})