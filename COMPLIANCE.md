# COMPLIANCE.md - Scope, Terminology and Limitations

UAE FinPay is a **fictional company** created for this portfolio. The project demonstrates alert-triage analytics on **synthetic PaySim data** and public IEEE-CIS data. It is not a compliance system, not legal or regulatory advice, and has not been reviewed by a regulator, a money-laundering reporting officer (MLRO) or counsel.

## 1. Required statements

1. The method is demonstrated on synthetic PaySim data; results do not describe real activity.
2. The PaySim fraud label is used for evaluation only and is not part of any score.
3. The full-drain pattern (8,008 rows, 100% fraud) reflects how PaySim injects fraud; it is a diagnostic, not an alert rule.
4. All thresholds are project-defined, not regulatory.
5. The high-priority review queue is a prioritised analyst-review population. Nothing is reported or filed.
6. Temporal instability: CRITICAL fraud rate is 1.412% in steps 1-372 and 7.024% from step 373; thresholds were not retuned.

## 2. Intended use

- Show how monitoring alerts can be organised, prioritised and evaluated in a BI report.
- Make every number traceable to a table, a definition and a population.
- Keep three stages apart: **eligible**, **alerted / flagged**, **reviewed or filed**. This project stops at *alerted*.

## UAE AML/CFT context (illustrative, not legal advice)

The main federal framework, checked in December 2026:

- **Federal Decree-Law No. 10 of 2025** on anti-money laundering and combating the financing of terrorism and proliferation financing. It replaced Federal Decree-Law No. 20 of 2018 ([official text, UAE FIU](https://uaefiu.gov.ae/media/n5mflqwo/federal-decree-10-2025.pdf)).
- **Cabinet Resolution No. 134 of 2025**, its Executive Regulations, which replaced Cabinet Decision No. 10 of 2019 ([CBUAE Rulebook](https://rulebook.centralbank.ae/en/rulebook/cabinet-resolution-no-134-2025-regarding-executive-regulations-federal-decree-law-no-10)).
- Suspicious transaction reports go to the UAE Financial Intelligence Unit through its goAML system ([UAE FIU](https://uaefiu.gov.ae/en/policies-guidance/understanding-the-law)).
- Regulated firms are expected to take a risk-based approach, with customer due diligence, ongoing monitoring, reporting, record keeping and compliance officer (MLRO) oversight. Supervisors, including the CBUAE, issue further requirements and guidance.

**This project does not implement or satisfy that framework.** It demonstrates alert triage only. It performs no customer due diligence or sanctions screening, files no reports and is not a compliance system. All thresholds and rules are project-defined; none is a CBUAE threshold.

| Project concept | UAE AML/CFT concept | What this project does |
|---|---|---|
| Alert | Monitoring alert | Flags transactions using a project score |
| High-priority review queue | Analyst triage | Prioritises CRITICAL alerts for review |
| None | Suspicious transaction report (STR) to the UAE FIU | Not performed; nothing is filed |
| ML risk tier | Model-assisted prioritisation | Ranks transactions; not a suspicious-activity determination |
| Rule performance | Backtesting and tuning | Evaluates rules against the synthetic label |

What real-world alignment would require:

- Compliance officer (MLRO) sign-off.
- Threshold validation against the institution's risk appetite.
- Documented model governance and monitoring.
- Customer due diligence and sanctions screening integration.
- An STR workflow, audit trail and record retention.
- Legal review before any filing.

## 3. What the project does not do

- It does not confirm suspicious activity, determine that a transaction is money laundering, or file anything.
- It does not screen virtual-asset providers.
- It does not apply official thresholds or map rules to legal obligations.

## 4. Terminology

| Term | Meaning here |
|---|---|
| Alert | A PaySim transaction with project score 35 or more (CRITICAL 55+, HIGH 35-54) |
| High-priority review queue | CRITICAL alerts (157,979); table `fct_regulatory_flags`, column `high_priority_review_flag` |
| STR | A suspicious transaction report actually filed by a reporting entity. None is filed or implied |
| Eligible group | A beneficiary-day with 3 or more CASH_OUT/TRANSFER transactions; not a flag |
| ML risk tier | High (0.70+), Medium (0.40 to below 0.70), Low (below 0.40) band of a model score |
| Diagnostic | A measured pattern reported for evaluation and not scored |

## 5. Indicator register

| Indicator | Table | Count | Status |
|---|---|---|---|
| Alerts | `fct_aml_transaction_alerts` | 1,344,408 (CRITICAL 157,979; HIGH 1,186,429) | Rule-based, project-defined |
| High-priority review queue | `fct_regulatory_flags` | 157,979 | Prioritised review population |
| Rule performance | `fct_rule_performance` | 8 rows | Evaluation against the fraud label |
| Alert funnel | `fct_alert_funnel` | 6 rows | Evaluation only |
| Temporal stability split | `fct_out_of_time_stability` | 6 rows (2 periods x 3 tiers) | Evaluation only |
| Structuring | `fct_structuring_alerts` | 177,081 eligible; 5 flagged | Rule-based |
| Velocity anomalies | `fct_velocity_anomalies` | 2,534 of 4,679,385 | Statistical flag (z-score 3 or more) |
| Dormant reactivation | `fct_dormant_reactivation` | 75,383 of 2,260,844 records (73,535 distinct beneficiaries) | Heuristic |
| High-value dormant reactivation | `fct_dormant_reactivation` | 64,403 (63,023 distinct) | Project-defined subset of the dormant flag (AED 250,000+) |
| ML risk tiers | `fct_ml_aml_scores` | 590,540 scored (High 38,942; Medium 178,316; Low 373,282) | Model output on IEEE-CIS |
| ML threshold analysis | `fct_ml_threshold_analysis`, `fct_ml_score_distribution` | 100 thresholds; 20 bins | Holdout only |

Rule-trigger counts overlap and must not be summed as unique alerts. Distinct-account counts differ from record counts.

## 6. Project-defined parameters

| Parameter | Value |
|---|---|
| Rule weights | 15 outbound type, 20 High Value, 20 Balance Depletion |
| Alert / tier thresholds | Alert 35+; CRITICAL 55+; HIGH 35-54 |
| High Value | raw amount 500,000 or more (AED 1,835,000 at 3.67) |
| Balance Depletion | outbound, starting balance above 0, amount / balance at or above 1.0 |
| Structuring | 3+ outbound per beneficiary-day, each under AED 40,000, aggregate AED 40,000 or more |
| Dormant gap | 7 simulated days (PaySim spans about 31 days) |
| AED equivalent | fixed 3.67 per raw unit; rules evaluated in raw units |
| ML tiers | High 0.70+, Medium 0.40 to below 0.70, Low below 0.40 |

No amount was scaled and no threshold was tuned to reach a target alert count.

## 7. Leakage remediation (v5.1 to v6)

- A fraud-linked rule that used the PaySim label was removed from scoring.
- Balance inconsistency (45 fraud rows among 2,467,115 triggers) is an anti-signal and is kept as a diagnostic only.
- The full-drain reconciling pattern is a simulator artefact and is a diagnostic only.
- A randomly assigned virtual-asset proxy flag was removed everywhere.
- A singular dbt test proves that the score equals 15 + 20 + 20 and uses no label or diagnostic.

## 8. Data limitations

- PaySim and IEEE-CIS are synthetic or public; volumes, ratios and typologies are not representative of real activity.
- PaySim has no customer identity data and no confirmed AML outcomes.
- Report dates are simulated (1-31 Aug 2026) from the PaySim `step` field.
- Alerts and ML scores come from different datasets and are not linked.

## 9. Model governance (ML)

- Random Forest on IEEE-CIS (features `transaction_amount`, `card1`, `card2`, `card3`; balanced class weights; missing values filled with 0). Trained on 472,432 rows, evaluated on 118,108 holdout rows (4,133 fraud, 3.50%).
- Default decision rule: precision 9.04%, recall 62.45%. Threshold analysis at 0.3 / 0.5 / 0.7 gives precision 4.34% / 9.04% / 18.70% and recall 95.5% / 62.4% / 35.5%. Most flagged transactions are not fraud at every threshold shown.
- Importances: card3 51.0%, transaction_amount 28.7%, card2 10.2%, card1 10.1%. Three of the four features are anonymised card fields.
- Tier and score visuals cover all 590,540 rows, including training rows. Scores are not calibrated probabilities.
- Results depend on library versions. The run behind these figures (Python 3.12.10, scikit-learn 1.9.0) is stored in `raw.ml_model_run`.
- Outputs support triage prioritisation and require human analyst validation.

## 10. Wording rules

1. Never say an alert "is" or "qualifies as" a suspicious transaction report; say "prioritised for analyst review".
2. Describe dormant-reactivation and structuring flags as project-defined heuristics.
3. Keep alert risk level, ML fraud score and ML risk tier as distinct concepts.
4. State the population (full vs filtered; PaySim vs IEEE-CIS) wherever a number could be read either way.

## 11. Before any real-world adaptation

Validate every threshold with the institution's MLRO and policy, replace proxy indicators with real typology data, document the model (threshold, split, calibration, monitoring), obtain legal review, and keep a documented human decision and sign-off before any filing.