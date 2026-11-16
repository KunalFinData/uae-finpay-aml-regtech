-- UAE FinPay AML & RegTech: validation checks (data quality, business rules, reconciliation)
-- Run the whole statement on aml_db. Every row should show PASS. CASE WHEN only (no FILTER).
-- Section C holds the figures documented in README.md and COMPLIANCE.md for release v5.1.
WITH checks AS (
SELECT 'A. Data quality' AS check_group, 'PaySim staging rows = raw rows' AS check_name,
 CAST((SELECT COUNT(*) FROM dbt_dev.stg_paysim_transactions) AS DECIMAL(20,2)) AS observed,
 CAST((SELECT COUNT(*) FROM raw.paysim_transactions) AS DECIMAL(20,2)) AS expected,
 CAST(0 AS DECIMAL(20,2)) AS tolerance
UNION ALL SELECT 'A. Data quality', 'IEEE staging rows = raw rows', (SELECT COUNT(*) FROM dbt_dev.stg_ieee_fraud_transactions), (SELECT COUNT(*) FROM raw.ieee_fraud_transactions), 0
UNION ALL SELECT 'A. Data quality', 'PaySim rows with null amount', (SELECT SUM(CASE WHEN amount IS NULL THEN 1 ELSE 0 END) FROM dbt_dev.stg_paysim_transactions), 0, 0
UNION ALL SELECT 'A. Data quality', 'PaySim rows with negative amount', (SELECT SUM(CASE WHEN amount < 0 THEN 1 ELSE 0 END) FROM dbt_dev.stg_paysim_transactions), 0, 0
UNION ALL SELECT 'A. Data quality', 'PaySim rows with a transaction type outside the five known types', (SELECT SUM(CASE WHEN transaction_type NOT IN ('CASH_IN','CASH_OUT','DEBIT','PAYMENT','TRANSFER') THEN 1 ELSE 0 END) FROM dbt_dev.stg_paysim_transactions), 0, 0
UNION ALL SELECT 'A. Data quality', 'IEEE duplicate transaction_id values', (SELECT COUNT(*) - COUNT(DISTINCT transaction_id) FROM dbt_dev.stg_ieee_fraud_transactions), 0, 0
UNION ALL SELECT 'A. Data quality', 'ML scores outside 0 to 1', (SELECT SUM(CASE WHEN ml_fraud_score < 0 OR ml_fraud_score > 1 THEN 1 ELSE 0 END) FROM dbt_dev.fct_ml_aml_scores), 0, 0
UNION ALL SELECT 'A. Data quality', 'ML scored transactions missing from IEEE staging', (SELECT COUNT(*) FROM dbt_dev.fct_ml_aml_scores m WHERE NOT EXISTS (SELECT 1 FROM dbt_dev.stg_ieee_fraud_transactions s WHERE s.transaction_id = m.transaction_id)), 0, 0
UNION ALL SELECT 'B. Business rules', 'Dormant flag rows breaking the 7-day / AED 100,000 rule', (SELECT SUM(CASE WHEN is_dormant_reactivation_flag = true AND (days_since_prior_txn < 7 OR amount_aed < 100000) THEN 1 ELSE 0 END) FROM dbt_dev.fct_dormant_reactivation), 0, 0
UNION ALL SELECT 'B. Business rules', 'PF proxy rows outside the dormant flag', (SELECT SUM(CASE WHEN proliferation_financing_red_flag = true AND is_dormant_reactivation_flag = false THEN 1 ELSE 0 END) FROM dbt_dev.fct_dormant_reactivation), 0, 0
UNION ALL SELECT 'B. Business rules', 'Structuring flag rows breaking the rule (under 3 txns or AED 40,000 or more)', (SELECT SUM(CASE WHEN is_structuring_flag = true AND (txn_count < 3 OR total_aed >= 40000) THEN 1 ELSE 0 END) FROM dbt_dev.fct_structuring_alerts), 0, 0
UNION ALL SELECT 'B. Business rules', 'Structuring-eligible rows with fewer than 3 transactions', (SELECT SUM(CASE WHEN txn_count < 3 THEN 1 ELSE 0 END) FROM dbt_dev.fct_structuring_alerts), 0, 0
UNION ALL SELECT 'B. Business rules', 'Velocity anomaly rows with z-score below 3', (SELECT SUM(CASE WHEN is_velocity_anomaly = true AND z_score < 3 THEN 1 ELSE 0 END) FROM dbt_dev.fct_velocity_anomalies), 0, 0
UNION ALL SELECT 'B. Business rules', 'Flagged velocity accounts all have at least 11 active days (1 = yes)', (SELECT CASE WHEN MIN(t.c) >= 11 THEN 1 ELSE 0 END FROM (SELECT beneficiary_account, COUNT(*) AS c FROM dbt_dev.fct_velocity_anomalies GROUP BY beneficiary_account HAVING SUM(CASE WHEN is_velocity_anomaly = true THEN 1 ELSE 0 END) > 0) t), 1, 0
UNION ALL SELECT 'B. Business rules', 'ML tier outside its score band (High 0.7+, Medium 0.4 to 0.7, Low below 0.4)', (SELECT SUM(CASE WHEN (ml_risk_tier = 'High' AND ml_fraud_score < 0.7) OR (ml_risk_tier = 'Medium' AND (ml_fraud_score < 0.4 OR ml_fraud_score >= 0.7)) OR (ml_risk_tier = 'Low' AND ml_fraud_score >= 0.4) THEN 1 ELSE 0 END) FROM dbt_dev.fct_ml_aml_scores), 0, 0
UNION ALL SELECT 'B. Business rules', 'STR candidates not marked as goAML candidates', (SELECT SUM(CASE WHEN goaml_str_candidate = false THEN 1 ELSE 0 END) FROM dbt_dev.fct_regulatory_flags), 0, 0
UNION ALL SELECT 'B. Business rules', 'STR candidates that are not Critical or High alerts', (SELECT SUM(CASE WHEN alert_risk_level NOT IN ('CRITICAL','HIGH') THEN 1 ELSE 0 END) FROM dbt_dev.fct_regulatory_flags), 0, 0
UNION ALL SELECT 'B. Business rules', 'VARA proxy rows outside CASH_OUT and TRANSFER', (SELECT SUM(CASE WHEN vara_virtual_asset_flag = true AND transaction_type NOT IN ('CASH_OUT','TRANSFER') THEN 1 ELSE 0 END) FROM dbt_dev.fct_regulatory_flags), 0, 0
UNION ALL SELECT 'B. Business rules', 'VARA proxy share of CASH_OUT and TRANSFER candidates (random 8% assignment)', (SELECT ROUND(100.0 * SUM(CASE WHEN vara_virtual_asset_flag = true THEN 1 ELSE 0 END) / SUM(CASE WHEN transaction_type IN ('CASH_OUT','TRANSFER') THEN 1 ELSE 0 END), 2) FROM dbt_dev.fct_regulatory_flags), 8, 0.1
UNION ALL SELECT 'C. Reconciliation', 'Monitored transactions', (SELECT COUNT(*) FROM dbt_dev.int_paysim_transaction_features), 6362620, 0
UNION ALL SELECT 'C. Reconciliation', 'Total alerts', (SELECT COUNT(*) FROM dbt_dev.fct_aml_transaction_alerts), 3164056, 0
UNION ALL SELECT 'C. Reconciliation', 'Critical alerts', (SELECT SUM(CASE WHEN alert_risk_level = 'CRITICAL' THEN 1 ELSE 0 END) FROM dbt_dev.fct_aml_transaction_alerts), 1104186, 0
UNION ALL SELECT 'C. Reconciliation', 'High alerts', (SELECT SUM(CASE WHEN alert_risk_level = 'HIGH' THEN 1 ELSE 0 END) FROM dbt_dev.fct_aml_transaction_alerts), 1265812, 0
UNION ALL SELECT 'C. Reconciliation', 'Medium alerts', (SELECT SUM(CASE WHEN alert_risk_level = 'MEDIUM' THEN 1 ELSE 0 END) FROM dbt_dev.fct_aml_transaction_alerts), 794058, 0
UNION ALL SELECT 'C. Reconciliation', 'Alert exposure AED (amount x 3.67)', (SELECT SUM(amount * 3.67) FROM dbt_dev.fct_aml_transaction_alerts), 3580710852824.10, 100
UNION ALL SELECT 'C. Reconciliation', 'Rule triggers: High Value', (SELECT SUM(rule_high_value) FROM dbt_dev.fct_aml_transaction_alerts), 2932320, 0
UNION ALL SELECT 'C. Reconciliation', 'Rule triggers: High Risk Type', (SELECT SUM(rule_high_risk_transaction_type) FROM dbt_dev.fct_aml_transaction_alerts), 2675870, 0
UNION ALL SELECT 'C. Reconciliation', 'Rule triggers: Balance Inconsistency', (SELECT SUM(rule_balance_inconsistency) FROM dbt_dev.fct_aml_transaction_alerts), 2467115, 0
UNION ALL SELECT 'C. Reconciliation', 'Rule triggers: Balance Depletion', (SELECT SUM(rule_balance_depletion) FROM dbt_dev.fct_aml_transaction_alerts), 1718793, 0
UNION ALL SELECT 'C. Reconciliation', 'Rule triggers: Fraud Linked', (SELECT SUM(rule_fraud_linked) FROM dbt_dev.fct_aml_transaction_alerts), 8213, 0
UNION ALL SELECT 'C. Reconciliation', 'STR candidates', (SELECT COUNT(*) FROM dbt_dev.fct_regulatory_flags), 2369998, 0
UNION ALL SELECT 'C. Reconciliation', 'VARA proxy flags (random; changes if the dbt model is rebuilt)', (SELECT SUM(CASE WHEN vara_virtual_asset_flag = true THEN 1 ELSE 0 END) FROM dbt_dev.fct_regulatory_flags), 189460, 0
UNION ALL SELECT 'C. Reconciliation', 'Structuring-eligible beneficiary-days', (SELECT COUNT(*) FROM dbt_dev.fct_structuring_alerts), 177081, 0
UNION ALL SELECT 'C. Reconciliation', 'Structuring flagged', (SELECT SUM(CASE WHEN is_structuring_flag = true THEN 1 ELSE 0 END) FROM dbt_dev.fct_structuring_alerts), 0, 0
UNION ALL SELECT 'C. Reconciliation', 'Velocity beneficiary-day rows', (SELECT COUNT(*) FROM dbt_dev.fct_velocity_anomalies), 4679385, 0
UNION ALL SELECT 'C. Reconciliation', 'Velocity anomalies flagged', (SELECT SUM(CASE WHEN is_velocity_anomaly = true THEN 1 ELSE 0 END) FROM dbt_dev.fct_velocity_anomalies), 2534, 0
UNION ALL SELECT 'C. Reconciliation', 'Dormant-reactivation records', (SELECT COUNT(*) FROM dbt_dev.fct_dormant_reactivation), 2260844, 0
UNION ALL SELECT 'C. Reconciliation', 'Dormant flag records', (SELECT SUM(CASE WHEN is_dormant_reactivation_flag = true THEN 1 ELSE 0 END) FROM dbt_dev.fct_dormant_reactivation), 75409, 0
UNION ALL SELECT 'C. Reconciliation', 'PF proxy records', (SELECT SUM(CASE WHEN proliferation_financing_red_flag = true THEN 1 ELSE 0 END) FROM dbt_dev.fct_dormant_reactivation), 64459, 0
UNION ALL SELECT 'C. Reconciliation', 'Distinct dormant beneficiaries', (SELECT COUNT(DISTINCT CASE WHEN is_dormant_reactivation_flag = true THEN beneficiary_account END) FROM dbt_dev.fct_dormant_reactivation), 73556, 0
UNION ALL SELECT 'C. Reconciliation', 'Distinct PF proxy beneficiaries', (SELECT COUNT(DISTINCT CASE WHEN proliferation_financing_red_flag = true THEN beneficiary_account END) FROM dbt_dev.fct_dormant_reactivation), 63075, 0
UNION ALL SELECT 'C. Reconciliation', 'ML scored transactions', (SELECT COUNT(*) FROM dbt_dev.fct_ml_aml_scores), 590540, 0
UNION ALL SELECT 'C. Reconciliation', 'ML High tier', (SELECT SUM(CASE WHEN ml_risk_tier = 'High' THEN 1 ELSE 0 END) FROM dbt_dev.fct_ml_aml_scores), 38855, 0
UNION ALL SELECT 'C. Reconciliation', 'ML Medium tier', (SELECT SUM(CASE WHEN ml_risk_tier = 'Medium' THEN 1 ELSE 0 END) FROM dbt_dev.fct_ml_aml_scores), 173250, 0
UNION ALL SELECT 'C. Reconciliation', 'ML Low tier', (SELECT SUM(CASE WHEN ml_risk_tier = 'Low' THEN 1 ELSE 0 END) FROM dbt_dev.fct_ml_aml_scores), 378435, 0
)
SELECT check_group, check_name, observed, expected,
 CASE WHEN ABS(observed - expected) <= tolerance THEN 'PASS' ELSE 'FAIL' END AS status
FROM checks
ORDER BY check_group, check_name;