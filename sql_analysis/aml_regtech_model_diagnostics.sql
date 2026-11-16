-- Model diagnostics. In DBeaver run each statement with Ctrl+Enter, or the whole file with Alt+X.
-- A: velocity grain and flagged count (flagged z-scores start at 3)
SELECT COUNT(*) AS total_rows,
SUM(CASE WHEN is_velocity_anomaly = TRUE THEN 1 ELSE 0 END) AS flagged_rows,
COUNT(DISTINCT beneficiary_account || '|' || CAST(txn_day AS VARCHAR(10))) AS distinct_account_days,
MIN(CASE WHEN is_velocity_anomaly = TRUE THEN z_score END) AS min_z_flagged
FROM dbt_dev.fct_velocity_anomalies;
-- B: regulation_reference values, STR candidates, VARA proxy rows and exposure
SELECT regulation_reference, COUNT(*) AS row_count,
SUM(CASE WHEN goaml_str_candidate = TRUE THEN 1 ELSE 0 END) AS str_candidates,
SUM(CASE WHEN vara_virtual_asset_flag = TRUE THEN 1 ELSE 0 END) AS vara_rows,
SUM(amount) * 3.67 AS exposure_aed
FROM dbt_dev.fct_regulatory_flags
GROUP BY regulation_reference
ORDER BY exposure_aed DESC;
-- C: structuring coverage and day range
SELECT COUNT(*) AS total_rows,
SUM(CASE WHEN is_structuring_flag = TRUE THEN 1 ELSE 0 END) AS flagged_rows,
MIN(txn_day) AS min_day, MAX(txn_day) AS max_day
FROM dbt_dev.fct_structuring_alerts;
-- D: ML score band by tier (tiers: High 0.70 and above, Medium 0.40 to below 0.70, Low below 0.40)
SELECT ml_risk_tier, COUNT(*) AS n, MIN(ml_fraud_score) AS min_score,
MAX(ml_fraud_score) AS max_score, AVG(ml_fraud_score) AS avg_score
FROM dbt_dev.fct_ml_aml_scores
GROUP BY ml_risk_tier
ORDER BY min_score DESC;
-- E: VARA proxy rows and exposure (the flag is a random 8% draw among CASH_OUT and TRANSFER rows)
SELECT SUM(CASE WHEN vara_virtual_asset_flag = TRUE THEN 1 ELSE 0 END) AS vara_rows,
SUM(CASE WHEN vara_virtual_asset_flag = TRUE THEN amount * 3.67 ELSE 0 END) AS vara_exposure_aed,
SUM(amount * 3.67) AS total_exposure_aed
FROM dbt_dev.fct_regulatory_flags;