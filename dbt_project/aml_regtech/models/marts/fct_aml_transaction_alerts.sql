{{ config(materialized='table') }}

SELECT
    step,
    transaction_type,
    amount,
    originator_account,
    beneficiary_account,
    transaction_direction,
    amount_band,
    aml_risk_score,
    rule_high_value,
    rule_high_risk_transaction_type,
    rule_balance_depletion,
    rule_balance_inconsistency,
    rule_fraud_linked,
    rule_high_value_high_risk,
    CASE
        WHEN aml_risk_score >= 75 THEN 'CRITICAL'
        WHEN aml_risk_score >= 55 THEN 'HIGH'
        WHEN aml_risk_score >= 35 THEN 'MEDIUM'
        ELSE 'LOW'
    END AS alert_risk_level,
    (
        rule_high_value
        + rule_high_risk_transaction_type
        + rule_balance_depletion
        + rule_balance_inconsistency
        + rule_fraud_linked
        + rule_high_value_high_risk
    ) AS rules_triggered
FROM {{ ref('int_paysim_aml_rules') }}
WHERE aml_risk_score >= 35