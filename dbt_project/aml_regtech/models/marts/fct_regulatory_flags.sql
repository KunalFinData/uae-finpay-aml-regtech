{{ config(materialized='table') }}

select
    step,
    transaction_type,
    amount,
    originator_account,
    beneficiary_account,
    alert_risk_level,
    aml_risk_score,
    case
        when rule_balance_inconsistency = 1 then 'Federal_Decree_Law_10_2025_Balance_Inconsistency'
        when rule_balance_depletion = 1 then 'Federal_Decree_Law_10_2025_Balance_Depletion'
        when rule_fraud_linked = 1 then 'Federal_Decree_Law_10_2025_Fraud_Linked'
        else 'Cabinet_Res_134_2025_General_Monitoring'
    end as regulation_reference,
    true as goaml_str_candidate,
    case when random() < 0.08 and transaction_type in ('CASH_OUT','TRANSFER')
        then true else false
    end as vara_virtual_asset_flag
from {{ ref('fct_aml_transaction_alerts') }}
where alert_risk_level in ('CRITICAL','HIGH')