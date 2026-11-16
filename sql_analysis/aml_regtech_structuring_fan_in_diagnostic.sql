-- Structuring diagnostic: the usual pattern (every transaction below AED 40,000, combined total at or above it).
-- The production flag in fct_structuring_alerts fires on no group; this query lists the exploratory fan-in candidates.
-- Expected result: 5 beneficiary-days, each with 3 distinct originating accounts.
WITH candidates AS (
SELECT "nameDest" AS beneficiary_account, step / 24 AS txn_day
FROM raw.paysim_transactions
WHERE type IN ('CASH_OUT', 'TRANSFER')
GROUP BY "nameDest", step / 24
HAVING COUNT(*) >= 3
AND SUM(amount * 3.67) >= 40000
AND SUM(CASE WHEN amount * 3.67 < 40000 THEN 1 ELSE 0 END) = COUNT(*)
)
SELECT t."nameDest" AS beneficiary_account, t.step / 24 AS txn_day, COUNT(*) AS transaction_count,
COUNT(DISTINCT t."nameOrig") AS distinct_origin_accounts,
ROUND(CAST(SUM(t.amount * 3.67) AS DECIMAL(18,2)), 2) AS total_aed,
ROUND(CAST(MAX(t.amount * 3.67) AS DECIMAL(18,2)), 2) AS max_transaction_aed
FROM raw.paysim_transactions t
JOIN candidates c ON c.beneficiary_account = t."nameDest" AND c.txn_day = t.step / 24
WHERE t.type IN ('CASH_OUT', 'TRANSFER')
GROUP BY t."nameDest", t.step / 24
ORDER BY total_aed DESC;