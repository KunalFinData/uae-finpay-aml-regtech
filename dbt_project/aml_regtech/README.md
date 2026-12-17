# aml_regtech (dbt project)

dbt project for UAE FinPay Project 4 (AML Transaction Monitoring & Alert-Triage Analytics). Database `aml_db`, models in schema `dbt_dev`, raw tables in schema `raw`. 16 models, 36 tests.

| Layer | Models |
|---|---|
| staging | `stg_paysim_transactions`, `stg_ieee_fraud_transactions` |
| intermediate | `int_paysim_transaction_features`, `int_paysim_aml_rules` |
| marts (PaySim) | `fct_aml_transaction_alerts`, `fct_regulatory_flags` (high-priority review queue), `fct_structuring_alerts`, `fct_velocity_anomalies`, `fct_dormant_reactivation`, `fct_rule_performance`, `fct_alert_funnel`, `fct_out_of_time_stability`, `dim_account` |
| marts (IEEE-CIS ML) | `fct_ml_aml_scores`, `fct_ml_threshold_analysis`, `fct_ml_score_distribution` |

Build order: `dbt run --exclude fct_ml_aml_scores fct_ml_threshold_analysis fct_ml_score_distribution`; run `notebooks/aml_ml_model.ipynb` (writes the raw ML tables); then `dbt run --select fct_ml_aml_scores fct_ml_threshold_analysis fct_ml_score_distribution` and `dbt test`.

Singular tests cover alert threshold reconciliation, score excluding the fraud label, structuring logic, exclusive and exhaustive ML tiers, rule performance, temporal split reconciliation and ML threshold reconciliation. The PaySim fraud label is evaluation-only.

No credentials are stored in this project; use your own `profiles.yml`.