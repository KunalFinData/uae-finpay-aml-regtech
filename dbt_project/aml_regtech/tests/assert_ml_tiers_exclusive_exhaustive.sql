-- Fails if any ML score has no tier, an unknown tier, or a tier outside its score band.
select transaction_id
from {{ ref('fct_ml_aml_scores') }}
where ml_fraud_score is null
   or ml_risk_tier is null
   or ml_risk_tier not in ('High', 'Medium', 'Low')
   or (ml_risk_tier = 'High' and not (ml_fraud_score >= 0.7))
   or (ml_risk_tier = 'Medium' and not (ml_fraud_score >= 0.4 and ml_fraud_score < 0.7))
   or (ml_risk_tier = 'Low' and not (ml_fraud_score < 0.4))