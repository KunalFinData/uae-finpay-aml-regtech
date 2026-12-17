# Data Dictionary

AML Transaction Monitoring & Alert-Triage Analytics - Power BI semantic model (`powerbi/uae_finpay_aml_regtech.SemanticModel`).

Generated from the model definition (TMDL). Column lists show names and data types; measures show their DAX. **Source database:** PostgreSQL `aml_db`, schema `dbt_dev` (built by dbt). **Storage mode:** Import. **Currency:** AED amounts use a fixed 3.67 AED per raw PaySim unit; rules run in raw units.

PaySim tables (alerts, rules, structuring, velocity, dormant reactivation, review queue, rule performance, funnel, temporal split) and IEEE-CIS tables (ML scores) are separate populations. The PaySim fraud label (`is_fraud`) is evaluation-only and is not part of any score.

## Tables

| Table | Source | Columns | Measures |
|---|---|---|---|
| `DateTableTemplate_4315f356-b82c-47dd-a7da-5272d186275f` | calculated | 7 | 0 |
| `dim_account` | dbt_dev.dim_account | 1 | 0 |
| `fct_alert_funnel` | dbt_dev.fct_alert_funnel | 9 | 0 |
| `fct_aml_transaction_alerts` | dbt_dev.fct_aml_transaction_alerts | 15 | 10 |
| `fct_dormant_reactivation` | dbt_dev.fct_dormant_reactivation | 7 | 3 |
| `fct_ml_aml_scores` | dbt_dev.fct_ml_aml_scores | 3 | 5 |
| `fct_out_of_time_stability` | dbt_dev.fct_out_of_time_stability | 5 | 0 |
| `fct_regulatory_flags` | dbt_dev.fct_regulatory_flags | 8 | 3 |
| `fct_rule_performance` | dbt_dev.fct_rule_performance | 11 | 0 |
| `fct_structuring_alerts` | dbt_dev.fct_structuring_alerts | 8 | 3 |
| `fct_velocity_anomalies` | dbt_dev.fct_velocity_anomalies | 7 | 2 |
| `int_paysim_aml_rules` | dbt_dev.int_paysim_aml_rules | 18 | 3 |
| `LocalDateTable_0f40c371-1715-4cf1-9cc6-82b972392260` | calculated | 7 | 0 |
| `LocalDateTable_0f77484f-51dc-4bd9-ad38-cbbadfa28e65` | calculated | 7 | 0 |
| `Rule` | calculated | 1 | 4 |
| `stg_ieee_fraud_transactions` | dbt_dev.stg_ieee_fraud_transactions | 8 | 0 |
| `stg_paysim_transactions` | dbt_dev.stg_paysim_transactions | 8 | 0 |

## Table details

### `DateTableTemplate_4315f356-b82c-47dd-a7da-5272d186275f`

| Column | Type | Note |
|---|---|---|
| `Date` | dateTime |  |
| `Year` | int64 | calculated: `YEAR([Date])` |
| `MonthNo` | int64 | calculated: `MONTH([Date])` |
| `Month` | string | calculated: `FORMAT([Date], "MMMM")` |
| `QuarterNo` | int64 | calculated: `INT(([MonthNo] + 2) / 3)` |
| `Quarter` | string | calculated: `"Qtr " & [QuarterNo]` |
| `Day` | int64 | calculated: `DAY([Date]) hierarchy 'Date Hierarchy' level Year column: Year level Quarter column: Quarter level Month column: Month level Day column: Day` |


### `dim_account`

| Column | Type | Note |
|---|---|---|
| `beneficiary_account` | string |  |


### `fct_alert_funnel`

| Column | Type | Note |
|---|---|---|
| `sort_order` | int64 |  |
| `stage` | string |  |
| `value_source` | string |  |
| `alerts` | int64 |  |
| `share_of_transactions_pct` | double |  |
| `fraud_hits` | int64 |  |
| `precision_pct` | double |  |
| `recall_pct` | double |  |
| `lift` | double |  |


### `fct_aml_transaction_alerts`

| Column | Type | Note |
|---|---|---|
| `step` | int64 |  |
| `transaction_type` | string |  |
| `amount` | double |  |
| `originator_account` | string |  |
| `beneficiary_account` | string |  |
| `transaction_direction` | string |  |
| `amount_band` | string |  |
| `aml_risk_score` | int64 |  |
| `rule_high_value` | int64 |  |
| `rule_high_risk_transaction_type` | int64 |  |
| `rule_balance_depletion` | int64 |  |
| `alert_risk_level` | string |  |
| `rules_triggered` | int64 |  |
| `Monitoring Day` |  | calculated: `ROUNDUP(fct_aml_transaction_alerts[step] / 24, 0)` |
| `Monitoring Date` |  | calculated: ```` DATE(2026, 8, 1) + fct_aml_transaction_alerts[Monitoring Day] - 1 isDefault relationship: 630fb487-50c4-4e92-8864-a7f2fad6bec7 defaultHierarchy: LocalDateTable_0f77484f-51dc-4bd9-ad38-cbbadfa28e65.'Date Hierarchy'` |

| Measure | DAX | Format |
|---|---|---|
| `Total Alerts` | `COUNTROWS(fct_aml_transaction_alerts)` | 0 |
| `Alerted Transaction Value` | `SUMX(fct_aml_transaction_alerts, fct_aml_transaction_alerts[amount] * 3.67)` | "AED"#,0.00;-"AED"#,0.00;"AED"#,0.00 |
| `Critical Alerts` | `CALCULATE([Total Alerts], fct_aml_transaction_alerts[alert_risk_level] = "CRITICAL")` | 0 |
| `Critical Alert Rate %` | `DIVIDE([Critical Alerts], [Total Alerts], 0)` | 0.0%;-0.0%;0.0% |
| `Monitored Transactions` | `COUNTROWS('stg_paysim_transactions')` | #,0 |
| `High Alerts` | `CALCULATE([Total Alerts], fct_aml_transaction_alerts[alert_risk_level] = "HIGH")` | #,0 |
| `Alert Rate %` | `DIVIDE([Total Alerts], [Monitored Transactions], 0)` | 0.0% |
| `Alert Rule Count - High Value` | `SUM(fct_aml_transaction_alerts[rule_high_value])` | #,0 |
| `Alert Rule Count - High Risk Type` | `SUM(fct_aml_transaction_alerts[rule_high_risk_transaction_type])` | #,0 |
| `Alert Rule Count - Balance Depletion` | `SUM(fct_aml_transaction_alerts[rule_balance_depletion])` | #,0 |

### `fct_dormant_reactivation`

| Column | Type | Note |
|---|---|---|
| `beneficiary_account` | string |  |
| `step` | int64 |  |
| `amount_aed` | double |  |
| `prev_step` | int64 |  |
| `days_since_prior_txn` | int64 |  |
| `is_dormant_reactivation_flag` | boolean |  |
| `high_value_dormant_reactivation_flag` | boolean |  |

| Measure | DAX | Format |
|---|---|---|
| `High-Value Dormant Reactivations` | `CALCULATE(COUNTROWS(fct_dormant_reactivation), fct_dormant_reactivation[high_value_dormant_reactivation_flag] = TRUE)` | 0 |
| `Dormant Reactivations` | `CALCULATE(COUNTROWS(fct_dormant_reactivation), fct_dormant_reactivation[is_dormant_reactivation_flag] = TRUE)` | 0 |
| `Avg Alerts per Flagged Account` | `DIVIDE([Total Alerts], DISTINCTCOUNT(fct_aml_transaction_alerts[beneficiary_account]))` | #,0.0 |

### `fct_ml_aml_scores`

| Column | Type | Note |
|---|---|---|
| `transaction_id` | int64 |  |
| `ml_fraud_score` | double |  |
| `ml_risk_tier` | string |  |

| Measure | DAX | Format |
|---|---|---|
| `High Risk ML Transactions` | `CALCULATE(COUNTROWS(fct_ml_aml_scores), fct_ml_aml_scores[ml_risk_tier] = "High")` | 0 |
| `Medium Risk ML Transactions` | `CALCULATE(COUNTROWS(fct_ml_aml_scores), fct_ml_aml_scores[ml_risk_tier] = "Medium")` | 0 |
| `Low Risk ML Transactions` | `CALCULATE(COUNTROWS(fct_ml_aml_scores), fct_ml_aml_scores[ml_risk_tier] = "Low")` | 0 |
| `ML Scored Transactions` | `COUNTROWS(fct_ml_aml_scores)` | #,0 |
| `Avg ML Fraud Score` | `AVERAGE(fct_ml_aml_scores[ml_fraud_score])` |  |

### `fct_out_of_time_stability`

| Column | Type | Note |
|---|---|---|
| `period` | string |  |
| `tier` | string |  |
| `n` | int64 |  |
| `fraud` | int64 |  |
| `fraud_rate_pct` | double |  |


### `fct_regulatory_flags`

| Column | Type | Note |
|---|---|---|
| `step` | int64 |  |
| `transaction_type` | string |  |
| `amount` | double |  |
| `originator_account` | string |  |
| `beneficiary_account` | string |  |
| `alert_risk_level` | string |  |
| `aml_risk_score` | int64 |  |
| `high_priority_review_flag` | boolean |  |

| Measure | DAX | Format |
|---|---|---|
| `High-Priority Review Queue` | `COUNTROWS(fct_regulatory_flags)` | 0 |
| `Review-Queue Transaction Value` | `SUMX(fct_regulatory_flags, fct_regulatory_flags[amount] * 3.67)` |  |
| `Review Queue Transfers` | `CALCULATE([High-Priority Review Queue], fct_regulatory_flags[transaction_type] = "TRANSFER")` | #,0 |
| `Critical Share of Alerts %` | `DIVIDE([High-Priority Review Queue], [Total Alerts], 0)` | 0.0% |
| `Critical Tier Fraud-Label Rate %` | `DIVIDE(CALCULATE(SUM(int_paysim_aml_rules[is_fraud]), int_paysim_aml_rules[aml_risk_score] >= 55), CALCULATE(COUNTROWS(int_paysim_aml_rules), int_paysim_aml_rules[aml_risk_score] >= 55), 0)` (evaluation only) | 0.000% |

### `fct_rule_performance`

| Column | Type | Note |
|---|---|---|
| `rule_name` | string |  |
| `rule_role` | string |  |
| `sort_order` | int64 |  |
| `trigger_volume` | int64 |  |
| `share_of_transactions_pct` | double |  |
| `fraud_hits` | int64 |  |
| `precision_pct` | double |  |
| `recall_pct` | double |  |
| `lift` | double |  |
| `overlap_rows` | int64 |  |
| `marginal_fraud_hits` | int64 | Fraud-labelled rows caught by this rule and not by the other scored behavioural rules (evaluation only; pairwise exclusive, not additive). Null for diagnostics and tiers. |


### `fct_structuring_alerts`

| Column | Type | Note |
|---|---|---|
| `beneficiary_account` | string |  |
| `txn_day` | int64 |  |
| `txn_count` | int64 |  |
| `total_amount` | double |  |
| `total_aed` | double |  |
| `is_structuring_flag` | boolean |  |
| `rule_reference` | string |  |
| `max_txn_aed` | double |  |

| Measure | DAX | Format |
|---|---|---|
| `Structuring Alerts` | `COUNTROWS(fct_structuring_alerts)` | #,0 |
| `Structuring Records` | `COUNTROWS(fct_structuring_alerts)` | 0 |
| `Structuring Flagged Days` | `CALCULATE(COUNTROWS(fct_structuring_alerts), fct_structuring_alerts[is_structuring_flag] = TRUE)` | #,0 |

### `fct_velocity_anomalies`

| Column | Type | Note |
|---|---|---|
| `beneficiary_account` | string |  |
| `txn_day` | int64 |  |
| `daily_total_aed` | double |  |
| `avg_period_aed` | double |  |
| `stddev_period_aed` | double |  |
| `z_score` | double |  |
| `is_velocity_anomaly` | boolean |  |

| Measure | DAX | Format |
|---|---|---|
| `Velocity Anomalies` | `CALCULATE(COUNTROWS(fct_velocity_anomalies), fct_velocity_anomalies[is_velocity_anomaly] = TRUE)` | 0 |
| `Avg Z-Score (Flagged)` | `CALCULATE(AVERAGE(fct_velocity_anomalies[z_score]), fct_velocity_anomalies[is_velocity_anomaly] = TRUE)` |  |

### `int_paysim_aml_rules`

| Column | Type | Note |
|---|---|---|
| `step` | int64 |  |
| `transaction_type` | string |  |
| `amount` | double |  |
| `originator_account` | string |  |
| `beneficiary_account` | string |  |
| `originator_balance_before` | double |  |
| `originator_balance_after` | double |  |
| `originator_balance_change` | double |  |
| `amount_to_balance_ratio` | double |  |
| `amount_band` | string |  |
| `transaction_direction` | string |  |
| `is_high_value` | int64 |  |
| `is_high_risk_transaction_type` | int64 |  |
| `is_fraud` | int64 |  |
| `rule_high_value` | int64 |  |
| `rule_high_risk_transaction_type` | int64 |  |
| `rule_balance_depletion` | int64 |  |
| `aml_risk_score` | int64 |  |

| Measure | DAX | Format |
|---|---|---|
| `Rule High Value Triggers` | `SUM(int_paysim_aml_rules[rule_high_value])` | 0 |
| `Rule High Risk Type Triggers` | `SUM(int_paysim_aml_rules[rule_high_risk_transaction_type])` | 0 |
| `Rule Balance Depletion Triggers` | `SUM(int_paysim_aml_rules[rule_balance_depletion])` | 0 |

### `LocalDateTable_0f40c371-1715-4cf1-9cc6-82b972392260`

| Column | Type | Note |
|---|---|---|
| `Date` | dateTime |  |
| `Year` | int64 | calculated: `YEAR([Date])` |
| `MonthNo` | int64 | calculated: `MONTH([Date])` |
| `Month` | string | calculated: `FORMAT([Date], "MMMM")` |
| `QuarterNo` | int64 | calculated: `INT(([MonthNo] + 2) / 3)` |
| `Quarter` | string | calculated: `"Qtr " & [QuarterNo]` |
| `Day` | int64 | calculated: `DAY([Date]) hierarchy 'Date Hierarchy' level Year column: Year level Quarter column: Quarter level Month column: Month level Day column: Day` |


### `LocalDateTable_0f77484f-51dc-4bd9-ad38-cbbadfa28e65`

| Column | Type | Note |
|---|---|---|
| `Date` | dateTime |  |
| `Year` | int64 | calculated: `YEAR([Date])` |
| `MonthNo` | int64 | calculated: `MONTH([Date])` |
| `Month` | string | calculated: `FORMAT([Date], "MMMM")` |
| `QuarterNo` | int64 | calculated: `INT(([MonthNo] + 2) / 3)` |
| `Quarter` | string | calculated: `"Qtr " & [QuarterNo]` |
| `Day` | int64 | calculated: `DAY([Date]) hierarchy 'Date Hierarchy' level Year column: Year level Quarter column: Quarter level Month column: Month level Day column: Day` |


### `Rule`

| Column | Type | Note |
|---|---|---|
| `Rule Name` |  |  |

| Measure | DAX | Format |
|---|---|---|
| `Rule Alert Count` | `SWITCH( SELECTEDVALUE(Rule[Rule Name]), "High Value", [Rule High Value Triggers], "High Risk Type", [Rule High Risk Type Triggers], "Balance Depletion", [Rule Balance Depletion Triggers] )` | 0 |
| `Rule Cumulative %` | `VAR CurrentRuleCount = [Rule Alert Count] VAR TotalAllRules = SUMX(ALL(Rule), [Rule Alert Count]) VAR CumulativeCount = SUMX( FILTER(ALL(Rule), [Rule Alert Count] >= CurrentRuleCount), [Rule Alert Count] ) RETURN DIVIDE(CumulativeCount, TotalAllRules)` |  |
| `Alert Rule Count` | `SWITCH( SELECTEDVALUE(Rule[Rule Name]), "High Value", [Alert Rule Count - High Value], "High Risk Type", [Alert Rule Count - High Risk Type], "Balance Depletion", [Alert Rule Count - Balance Depletion] )` | #,0 |
| `Alert Rule Cumulative %` | `VAR CurrentRule = SELECTEDVALUE(Rule[Rule Name]) VAR CurrentCount = [Alert Rule Count] VAR TotalAllRules = SUMX(ALL(Rule), [Alert Rule Count]) VAR CumulativeCount = SUMX( FILTER( ALL(Rule), VAR ThisCount = [Alert Rule Count] RETURN ThisCount > CurrentCount \|\| (ThisCount = CurrentCount && Rule[Rule Name] <= CurrentRule) ), [Alert Rule Count] ) RETURN DIVIDE(CumulativeCount, TotalAllRules)` | 0.0% |

### `stg_ieee_fraud_transactions`

| Column | Type | Note |
|---|---|---|
| `transaction_id` | int64 |  |
| `is_fraud` | int64 |  |
| `transaction_dt` | int64 |  |
| `transaction_amount` | double |  |
| `card1` | int64 |  |
| `card2` | double |  |
| `card3` | double |  |
| `card4` | string |  |


### `stg_paysim_transactions`

| Column | Type | Note |
|---|---|---|
| `step` | int64 |  |
| `transaction_type` | string |  |
| `amount` | double |  |
| `originator_account` | string |  |
| `originator_balance_before` | double |  |
| `originator_balance_after` | double |  |
| `beneficiary_account` | string |  |
| `is_fraud` | int64 |  |


## Relationships

| From | To | Cross-filter | Active |
|---|---|---|---|
| `fct_ml_aml_scores.transaction_id` | `stg_ieee_fraud_transactions.transaction_id` | bothDirections | true |
| `int_paysim_aml_rules.beneficiary_account` | `dim_account.beneficiary_account` | bothDirections | true |
| `fct_aml_transaction_alerts.beneficiary_account` | `dim_account.beneficiary_account` | bothDirections | true |
| `stg_paysim_transactions.beneficiary_account` | `dim_account.beneficiary_account` | bothDirections | true |
| `fct_regulatory_flags.beneficiary_account` | `dim_account.beneficiary_account` | bothDirections | true |
| `fct_dormant_reactivation.beneficiary_account` | `dim_account.beneficiary_account` | bothDirections | true |
| `fct_structuring_alerts.beneficiary_account` | `dim_account.beneficiary_account` | bothDirections | true |
| `fct_velocity_anomalies.beneficiary_account` | `dim_account.beneficiary_account` | bothDirections | true |
| `fct_aml_transaction_alerts.'Monitoring Date'` | `LocalDateTable_0f77484f-51dc-4bd9-ad38-cbbadfa28e65.Date` | single | true |

## Business-rule values

- `alert_risk_level`: CRITICAL (score 55+) and HIGH (35-54). The high-priority review queue is the CRITICAL alerts (`high_priority_review_flag`).
- Score = 15 outbound type + 20 High Value (raw amount 500,000 or more) + 20 Balance Depletion. Balance inconsistency and full-drain reconciling are diagnostics and are not scored.
- `ml_risk_tier`: High (0.70+), Medium (0.40 to below 0.70), Low (below 0.40); project-defined cut-offs on model scores for the separate IEEE-CIS population.
- `Monitoring Date` = 1 Aug 2026 + Monitoring Day - 1, where Monitoring Day = ROUNDUP(step / 24). Dates are simulated.
- Rule-trigger counts overlap and must not be summed as unique alerts.
