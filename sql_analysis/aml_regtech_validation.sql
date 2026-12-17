-- UAE FinPay AML Transaction Monitoring & Alert-Triage Analytics: validation checks (release v6.0)
-- Run the whole statement on aml_db. Every row should show PASS. CASE WHEN only (no FILTER).
-- Section C holds the v6.0 documented figures. Thresholds are project-defined; PaySim data is synthetic.
-- The PaySim fraud label is an evaluation label only: section B proves it is not part of any rule or score.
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
UNION ALL SELECT 'B. Business rules', 'High-value dormant rows outside the dormant flag', (SELECT SUM(CASE WHEN high_value_dormant_reactivation_flag = true AND is_dormant_reactivation_flag = false THEN 1 ELSE 0 END) FROM dbt_dev.fct_dormant_reactivation), 0, 0
UNION ALL SELECT 'B. Business rules', 'Structuring flag rows breaking the rule (3+ txns, each under AED 40,000, total AED 40,000 or more)', (SELECT SUM(CASE WHEN is_structuring_flag = true AND (txn_count < 3 OR max_txn_aed >= 40000 OR total_aed < 40000) THEN 1 ELSE 0 END) FROM dbt_dev.fct_structuring_alerts), 0, 0
UNION ALL SELECT 'B. Business rules', 'Structuring pattern rows that are not flagged (rule must be exhaustive)', (SELECT SUM(CASE WHEN is_structuring_flag = false AND txn_count >= 3 AND max_txn_aed < 40000 AND total_aed >= 40000 THEN 1 ELSE 0 END) FROM dbt_dev.fct_structuring_alerts), 0, 0
UNION ALL SELECT 'B. Business rules', 'Structuring-eligible rows with fewer than 3 transactions', (SELECT SUM(CASE WHEN txn_count < 3 THEN 1 ELSE 0 END) FROM dbt_dev.fct_structuring_alerts), 0, 0
UNION ALL SELECT 'B. Business rules', 'Velocity anomaly rows with z-score below 3', (SELECT SUM(CASE WHEN is_velocity_anomaly = true AND z_score < 3 THEN 1 ELSE 0 END) FROM dbt_dev.fct_velocity_anomalies), 0, 0
UNION ALL SELECT 'B. Business rules', 'Flagged velocity accounts all have at least 11 active days (1 = yes)', (SELECT CASE WHEN MIN(t.c) >= 11 THEN 1 ELSE 0 END FROM (SELECT beneficiary_account, COUNT(*) AS c FROM dbt_dev.fct_velocity_anomalies GROUP BY beneficiary_account HAVING SUM(CASE WHEN is_velocity_anomaly = true THEN 1 ELSE 0 END) > 0) t), 1, 0
UNION ALL SELECT 'B. Business rules', 'ML tier outside its score band (High 0.7+, Medium 0.4 to 0.7, Low below 0.4)', (SELECT SUM(CASE WHEN (ml_risk_tier = 'High' AND ml_fraud_score < 0.7) OR (ml_risk_tier = 'Medium' AND (ml_fraud_score < 0.4 OR ml_fraud_score >= 0.7)) OR (ml_risk_tier = 'Low' AND ml_fraud_score >= 0.4) THEN 1 ELSE 0 END) FROM dbt_dev.fct_ml_aml_scores), 0, 0
UNION ALL SELECT 'B. Business rules', 'Alerts below the score threshold of 35', (SELECT SUM(CASE WHEN aml_risk_score < 35 THEN 1 ELSE 0 END) FROM dbt_dev.fct_aml_transaction_alerts), 0, 0
UNION ALL SELECT 'B. Business rules', 'Alert tier disagreeing with score (CRITICAL 55+, HIGH 35 to 54)', (SELECT SUM(CASE WHEN (alert_risk_level = 'CRITICAL' AND aml_risk_score < 55) OR (alert_risk_level = 'HIGH' AND (aml_risk_score < 35 OR aml_risk_score >= 55)) THEN 1 ELSE 0 END) FROM dbt_dev.fct_aml_transaction_alerts), 0, 0
UNION ALL SELECT 'B. Business rules', 'Alerts outside CASH_OUT and TRANSFER', (SELECT SUM(CASE WHEN transaction_type NOT IN ('CASH_OUT','TRANSFER') THEN 1 ELSE 0 END) FROM dbt_dev.fct_aml_transaction_alerts), 0, 0
UNION ALL SELECT 'B. Business rules', 'Score differing from 15 type + 20 high value + 20 depletion (proves no fraud label or diagnostic in the score)', (SELECT SUM(CASE WHEN aml_risk_score <> 15 * rule_high_risk_transaction_type + 20 * rule_high_value + 20 * rule_balance_depletion THEN 1 ELSE 0 END) FROM dbt_dev.int_paysim_aml_rules), 0, 0
UNION ALL SELECT 'B. Business rules', 'High Value rule rows below raw amount 500,000', (SELECT SUM(CASE WHEN rule_high_value = 1 AND amount < 500000 THEN 1 ELSE 0 END) FROM dbt_dev.int_paysim_aml_rules), 0, 0
UNION ALL SELECT 'B. Business rules', 'Depletion rule rows without a positive starting balance and amount at or above balance', (SELECT SUM(CASE WHEN rule_balance_depletion = 1 AND (originator_balance_before <= 0 OR amount / originator_balance_before < 1.0) THEN 1 ELSE 0 END) FROM dbt_dev.int_paysim_aml_rules), 0, 0
UNION ALL SELECT 'B. Business rules', 'Review queue rows that are not CRITICAL alerts', (SELECT SUM(CASE WHEN alert_risk_level <> 'CRITICAL' THEN 1 ELSE 0 END) FROM dbt_dev.fct_regulatory_flags), 0, 0
UNION ALL SELECT 'B. Business rules', 'Review queue rows not marked high_priority_review_flag', (SELECT SUM(CASE WHEN high_priority_review_flag = false THEN 1 ELSE 0 END) FROM dbt_dev.fct_regulatory_flags), 0, 0
UNION ALL SELECT 'B. Business rules', 'Columns named vara in dbt_dev (VARA proxy removed)', (SELECT COUNT(*) FROM information_schema.columns WHERE table_schema = 'dbt_dev' AND LOWER(column_name) LIKE '%vara%'), 0, 0
UNION ALL SELECT 'C. Reconciliation', 'Monitored transactions', (SELECT COUNT(*) FROM dbt_dev.int_paysim_transaction_features), 6362620, 0
UNION ALL SELECT 'C. Reconciliation', 'PaySim fraud rows (evaluation label)', (SELECT SUM(is_fraud) FROM dbt_dev.int_paysim_aml_rules), 8213, 0
UNION ALL SELECT 'C. Reconciliation', 'Total alerts', (SELECT COUNT(*) FROM dbt_dev.fct_aml_transaction_alerts), 1344408, 0
UNION ALL SELECT 'C. Reconciliation', 'Critical alerts', (SELECT SUM(CASE WHEN alert_risk_level = 'CRITICAL' THEN 1 ELSE 0 END) FROM dbt_dev.fct_aml_transaction_alerts), 157979, 0
UNION ALL SELECT 'C. Reconciliation', 'High alerts', (SELECT SUM(CASE WHEN alert_risk_level = 'HIGH' THEN 1 ELSE 0 END) FROM dbt_dev.fct_aml_transaction_alerts), 1186429, 0
UNION ALL SELECT 'C. Reconciliation', 'Alert exposure AED reconciles to an independent recomputation from staging', (SELECT SUM(amount * 3.67) FROM dbt_dev.fct_aml_transaction_alerts), (SELECT SUM(amount * 3.67) FROM dbt_dev.stg_paysim_transactions WHERE transaction_type IN ('CASH_OUT','TRANSFER') AND (amount >= 500000 OR (originator_balance_before > 0 AND amount / originator_balance_before >= 1.0))), 1
UNION ALL SELECT 'C. Reconciliation', 'High-priority review queue rows (= Critical alerts)', (SELECT COUNT(*) FROM dbt_dev.fct_regulatory_flags), 157979, 0
UNION ALL SELECT 'C. Reconciliation', 'Rule triggers: High Risk Type (all monitored transactions)', (SELECT SUM(rule_high_risk_transaction_type) FROM dbt_dev.int_paysim_aml_rules), 2770409, 0
UNION ALL SELECT 'C. Reconciliation', 'Rule triggers: High Value (raw amount 500,000+)', (SELECT SUM(rule_high_value) FROM dbt_dev.int_paysim_aml_rules), 314301, 0
UNION ALL SELECT 'C. Reconciliation', 'Rule triggers: Balance Depletion (positive balance, amount at or above balance)', (SELECT SUM(rule_balance_depletion) FROM dbt_dev.int_paysim_aml_rules), 1188086, 0
UNION ALL SELECT 'C. Reconciliation', 'Fraud rows in Critical tier (evaluation only)', (SELECT SUM(CASE WHEN aml_risk_score >= 55 THEN is_fraud ELSE 0 END) FROM dbt_dev.int_paysim_aml_rules), 3711, 0
UNION ALL SELECT 'C. Reconciliation', 'Fraud rows in High tier (evaluation only)', (SELECT SUM(CASE WHEN aml_risk_score >= 35 AND aml_risk_score < 55 THEN is_fraud ELSE 0 END) FROM dbt_dev.int_paysim_aml_rules), 4464, 0
UNION ALL SELECT 'C. Reconciliation', 'Fraud rows outside the alert population (evaluation only)', (SELECT SUM(CASE WHEN aml_risk_score < 35 THEN is_fraud ELSE 0 END) FROM dbt_dev.int_paysim_aml_rules), 38, 0
UNION ALL SELECT 'C. Reconciliation', 'Diagnostic: Balance Inconsistency triggers (not scored)', (SELECT SUM(diag_balance_inconsistency) FROM dbt_dev.int_paysim_aml_rules), 2467115, 0
UNION ALL SELECT 'C. Reconciliation', 'Diagnostic: Balance Inconsistency fraud rows (anti-signal)', (SELECT SUM(CASE WHEN diag_balance_inconsistency = 1 THEN is_fraud ELSE 0 END) FROM dbt_dev.int_paysim_aml_rules), 45, 0
UNION ALL SELECT 'C. Reconciliation', 'Diagnostic: full-drain reconciling rows (not scored, simulator artefact)', (SELECT SUM(diag_full_drain_reconciling) FROM dbt_dev.int_paysim_aml_rules), 8008, 0
UNION ALL SELECT 'C. Reconciliation', 'Diagnostic: full-drain reconciling fraud rows', (SELECT SUM(CASE WHEN diag_full_drain_reconciling = 1 THEN is_fraud ELSE 0 END) FROM dbt_dev.int_paysim_aml_rules), 8008, 0
UNION ALL SELECT 'C. Reconciliation', 'Rule-performance mart rows', (SELECT COUNT(*) FROM dbt_dev.fct_rule_performance), 8, 0
UNION ALL SELECT 'C. Reconciliation', 'Alert funnel rows', (SELECT COUNT(*) FROM dbt_dev.fct_alert_funnel), 6, 0
UNION ALL SELECT 'C. Reconciliation', 'Structuring-eligible beneficiary-days', (SELECT COUNT(*) FROM dbt_dev.fct_structuring_alerts), 177081, 0
UNION ALL SELECT 'C. Reconciliation', 'Structuring flagged beneficiary-days', (SELECT SUM(CASE WHEN is_structuring_flag = true THEN 1 ELSE 0 END) FROM dbt_dev.fct_structuring_alerts), 5, 0
UNION ALL SELECT 'C. Reconciliation', 'Velocity beneficiary-day rows', (SELECT COUNT(*) FROM dbt_dev.fct_velocity_anomalies), 4679385, 0
UNION ALL SELECT 'C. Reconciliation', 'Velocity anomalies flagged', (SELECT SUM(CASE WHEN is_velocity_anomaly = true THEN 1 ELSE 0 END) FROM dbt_dev.fct_velocity_anomalies), 2534, 0
UNION ALL SELECT 'C. Reconciliation', 'Dormant-reactivation records', (SELECT COUNT(*) FROM dbt_dev.fct_dormant_reactivation), 2260844, 0
UNION ALL SELECT 'C. Reconciliation', 'Dormant flag records', (SELECT SUM(CASE WHEN is_dormant_reactivation_flag = true THEN 1 ELSE 0 END) FROM dbt_dev.fct_dormant_reactivation), 75383, 0
UNION ALL SELECT 'C. Reconciliation', 'High-value dormant records', (SELECT SUM(CASE WHEN high_value_dormant_reactivation_flag = true THEN 1 ELSE 0 END) FROM dbt_dev.fct_dormant_reactivation), 64403, 0
UNION ALL SELECT 'C. Reconciliation', 'Distinct dormant beneficiaries', (SELECT COUNT(DISTINCT CASE WHEN is_dormant_reactivation_flag = true THEN beneficiary_account END) FROM dbt_dev.fct_dormant_reactivation), 73535, 0
UNION ALL SELECT 'C. Reconciliation', 'Distinct high-value dormant beneficiaries', (SELECT COUNT(DISTINCT CASE WHEN high_value_dormant_reactivation_flag = true THEN beneficiary_account END) FROM dbt_dev.fct_dormant_reactivation), 63023, 0
UNION ALL SELECT 'C. Reconciliation', 'ML scored transactions', (SELECT COUNT(*) FROM dbt_dev.fct_ml_aml_scores), 590540, 0
UNION ALL SELECT 'C. Reconciliation', 'ML High tier', (SELECT SUM(CASE WHEN ml_risk_tier = 'High' THEN 1 ELSE 0 END) FROM dbt_dev.fct_ml_aml_scores), 38942, 0
UNION ALL SELECT 'C. Reconciliation', 'ML Medium tier', (SELECT SUM(CASE WHEN ml_risk_tier = 'Medium' THEN 1 ELSE 0 END) FROM dbt_dev.fct_ml_aml_scores), 178316, 0
UNION ALL SELECT 'C. Reconciliation', 'ML Low tier', (SELECT SUM(CASE WHEN ml_risk_tier = 'Low' THEN 1 ELSE 0 END) FROM dbt_dev.fct_ml_aml_scores), 373282, 0
UNION ALL SELECT 'C. Reconciliation', 'Temporal stability split rows (2 periods x 3 tiers)', (SELECT COUNT(*) FROM dbt_dev.fct_out_of_time_stability), 6, 0
UNION ALL SELECT 'C. Reconciliation', 'Temporal split Critical rows, steps 1-372', (SELECT SUM(CASE WHEN period = 'first_half' AND tier = 'CRITICAL' THEN n ELSE 0 END) FROM dbt_dev.fct_out_of_time_stability), 131596, 0
UNION ALL SELECT 'C. Reconciliation', 'Temporal split Critical fraud rows, steps 1-372 (evaluation only)', (SELECT SUM(CASE WHEN period = 'first_half' AND tier = 'CRITICAL' THEN fraud ELSE 0 END) FROM dbt_dev.fct_out_of_time_stability), 1858, 0
UNION ALL SELECT 'C. Reconciliation', 'Temporal split Critical rows, steps 373+', (SELECT SUM(CASE WHEN period = 'second_half' AND tier = 'CRITICAL' THEN n ELSE 0 END) FROM dbt_dev.fct_out_of_time_stability), 26383, 0
UNION ALL SELECT 'C. Reconciliation', 'Temporal split Critical fraud rows, steps 373+ (evaluation only)', (SELECT SUM(CASE WHEN period = 'second_half' AND tier = 'CRITICAL' THEN fraud ELSE 0 END) FROM dbt_dev.fct_out_of_time_stability), 1853, 0
)
SELECT check_group, check_name, observed, expected,
 CASE WHEN ABS(observed - expected) <= tolerance THEN 'PASS' ELSE 'FAIL' END AS status
FROM checks
ORDER BY check_group, check_name;