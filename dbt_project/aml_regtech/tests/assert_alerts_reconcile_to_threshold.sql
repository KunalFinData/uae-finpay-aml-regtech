-- Fails if the alert table is not exactly the rows with aml_risk_score >= 35, or a tier disagrees with the score.
select 'count_mismatch' as failure
where (select count(*) from {{ ref('int_paysim_aml_rules') }} where aml_risk_score >= 35)
   <> (select count(*) from {{ ref('fct_aml_transaction_alerts') }})
union all
select 'tier_mismatch' as failure
from {{ ref('fct_aml_transaction_alerts') }}
where aml_risk_score < 35
   or (alert_risk_level = 'CRITICAL' and aml_risk_score < 55)
   or (alert_risk_level = 'HIGH' and (aml_risk_score < 35 or aml_risk_score >= 55))