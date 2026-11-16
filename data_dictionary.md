# Data Dictionary

UAE FinPay AML & RegTech Compliance Engine — Power BI semantic model (`powerbi/uae_finpay_aml_regtech.SemanticModel`).

Generated from the model definition (TMDL). Table notes cite results reconciled to PostgreSQL at the last refresh. Column lists show names and data types only; business meaning is stated only where the project results support it.

**Source database:** PostgreSQL `aml_db` on `localhost`, schema `dbt_dev` (built by dbt). **Storage mode:** Import. **Currency:** AED amounts use a fixed 3.67 AED/USD rate in the staging layer and in the exposure measures.

## Tables

| Table | Type | Source | Columns | Measures |
|---|---|---|---|---|
| `Rule` | calculated | DAX calculated table | 1 | 4 |
| `dim_account` | import | `dbt_dev.dim_account` | 1 | 0 |
| `fct_aml_transaction_alerts` | import | `dbt_dev.fct_aml_transaction_alerts` | 18 | 12 |
| `fct_dormant_reactivation` | import | `dbt_dev.fct_dormant_reactivation` | 7 | 3 |
| `fct_ml_aml_scores` | import | `dbt_dev.fct_ml_aml_scores` | 3 | 5 |
| `fct_regulatory_flags` | import | `dbt_dev.fct_regulatory_flags` | 10 | 4 |
| `fct_structuring_alerts` | import | `dbt_dev.fct_structuring_alerts` | 7 | 2 |
| `fct_velocity_anomalies` | import | `dbt_dev.fct_velocity_anomalies` | 7 | 2 |
| `int_paysim_aml_rules` | import | `dbt_dev.int_paysim_aml_rules` | 21 | 5 |
| `stg_ieee_fraud_transactions` | import | `dbt_dev.stg_ieee_fraud_transactions` | 8 | 0 |
| `stg_paysim_transactions` | import | `dbt_dev.stg_paysim_transactions` | 8 | 0 |

Power BI also creates two `LocalDateTable_*` tables and one `DateTableTemplate_*` table (auto date/time, built from the `Monitoring Date` column). They are calculated, hold no business data and refresh last.

## Table details

### `Rule`

Calculated lookup table of the five rule names (Balance Inconsistency, High Value, High Risk Type, Balance Depletion, Fraud Linked) used by the rule-concentration measures.

| Column | Type | Note |
|---|---|---|
| `Rule Name` |  |  |

| Measure | DAX | Format |
|---|---|---|
| `Rule Alert Count` | `SWITCH( SELECTEDVALUE(Rule[Rule Name]), "Balance Inconsistency", [Rule Balance Inconsistency Triggers], "High Value", [Rule High Value Triggers], "High Risk Type", [Rule High Risk Type Triggers], "Balance Depletion", [Rule Balance Depletion Triggers], "Fraud Linked", [Rule Fraud Linked Triggers] )` | 0 |
| `Rule Cumulative %` | `VAR CurrentRuleCount = [Rule Alert Count] VAR TotalAllRules = SUMX(ALL(Rule), [Rule Alert Count]) VAR CumulativeCount = SUMX( FILTER(ALL(Rule), [Rule Alert Count] >= CurrentRuleCount), [Rule Alert Count] ) RETURN DIVIDE(CumulativeCount, TotalAllRules)` |  |
| `Alert Rule Count` | `SWITCH( SELECTEDVALUE(Rule[Rule Name]), "Balance Inconsistency", [Alert Rule Count - Balance Inconsistency], "High Value", [Alert Rule Count - High Value], "High Risk Type", [Alert Rule Count - High Risk Type], "Balance Depletion", [Alert Rule Count - Balance Depletion], "Fraud Linked", [Alert Rule Count - Fraud Linked] )` | #,0 |
| `Alert Rule Cumulative %` | `VAR CurrentRule = SELECTEDVALUE(Rule[Rule Name]) VAR CurrentCount = [Alert Rule Count] VAR TotalAllRules = SUMX(ALL(Rule), [Alert Rule Count]) VAR CumulativeCount = SUMX( FILTER( ALL(Rule), VAR ThisCount = [Alert Rule Count] RETURN ThisCount > CurrentCount \\|\\| (ThisCount = CurrentCount && Rule[Rule Name] <= CurrentRule) ), [Alert Rule Count] ) RETURN DIVIDE(CumulativeCount, TotalAllRules)` | 0.0% |

### `dim_account`

Account dimension used to relate the fact tables (all relationships run on the beneficiary account key). 2,722,362 rows at last refresh.

| Column | Type | Note |
|---|---|---|
| `beneficiary_account` | string |  |

### `fct_aml_transaction_alerts`

One row per AML alert on a PaySim transaction (3,164,056 rows). Carries rule-trigger flags, alert risk level, AED amount and the simulated monitoring date.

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
| `rule_balance_inconsistency` | int64 |  |
| `rule_fraud_linked` | int64 |  |
| `rule_high_value_high_risk` | int64 |  |
| `alert_risk_level` | string |  |
| `rules_triggered` | int64 |  |
| `Monitoring Day` | int64 | calculated: `ROUNDUP(fct_aml_transaction_alerts[step] / 24, 0)` (1-based simulated day) |
| `Monitoring Date` | dateTime | calculated: `DATE(2026, 8, 1) + [Monitoring Day] - 1`; format dd-MMM-yyyy; **simulated date** |

| Measure | DAX | Format |
|---|---|---|
| `Total Alerts` | `COUNTROWS(fct_aml_transaction_alerts)` | 0 |
| `Total AED Exposure` | `SUMX(fct_aml_transaction_alerts, fct_aml_transaction_alerts[amount] * 3.67)` | "AED"#,0.00;-"AED"#,0.00;"AED"#,0.00 |
| `Critical Alerts` | `CALCULATE([Total Alerts], fct_aml_transaction_alerts[alert_risk_level] = "CRITICAL")` | 0 |
| `Critical Alert Rate %` | `DIVIDE([Critical Alerts], [Total Alerts], 0)` | 0.0%;-0.0%;0.0% |
| `Monitored Transactions` | `COUNTROWS('stg_paysim_transactions')` | #,0 |
| `High Alerts` | `CALCULATE([Total Alerts], fct_aml_transaction_alerts[alert_risk_level] = "HIGH")` | #,0 |
| `Medium Alerts` | `CALCULATE([Total Alerts], fct_aml_transaction_alerts[alert_risk_level] = "MEDIUM")` | #,0 |
| `Alert Rule Count - Balance Inconsistency` | `SUM(fct_aml_transaction_alerts[rule_balance_inconsistency])` | #,0 |
| `Alert Rule Count - High Value` | `SUM(fct_aml_transaction_alerts[rule_high_value])` | #,0 |
| `Alert Rule Count - High Risk Type` | `SUM(fct_aml_transaction_alerts[rule_high_risk_transaction_type])` | #,0 |
| `Alert Rule Count - Balance Depletion` | `SUM(fct_aml_transaction_alerts[rule_balance_depletion])` | #,0 |
| `Alert Rule Count - Fraud Linked` | `SUM(fct_aml_transaction_alerts[rule_fraud_linked])` | #,0 |

### `fct_dormant_reactivation`

One row per beneficiary transaction record (2,260,844 records, not distinct accounts). Carries a dormant-reactivation flag (75,409 records) and a modelled proliferation-financing proxy flag (64,459 records, a subset of the dormant flag).

| Column | Type | Note |
|---|---|---|
| `beneficiary_account` | string |  |
| `step` | int64 |  |
| `amount_aed` | double |  |
| `prev_step` | int64 |  |
| `days_since_prior_txn` | int64 |  |
| `is_dormant_reactivation_flag` | boolean |  |
| `proliferation_financing_red_flag` | boolean |  |

| Measure | DAX | Format |
|---|---|---|
| `Proliferation Financing Flags` | `CALCULATE(COUNTROWS(fct_dormant_reactivation), fct_dormant_reactivation[proliferation_financing_red_flag] = TRUE)` | 0 |
| `Dormant Reactivations` | `CALCULATE(COUNTROWS(fct_dormant_reactivation), fct_dormant_reactivation[is_dormant_reactivation_flag] = TRUE)` | 0 |
| `Avg Alerts per Flagged Account` | `DIVIDE([Total Alerts], DISTINCTCOUNT(fct_aml_transaction_alerts[beneficiary_account]))` | #,0.0 |

### `fct_ml_aml_scores`

Random Forest scores and risk tiers for 590,540 IEEE-CIS transactions (separate population from the PaySim alerts).

| Column | Type | Note |
|---|---|---|
| `transaction_id` | int64 |  |
| `ml_fraud_score` | double |  |
| `ml_risk_tier` | string | High at score 0.70 or above, Medium at 0.40 to below 0.70, Low below 0.40 (project-defined cut-offs) |

| Measure | DAX | Format |
|---|---|---|
| `High Risk ML Transactions` | `CALCULATE(COUNTROWS(fct_ml_aml_scores), fct_ml_aml_scores[ml_risk_tier] = "High")` | 0 |
| `Medium Risk ML Transactions` | `CALCULATE(COUNTROWS(fct_ml_aml_scores), fct_ml_aml_scores[ml_risk_tier] = "Medium")` | 0 |
| `Low Risk ML Transactions` | `CALCULATE(COUNTROWS(fct_ml_aml_scores), fct_ml_aml_scores[ml_risk_tier] = "Low")` | 0 |
| `ML Scored Transactions` | `COUNTROWS(fct_ml_aml_scores)` | #,0 |
| `Avg ML Fraud Score` | `AVERAGE(fct_ml_aml_scores[ml_fraud_score])` |  |

### `fct_regulatory_flags`

STR-candidate population (2,369,998 rows): every row is a modelled STR candidate; 189,460 also carry the modelled VARA-related proxy flag.

| Column | Type | Note |
|---|---|---|
| `step` | int64 |  |
| `transaction_type` | string |  |
| `amount` | double |  |
| `originator_account` | string |  |
| `beneficiary_account` | string |  |
| `alert_risk_level` | string |  |
| `aml_risk_score` | int64 |  |
| `regulation_reference` | string |  |
| `goaml_str_candidate` | boolean |  |
| `vara_virtual_asset_flag` | boolean | Simulated proxy: 8% random assignment among CASH_OUT and TRANSFER rows; changes if the dbt model is rebuilt |

| Measure | DAX | Format |
|---|---|---|
| `Total STR Candidates` | `CALCULATE(COUNTROWS(fct_regulatory_flags), fct_regulatory_flags[goaml_str_candidate] = TRUE)` | 0 |
| `VARA Flagged Txns` | `CALCULATE(COUNTROWS(fct_regulatory_flags), fct_regulatory_flags[vara_virtual_asset_flag] = TRUE)` | 0 |
| `VARA Exposure AED` | `CALCULATE(SUMX(fct_regulatory_flags, fct_regulatory_flags[amount] * 3.67), fct_regulatory_flags[vara_virtual_asset_flag] = TRUE)` |  |
| `Regulatory Exposure AED` | `SUMX(fct_regulatory_flags, fct_regulatory_flags[amount] * 3.67)` |  |

### `fct_structuring_alerts`

One row per eligible beneficiary-day: CASH_OUT/TRANSFER transactions grouped by beneficiary and simulated day (`step / 24`) with at least three transactions (177,081 rows). `is_structuring_flag` is FALSE on every row under the current rule.

| Column | Type | Note |
|---|---|---|
| `beneficiary_account` | string |  |
| `txn_day` | int64 |  |
| `txn_count` | int64 |  |
| `total_amount` | double |  |
| `total_aed` | double |  |
| `is_structuring_flag` | boolean |  |
| `rule_reference` | string |  |

| Measure | DAX | Format |
|---|---|---|
| `Structuring Alerts` | `COUNTROWS(fct_structuring_alerts)` | #,0 |
| `Structuring Records` | `COUNTROWS(fct_structuring_alerts)` | 0 |

### `fct_velocity_anomalies`

One row per beneficiary account-day (4,679,385 rows); 2,534 are flagged as velocity anomalies.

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

Intermediate rule-evaluation table at monitored-transaction level (before alerting).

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
| `rule_balance_inconsistency` | int64 |  |
| `rule_fraud_linked` | int64 |  |
| `rule_high_value_high_risk` | int64 |  |
| `aml_risk_score` | int64 |  |

| Measure | DAX | Format |
|---|---|---|
| `Rule High Value Triggers` | `SUM(int_paysim_aml_rules[rule_high_value])` | 0 |
| `Rule High Risk Type Triggers` | `SUM(int_paysim_aml_rules[rule_high_risk_transaction_type])` | 0 |
| `Rule Balance Depletion Triggers` | `SUM(int_paysim_aml_rules[rule_balance_depletion])` | 0 |
| `Rule Balance Inconsistency Triggers` | `SUM(int_paysim_aml_rules[rule_balance_inconsistency])` | 0 |
| `Rule Fraud Linked Triggers` | `SUM(int_paysim_aml_rules[rule_fraud_linked])` | 0 |

### `stg_ieee_fraud_transactions`

Staging table for the IEEE-CIS card-fraud dataset used by the ML model.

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

Staging table for the PaySim transactions (6,362,620 monitored transactions).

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

All fact-to-`dim_account` relationships are bidirectional by design. As a result, slicers bound to the alert table reach other fact tables at account level; the report therefore blocks the Risk Level, Transaction Type and Monitoring Period slicers from visuals whose tables have no matching field (see README, *Filter behaviour*).

## Business-rule values

- `regulation_reference` (in `fct_regulatory_flags`) has three values: Balance_Inconsistency (2,308,905), Balance_Depletion (60,982), Fraud_Linked (111). They are project rule categories with an illustrative association to Federal Decree-Law No. 10 of 2025, not article-level mappings.
- `alert_risk_level`: CRITICAL, HIGH, MEDIUM. STR candidates contain CRITICAL and HIGH only.
- `ml_risk_tier`: High, Medium, Low (model-generated tiers over the full scored population).
- `transaction_type`: PaySim types; VARA-related proxy flags occur on CASH_OUT and TRANSFER only (random 8% assignment).
- `Monitoring Date` = 1 Aug 2026 + `Monitoring Day` − 1, where Monitoring Day = ROUNDUP(step / 24). Dates are simulated, not real transaction dates.
