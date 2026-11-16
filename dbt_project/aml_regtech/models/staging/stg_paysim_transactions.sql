{{ config(materialized='view') }}

SELECT
    step,
    type AS transaction_type,
    amount,
    "nameOrig" AS originator_account,
    "oldbalanceOrg" AS originator_balance_before,
    "newbalanceOrig" AS originator_balance_after,
    "nameDest" AS beneficiary_account,
    "isFraud" AS is_fraud
FROM {{ source('raw', 'paysim_transactions') }}
