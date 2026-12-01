{{ config(materialized='view') }}

SELECT
    step,
    transaction_type,
    amount,
    originator_account,
    originator_balance_before,
    originator_balance_after,
    beneficiary_account,
    is_fraud,

    -- Balance movement
    originator_balance_before - originator_balance_after AS originator_balance_change,

    -- Transaction amount relative to originator balance
    CASE
        WHEN originator_balance_before > 0
        THEN amount / originator_balance_before
        ELSE NULL
    END AS amount_to_balance_ratio,

    -- High-value indicator: raw PaySim units (AED 1,835,000 at the fixed 3.67 rate); v6 evidence-based cutoff
    CASE
        WHEN amount >= 500000 THEN 1
        ELSE 0
    END AS is_high_value,

    -- Structuring-relevant amount band
    CASE
        WHEN amount >= 40000 THEN '40K_PLUS'
        WHEN amount >= 20000 THEN '20K_TO_40K'
        WHEN amount >= 10000 THEN '10K_TO_20K'
        ELSE 'BELOW_10K'
    END AS amount_band,

    -- Transaction direction
    CASE
        WHEN transaction_type IN ('TRANSFER', 'CASH_OUT')
            THEN 'OUTBOUND'
        WHEN transaction_type = 'CASH_IN'
            THEN 'INBOUND'
        ELSE 'OTHER'
    END AS transaction_direction,

    -- High-risk transaction type
    CASE
        WHEN transaction_type IN ('TRANSFER', 'CASH_OUT')
            THEN 1
        ELSE 0
    END AS is_high_risk_transaction_type

FROM {{ ref('stg_paysim_transactions') }}
