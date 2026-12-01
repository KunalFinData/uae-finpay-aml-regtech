{{ config(materialized='table') }}

-- Alerts = aml_risk_score >= 35. CRITICAL >= 55 (outbound + high value + depletion), HIGH 35 to 54.
SELECT
    step,
    transaction_type,
    amount,
    originator_account,
    beneficiary_account,
    transaction_direction,
    amount_band,
    aml_risk_score,
    rule_high_risk_transaction_type,
    rule_high_value,
    rule_balance_depletion,
    CASE
        WHEN aml_risk_score >= 55 THEN 'CRITICAL'
        WHEN aml_risk_score >= 35 THEN 'HIGH'
        ELSE 'LOW'
    END AS alert_risk_level,
    (
        rule_high_risk_transaction_type
        + rule_high_value
        + rule_balance_depletion
    ) AS rules_triggered
FROM {{ ref('int_paysim_aml_rules') }}
WHERE aml_risk_score >= 35