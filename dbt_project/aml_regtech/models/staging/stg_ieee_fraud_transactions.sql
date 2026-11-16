{{ config(materialized='view') }}

SELECT
    "TransactionID" AS transaction_id,
    "isFraud" AS is_fraud,
    "TransactionDT" AS transaction_dt,
    "TransactionAmt" AS transaction_amount,
    card1,
    card2,
    card3,
    card4
FROM {{ source('raw', 'ieee_fraud_transactions') }}
