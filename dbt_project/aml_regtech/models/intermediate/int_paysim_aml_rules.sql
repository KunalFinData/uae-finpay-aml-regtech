{{ config(materialized='view') }}

-- v6.0 rules. The PaySim fraud label (is_fraud) is carried for EVALUATION ONLY:
-- it is never used in a rule or in the score. Thresholds are project-defined, in raw PaySim units.
-- Balance inconsistency and the full-drain pattern are diagnostics only and are not scored.

WITH flagged AS (
    SELECT
        step,
        transaction_type,
        amount,
        originator_account,
        beneficiary_account,
        originator_balance_before,
        originator_balance_after,
        originator_balance_change,
        amount_to_balance_ratio,
        amount_band,
        transaction_direction,
        is_high_value,
        is_high_risk_transaction_type,
        is_fraud,

        -- Rule 1: outbound transaction type (gate)
        CASE WHEN is_high_risk_transaction_type = 1 THEN 1 ELSE 0 END AS rule_high_risk_transaction_type,

        -- Rule 2: outbound AND raw amount >= 500,000
        CASE WHEN is_high_risk_transaction_type = 1 AND is_high_value = 1 THEN 1 ELSE 0 END AS rule_high_value,

        -- Rule 3: outbound AND positive starting balance AND amount >= balance
        CASE
            WHEN is_high_risk_transaction_type = 1
                 AND originator_balance_before > 0
                 AND amount_to_balance_ratio >= 1.0
            THEN 1 ELSE 0
        END AS rule_balance_depletion,

        -- Diagnostic (anti-signal, not scored)
        CASE
            WHEN transaction_type IN ('TRANSFER', 'CASH_OUT')
                 AND originator_balance_change < amount * 0.90
            THEN 1 ELSE 0
        END AS diag_balance_inconsistency,

        -- Diagnostic (PaySim generator artefact, not scored): full drain that reconciles
        CASE
            WHEN is_high_risk_transaction_type = 1
                 AND originator_balance_before > 0
                 AND originator_balance_after = 0
                 AND ABS((originator_balance_before - originator_balance_after) - amount) <= 0.01
            THEN 1 ELSE 0
        END AS diag_full_drain_reconciling
    FROM {{ ref('int_paysim_transaction_features') }}
)

SELECT
    *,
    (
        15 * rule_high_risk_transaction_type
        + 20 * rule_high_value
        + 20 * rule_balance_depletion
    ) AS aml_risk_score
FROM flagged