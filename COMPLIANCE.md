# COMPLIANCE.md — Scope, Terminology and Limitations

UAE FinPay is a **fictional company** created for this portfolio. This project demonstrates analytics and alert-triage design on public and synthetic data. It is **not** a compliance system, not legal or regulatory advice, and has not been reviewed by a regulator, a money-laundering reporting officer (MLRO) or counsel.

## 1. Intended use

- Show how monitoring alerts can be organised, prioritised and explained in a BI report.
- Make every number traceable: which table, which definition, which population.
- Keep three stages apart at all times: **eligible** → **flagged / candidate** → **confirmed or filed**. This project stops at *candidate*.

## 2. What the project does not do

- It does not confirm suspicious activity, determine that any transaction is money laundering, or file anything.
- It does not screen virtual-asset service providers (VASPs) or use VARA data.
- It does not identify proliferation-financing cases.
- It does not apply official thresholds, and it does not map rules to article-level legal obligations.

## 3. Terminology

| Term | Meaning in this project |
|---|---|
| **Alert** | A PaySim transaction that triggered at least one project rule; carries a risk level (Critical / High / Medium). |
| **STR candidate** | A modelled triage candidate pending review by a compliance officer. In this project the population equals the Critical and High alerts (2,369,998). |
| **STR** | A suspicious transaction report actually filed. **None is filed or implied by this project.** In the UAE, filing is done by reporting entities through the FIU's goAML platform. |
| **Eligible group** | A beneficiary-day that meets the grouping condition (three or more CASH_OUT/TRANSFER transactions). Not a flag. |
| **Proxy indicator** | A project-defined heuristic used as a stand-in where the dataset has no real field (VARA-related, proliferation-financing). |
| **ML risk tier** | High / Medium / Low band of a model score (project-defined cut-offs: High at 0.70 or above, Medium at 0.40 to below 0.70, Low below 0.40); a prioritisation aid, not a decision. |

## 4. Indicator register

| Indicator (as labelled in the report) | Source table | Count | Status |
|---|---|---|---|
| Alerts, Critical alert rate | `fct_aml_transaction_alerts` | 3,164,056; 34.90% | Rule-based, project-defined |
| STR Candidate Population | `fct_regulatory_flags` | 2,369,998 | Modelled candidates, pending review |
| Multi-Txn Beneficiary-Days | `fct_structuring_alerts` | 177,081 eligible; 0 flagged | Eligible groups only; current structuring flag fires on none |
| Velocity Anomalies | `fct_velocity_anomalies` | 2,534 of 4,679,385 account-days | Statistical flag (minimum flagged z-score 3.00) |
| Dormant-reactivation flag | `fct_dormant_reactivation` | 75,409 of 2,260,844 records | Heuristic (gap of at least 7 simulated days plus an amount condition) |
| PF Proxy Flags (modelled) | `fct_dormant_reactivation` | 64,459 (subset of the dormant flag) | Heuristic proxy; not confirmed proliferation financing |
| VARA Proxy Flags (modelled) | `fct_regulatory_flags` | 189,460 | Simulated flag: 8% random assignment among CASH_OUT and TRANSFER STR candidates; not VASP screening; changes if the dbt model is rebuilt |
| ML risk tiers | `fct_ml_aml_scores` | 590,540 scored | Model output on a separate dataset |

Counts of distinct accounts differ from record counts (e.g. 73,556 distinct beneficiaries behind the 75,409 dormant records). Rule-trigger counts overlap and must not be summed as unique alerts.

## 5. Project-defined parameters

None of the following is an official regulatory requirement.

| Parameter | Value | Where |
|---|---|---|
| AED conversion | 3.67 AED per USD (fixed) | staging layer, exposure measures |
| Structuring grouping | beneficiary × simulated day, 3+ CASH_OUT/TRANSFER transactions | `fct_structuring_alerts` |
| Structuring flag | combined daily amount below AED 40,000 (fires on no group) | `fct_structuring_alerts` |
| Dormant gap | at least 7 simulated days (PaySim covers about 31 days) | `fct_dormant_reactivation` |
| Rule thresholds | defined in the dbt rule model | `int_paysim_aml_rules` |

The structuring flag is the reverse of the usual structuring pattern (each transaction below a threshold, aggregate above it). The zero result is reported as a finding, and the flag is not silently changed. A diagnostic with that usual pattern found five beneficiary-days (each with three distinct originators, none with a PaySim fraud label); these are exploratory and are not shown in the dashboard.

## 6. Regulatory references

- The report refers to **Federal Decree-Law No. 10 of 2025** on anti-money laundering and combating the financing of terrorism and proliferation financing (in force from 14 October 2025, replacing Federal Decree-Law No. 20 of 2018).
- Rule categories (Balance Inconsistency, Balance Depletion, Fraud-Linked) are shown with an **illustrative association** to that law. They are not article-level mappings, and the report cites no article numbers.
- No CBUAE, FIU or VARA threshold or requirement is claimed. Anyone adapting this work should take thresholds and obligations from the primary texts and their institution's policy.

## 7. Data limitations

- PaySim and IEEE-CIS are public/synthetic. Volumes, ratios and typologies are not representative of real UAE activity.
- PaySim has no virtual-asset fields, no customer identity data and no confirmed AML outcomes.
- Report dates are simulated (1–31 Aug 2026), derived from the PaySim `step` field.
- Alerts and ML scores come from different datasets and are not linked.

## 8. Model governance (ML page)

- Model: Random Forest on IEEE-CIS card-fraud data (features `transaction_amount`, `card1`, `card2`, `card3`; balanced class weights). Trained on 472,432 rows and evaluated on 118,108 holdout rows (4,133 fraud; 113,975 non-fraud; about 3.5% fraud).
- Holdout precision 8.89%, recall 62.57%: most flagged transactions are not fraud. Metrics describe the classifier, not the High / Medium / Low tiers.
- The tier and score visuals cover all 590,540 scored rows, including training rows. Scores are not calibrated probabilities, and an average score per tier is not an observed fraud rate.
- Training and holdout counts, precision, recall and the feature importances were reproduced by re-running the notebook training code: stratified 80/20 split (random_state 42), Random Forest with 200 trees, maximum depth 8 and balanced class weights, and the default decision rule (no tuned threshold). Importances: card3 52.1%, transaction_amount 27.4%, card2 10.6%, card1 9.9%. Three of the four features are anonymised card fields, so these importances do not describe AML behaviour.
- Outputs support triage prioritisation and require human analyst validation.

## 9. Wording rules used in the report

1. Never say an alert "qualifies as" or "is" an STR; say "potential STR candidate pending investigation and validation".
2. Describe VARA-related and proliferation-financing indicators as modelled, project-defined proxies.
3. Describe rule-to-regulation links as illustrative.
4. Keep alert risk level, ML fraud score and ML risk tier as distinct concepts.
5. State population (full vs filtered) wherever a number could be read either way.

## 10. Before any real-world adaptation

Validate every threshold with the institution's MLRO and policy; replace proxy indicators with real typology and virtual-asset data; document the model (threshold, split, calibration, monitoring); obtain legal review of regulatory references; and keep a documented human decision and sign-off step before any filing.
