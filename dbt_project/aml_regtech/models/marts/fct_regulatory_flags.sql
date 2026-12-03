{{ config(materialized='table') }}

-- High-priority review queue = CRITICAL alerts. A prioritised analyst-review population:
-- not a determination that activity is suspicious and not an STR filing population.
select
    step,
    transaction_type,
    amount,
    originator_account,
    beneficiary_account,
    alert_risk_level,
    aml_risk_score,
    true as high_priority_review_flag
from {{ ref('fct_aml_transaction_alerts') }}
where alert_risk_level = 'CRITICAL'