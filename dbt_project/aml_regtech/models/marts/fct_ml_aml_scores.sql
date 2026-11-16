{{ config(materialized='table') }}

select
    transaction_id,
    ml_fraud_score,
    case when ml_fraud_score >= 0.7 then 'High'
         when ml_fraud_score >= 0.4 then 'Medium'
         else 'Low' end as ml_risk_tier
from {{ source('raw', 'ml_aml_scores') }}