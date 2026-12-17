# AML Transaction Monitoring & Alert-Triage Analytics

**UAE FinPay (fictional company) - Project 4 of the fintech analytics portfolio** | PostgreSQL | dbt | Python (scikit-learn) | Power BI (DAX, Deneb)

> **Two datasets, never mixed.** The alert funnel, rules, structuring, velocity and dormant-reactivation analytics run on **PaySim** (synthetic mobile-money transactions). The ML fraud-score model runs on the separate **IEEE-CIS** card-fraud dataset. ML tiers do not describe PaySim alerts. UAE FinPay is fictional; nothing here describes a real institution, customer or regulatory filing.

## At a glance

| | |
|---|---|
| Monitored PaySim transactions | 6,362,620 |
| Alerts (project score 35 or more) | 1,344,408 (21.1% of transactions) |
| High-priority review queue (CRITICAL alerts) | 157,979 - a prioritised analyst-review population, nothing is reported or filed |
| CRITICAL tier vs PaySim fraud label | 2.349% fraud rate, lift 18.2x (evaluation only) |
| Alerted transaction value | AED 2.42 trillion (raw PaySim amount x 3.67); review queue AED 784.8 billion |
| Structuring pattern | 177,081 eligible beneficiary-days, 5 flagged |
| Dormant reactivations / high-value (AED 250,000+) | 75,383 / 64,403 (project-defined heuristics) |
| Velocity anomalies | 2,534 of 4,679,385 beneficiary account-days |
| dbt | 16 models, 36 tests passing |
| SQL validation | 62 checks passing, plus 9 ML holdout checks (6 pass/fail, 3 informational) |
| ML model (IEEE-CIS holdout, 118,108 rows, 4,133 fraud) | precision 9.04%, recall 62.45% at the default 0.5 cut-off |

## Alert funnel

| Stage | Transactions | PaySim fraud label hits | Fraud rate | Lift |
|---|---|---|---|---|
| Monitored | 6,362,620 | 8,213 | 0.129% | 1.0x |
| All alerts (score 35+) | 1,344,408 | 8,175 | 0.608% | 4.7x |
| HIGH (score 35-54) | 1,186,429 | 4,464 | 0.376% | 2.9x |
| **CRITICAL (score 55+) = review queue** | 157,979 | 3,711 | 2.349% | 18.2x |
| Not alerted | 5,018,212 | 38 | 0.001% | - |

The PaySim fraud label is **evaluation only**. It is never used in the score.

## What this project demonstrates

A method for building, revising and honestly evaluating rule-based AML transaction monitoring, on synthetic data:

- **Rules (raw PaySim units).** Score = 15 (outbound type: CASH_OUT or TRANSFER) + 20 (High Value: raw amount 500,000 or more, equal to AED 1,835,000 at a fixed 3.67) + 20 (Balance Depletion: outbound, starting balance above 0, amount / balance at or above 1.0). Alert = score 35 or more; CRITICAL 55 or more; HIGH 35-54.
- **Leakage remediation.** The original version (v5.1) scored a fraud-linked rule built from the fraud label and a balance-inconsistency rule, and flagged a random virtual-asset proxy. All three were removed or made diagnostic. Balance inconsistency is an anti-signal in PaySim (45 fraud rows among 2,467,115 triggers). The full-drain "reconciling" pattern (8,008 rows, 100% fraud) is a simulator artefact of how PaySim injects fraud, so it is reported as a diagnostic and not scored.
- **Rule performance table.** Triggers, fraud hits, precision, recall, lift and marginal fraud per rule. Marginal fraud is the fraud-labelled transactions a rule catches that the other scored behavioural rules do not (High Risk Type is compared with High Value and Balance Depletion, High Value with Balance Depletion, Balance Depletion with High Value). It is a pairwise exclusive count, not a sequential allocation, so the column is not expected to sum to total fraud.

| Rule | Triggers | Fraud hits | Precision | Recall | Lift |
|---|---|---|---|---|---|
| High Risk Type | 2,770,409 | 8,213 | 0.296% | 100.0% | 2.3x |
| High Value | 314,301 | 3,864 | 1.229% | 47.0% | 9.5x |
| Balance Depletion | 1,188,086 | 8,022 | 0.675% | 97.7% | 5.2x |

Balance Depletion alone catches 97.7% of PaySim fraud. That reflects how PaySim generates fraud (drain-the-account transfers). It is not a claim about real-world precision.

- **Temporal instability.** Temporal stability split (steps 1-372 vs 373 onward): CRITICAL fraud rate 1.412% vs 7.024%, HIGH 0.232% vs 1.062%. This is documented as time instability in the synthetic data. Thresholds were not retuned.
- **Structuring.** 3 or more outbound transactions to one beneficiary in a simulated day, each under AED 40,000, with an aggregate of AED 40,000 or more: 5 flagged of 177,081 eligible beneficiary-days.

## Units

PaySim amounts are kept in raw units for all rule thresholds. AED figures are an equivalent at a fixed 3.67 (raw x 3.67). No amount was scaled to hit a target alert count and no threshold was set to reach a target volume. Thresholds are project-defined, not regulatory.

## The report (Power BI)

| Page | Content |
|---|---|
| 1. Executive AML Overview | Monitored transactions, total alerts, alerted value, alert rate, alerts by risk level, rule concentration |
| 2. Detection & Investigation | Review queue, HIGH alerts, structuring flagged days, high-value dormant reactivations; rule performance, risk heatmap, beneficiary-days, dormant value split |
| 3. ML & Anomaly Intelligence | ML tier counts and velocity anomalies; tier distribution (IEEE-CIS), average score by tier, velocity anomalies, model governance notes |
| 4. Review Queue Profile | Queue value, queue transfers, critical share of alerts, critical fraud-label rate; value by type, alert funnel (Original vs Revised Rules), temporal stability split, method notes |

### Dashboard preview

![Executive AML Overview](dashboards/01_executive_aml_overview.png)
![Detection & Investigation](dashboards/02_detection_and_investigation.png)
![ML & Anomaly Intelligence](dashboards/03_ml_and_anomaly_intelligence.png)
![Review Queue Profile](dashboards/04_review_queue_profile.png)

### Random Forest feature importance (IEEE-CIS)

![Feature importance](docs/feature_importance.png)

## ML model and holdout threshold analysis (IEEE-CIS)

Random Forest (200 trees, depth 8, balanced class weights) on four features: `transaction_amount`, `card1`, `card2`, `card3`. Stratified 80/20 split (random_state 42): 472,432 training rows, 118,108 holdout rows (4,133 fraud, 3.50%). Importances: card3 51.0%, transaction_amount 28.7%, card2 10.2%, card1 10.1%. Three of the four features are anonymised card fields, so they do not describe AML behaviour.

Holdout-only results by threshold (alert = score at or above the threshold):

| Threshold | Alerts | True positives | False positives | Precision | Recall | Lift |
|---|---|---|---|---|---|---|
| 0.3 | 90,868 | 3,946 | 86,922 | 4.34% | 95.5% | 1.2x |
| 0.5 | 28,542 | 2,581 | 25,961 | 9.04% | 62.4% | 2.6x |
| 0.7 | 7,845 | 1,467 | 6,378 | 18.70% | 35.5% | 5.3x |

Raising the threshold from 0.3 to 0.7 cuts alert volume by 91% but recall falls from 95.5% to 35.5%. Full curves (thresholds 0.00-0.99) and a 0.05-bin score distribution are in `fct_ml_threshold_analysis` and `fct_ml_score_distribution`. These two tables are not in the Power BI report.

The tier visuals (High 38,942 / Medium 178,316 / Low 373,282 of 590,540) cover all scored rows, **including training rows**. Scores are model scores, not calibrated probabilities. Results depend on library versions; the run that produced them (Python 3.12.10, scikit-learn 1.9.0) is recorded in `raw.ml_model_run`.

## Repository contents

| Path | Purpose |
|---|---|
| `powerbi/uae_finpay_aml_regtech.pbip` | Power BI project (PBIR + TMDL, Import mode) |
| `dbt_project/aml_regtech/` | 16 models and 36 tests |
| `notebooks/aml_ml_model.ipynb` | Refits the model, writes scores, threshold tables and the run summary to `raw` |
| `sql_analysis/` | Validation checks (62), ML holdout checks, model diagnostics |
| `data/load_raw.py` | Loads the raw CSV files into PostgreSQL |
| `data_dictionary.md`, `COMPLIANCE.md` | Model documentation; scope, terminology and limitations |

## How to reproduce the data layer

1. Download the IEEE-CIS `train_transaction.csv` and the PaySim log CSV from Kaggle and place them at `data/ieee_fraud/train_transaction.csv` and `data/paysim/PS_20174392719_1491204439457_log.csv` (not committed).
2. Create database `aml_db`, set the password in the environment variable that `data/load_raw.py` reads, then run `python data/load_raw.py` from the repository root.
3. Configure a dbt profile with the name in `dbt_project/aml_regtech/dbt_project.yml` (schema `dbt_dev`).
4. From `dbt_project/aml_regtech`: `dbt run --exclude fct_ml_aml_scores fct_ml_threshold_analysis fct_ml_score_distribution`
5. Run `notebooks/aml_ml_model.ipynb` (writes `raw.ml_aml_scores`, `raw.ml_holdout_thresholds`, `raw.ml_holdout_score_distribution`, `raw.ml_model_run`).
6. `dbt run --select fct_ml_aml_scores fct_ml_threshold_analysis fct_ml_score_distribution`, then `dbt test`.
7. Run `sql_analysis/aml_regtech_validation.sql` and `sql_analysis/aml_regtech_ml_holdout_validation.sql`; every check should show PASS.

## How to open the report

Requires Power BI Desktop and PostgreSQL with `aml_db` / `dbt_dev` built as above. Extract to a short path (for example `C:\Projects\uae-finpay-aml-regtech\`), open `powerbi\uae_finpay_aml_regtech.pbip`, then **Home > Refresh** (Database authentication, `localhost:5432`, database `aml_db`). The refresh loads about 6.4 million transaction rows and takes several minutes; pages stay blank until it completes.

## Limitations

- The method is demonstrated on **synthetic PaySim data**. Volumes, rates and typologies do not represent real UAE activity or real-world precision.
- The PaySim fraud label is used for evaluation only. The drain pattern reflects how PaySim injects fraud.
- Thresholds are project-defined. The high-priority review queue is not a finding of suspicious activity; nothing is reported or filed.
- Temporal split fraud rates differ strongly between halves of the timeline (time instability); thresholds were not retuned.
- Report dates are simulated (1-31 Aug 2026, from the PaySim `step` field).
- PaySim originator IDs are mostly single-use, so repeat-account logic groups by beneficiary.
- Dormant reactivation uses a seven-simulated-day gap; the high-value subset (AED 250,000 or more) is a project-defined heuristic.
- ML precision and recall are holdout-only; tier visuals include training rows; missing card2 / card3 values are filled with 0.

## Author

Kunal - Financial Data Analyst (BI delivery) | GitHub: [KunalFinData](https://github.com/KunalFinData)