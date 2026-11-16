{{ config(materialized='view') }}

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

    -- Rule 1: High-value transaction
    CASE
        WHEN is_high_value = 1 THEN 1
        ELSE 0
    END AS rule_high_value,

    -- Rule 2: High-risk transaction type
    CASE
        WHEN is_high_risk_transaction_type = 1 THEN 1
        ELSE 0
    END AS rule_high_risk_transaction_type,

    -- Rule 3: Large transaction relative to available balance
    CASE
        WHEN amount_to_balance_ratio >= 0.80 THEN 1
        ELSE 0
    END AS rule_balance_depletion,

    -- Rule 4: Potential balance inconsistency
    CASE
        WHEN transaction_type IN ('TRANSFER', 'CASH_OUT')
             AND originator_balance_change < amount * 0.90
        THEN 1
        ELSE 0
    END AS rule_balance_inconsistency,

    -- Rule 5: Fraud-linked transaction
    CASE
        WHEN is_fraud = 1 THEN 1
        ELSE 0
    END AS rule_fraud_linked,

    -- Rule 6: High-value + high-risk transaction combination
    CASE
        WHEN is_high_value = 1
             AND is_high_risk_transaction_type = 1
        THEN 1
        ELSE 0
    END AS rule_high_value_high_risk,

    -- Explainable AML risk score
    (
        CASE WHEN is_high_value = 1 THEN 20 ELSE 0 END
        +
        CASE WHEN is_high_risk_transaction_type = 1 THEN 15 ELSE 0 END
        +
        CASE WHEN amount_to_balance_ratio >= 0.80 THEN 20 ELSE 0 END
        +
        CASE
            WHEN transaction_type IN ('TRANSFER', 'CASH_OUT')
                 AND originator_balance_change < amount * 0.90
            THEN 20 ELSE 0
        END
        +
        CASE WHEN is_fraud = 1 THEN 25 ELSE 0 END
    ) AS aml_risk_score

FROM {{ ref('int_paysim_transaction_features') }}
