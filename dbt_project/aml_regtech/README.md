# aml_regtech (dbt project)

dbt project for UAE FinPay Project 4 (AML & RegTech). Database `aml_db`, models built in schema `dbt_dev`, raw tables in schema `raw`.

| Layer | Models |
|---|---|
| staging | `stg_paysim_transactions`, `stg_ieee_fraud_transactions` |
| intermediate | `int_paysim_transaction_features`, `int_paysim_aml_rules` |
| marts | `fct_aml_transaction_alerts`, `fct_structuring_alerts`, `fct_velocity_anomalies`, `fct_dormant_reactivation`, `fct_regulatory_flags`, `fct_ml_aml_scores`, `dim_account` |

Build order: `dbt run --exclude fct_ml_aml_scores`, run the notebook `notebooks/aml_ml_model.ipynb` (it writes `raw.ml_aml_scores`), then `dbt run --select fct_ml_aml_scores` and `dbt test`.

`fct_regulatory_flags` assigns the VARA-related proxy with `random()`, so rebuilding it changes the VARA counts.

No credentials are stored in this project; use your own `profiles.yml`.