-- Model diagnostics (v6.0). In DBeaver run each statement with Ctrl+Enter, or the whole file with Alt+X.
-- A: velocity grain and flagged count (flagged z-scores start at 3)
SELECT COUNT(*) AS total_rows, SUM(CASE WHEN is_velocity_anomaly = TRUE THEN 1 ELSE 0 END) AS flagged_rows, COUNT(DISTINCT beneficiary_account || '|' || CAST(txn_day AS VARCHAR(10))) AS distinct_account_days, MIN(CASE WHEN is_velocity_anomaly = TRUE THEN z_score END) AS min_z_flagged FROM dbt_dev.fct_velocity_anomalies;
-- B: high-priority review queue (CRITICAL alerts) by transaction type
SELECT alert_risk_level, transaction_type, COUNT(*) AS review_queue_rows, SUM(amount) * 3.67 AS exposure_aed FROM dbt_dev.fct_regulatory_flags GROUP BY alert_risk_level, transaction_type ORDER BY transaction_type;
-- C: structuring coverage and day range
SELECT COUNT(*) AS total_rows, SUM(CASE WHEN is_structuring_flag = TRUE THEN 1 ELSE 0 END) AS flagged_rows, MIN(txn_day) AS min_day, MAX(txn_day) AS max_day FROM dbt_dev.fct_structuring_alerts;
-- D: ML score band by tier (High 0.70 and above, Medium 0.40 to below 0.70, Low below 0.40)
SELECT ml_risk_tier, COUNT(*) AS n, MIN(ml_fraud_score) AS min_score, MAX(ml_fraud_score) AS max_score, AVG(ml_fraud_score) AS avg_score FROM dbt_dev.fct_ml_aml_scores GROUP BY ml_risk_tier ORDER BY min_score DESC;
-- E: diagnostics kept out of the score (PaySim fraud label used for evaluation only)
SELECT SUM(diag_full_drain_reconciling) AS full_drain_rows, SUM(CASE WHEN diag_full_drain_reconciling = 1 THEN is_fraud ELSE 0 END) AS full_drain_fraud, SUM(diag_balance_inconsistency) AS balance_inconsistency_rows, SUM(CASE WHEN diag_balance_inconsistency = 1 THEN is_fraud ELSE 0 END) AS balance_inconsistency_fraud FROM dbt_dev.int_paysim_aml_rules;
-- F: the structuring beneficiary-days (sub-threshold aggregation)
SELECT beneficiary_account, txn_day, txn_count, total_aed, max_txn_aed FROM dbt_dev.fct_structuring_alerts WHERE is_structuring_flag = TRUE ORDER BY txn_day;
