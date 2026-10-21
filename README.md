# UAE FinPay — AML Transaction Monitoring & RegTech Compliance Engine

**Project 4 of the UAE FinPay fintech analytics portfolio** · PostgreSQL · dbt · Python (scikit-learn) · Power BI (DAX, Deneb)

> UAE FinPay is a fictional company created for this portfolio. All data are public or synthetic datasets (PaySim, IEEE-CIS); nothing here describes a real institution, customer or regulatory filing.

## What this project does

It builds an end-to-end alert-triage workflow for a UAE payments business: raw transactions are staged in PostgreSQL, transformed by dbt into AML marts (alerts, structuring candidates, velocity anomalies, dormant-reactivation flags, regulatory flags, ML scores), and presented in a four-page Power BI report that helps an analyst decide **what to look at first**.

It is a **triage and analytics** project. It does not decide that activity is suspicious, file reports, or screen virtual-asset providers. See [COMPLIANCE.md](COMPLIANCE.md).

## Repository contents (this package)

| Path | Purpose |
|---|---|
| `powerbi/uae_finpay_aml_regtech.pbip` | Power BI project (open this file in Power BI Desktop) |
| `powerbi/uae_finpay_aml_regtech.Report/` | Report definition: 4 pages, Deneb custom visual, theme |
| `powerbi/uae_finpay_aml_regtech.SemanticModel/` | Semantic model (TMDL): 11 data tables, 9 relationships, DAX measures |
| `data_dictionary.md` | Tables, columns, measures and relationships |
| `COMPLIANCE.md` | Scope, terminology, thresholds and limitations |

The dbt project, Python notebook and SQL checks that produce the `dbt_dev` schema live in the wider repository.

## Data

| Dataset | Used for | Size |
|---|---|---|
| **PaySim** (synthetic mobile-money transactions) with a UAE staging layer (AED at 3.67) | Alerts, rules, structuring, velocity, dormant reactivation, regulatory flags | 6,362,620 transactions |
| **IEEE-CIS Fraud Detection** | Random Forest fraud-score model and ML risk tiers | 590,540 scored transactions |

The two datasets are **separate populations**. ML tiers do not describe PaySim alerts, and the report says so on the pages where both appear. Report dates (1–31 Aug 2026) are **simulated**: Monitoring Date = 1 Aug 2026 + ROUNDUP(step / 24) − 1.

## The report

| Page | Purpose | Main content |
|---|---|---|
| **1 · Executive AML Overview** | Portfolio-level view | Monitored transactions, total alerts, STR candidate population, AED exposure, critical alert rate, high-risk ML count; alerts by risk level; alert-rule Pareto |
| **2 · Detection & Investigation** | Where alerts concentrate | Rule concentration, risk × transaction-type heatmap, multi-transaction beneficiary-days over time, dormant-reactivation and PF-proxy records |
| **3 · ML & Anomaly Intelligence** | Model risk and anomalies | ML tier distribution, average score by tier, velocity-anomaly pattern, model governance notes |
| **4 · Regulatory & Compliance Readiness** | STR-candidate triage | STR candidates by rule category and by alert risk level, VARA-related proxy flags, regulatory exposure, framework notes |

### Key figures

| Measure | Value |
|---|---|
| Monitored transactions | 6,362,620 |
| Alerts | 3,164,056 — Critical 1,104,186 (34.90%) · High 1,265,812 (40.0%) · Medium 794,058 (25.1%) |
| Alert exposure | AED 3,580,710,852,824.10 (≈ AED 3.58 trillion) |
| STR candidates (pending review) | 2,369,998 (Critical + High alerts); exposure ≈ AED 3.14 trillion |
| Rule triggers (overlapping, not additive) | High Value 2,932,320 · High Risk Type 2,675,870 · Balance Inconsistency 2,467,115 · Balance Depletion 1,718,793 · Fraud Linked 8,213 |
| Velocity anomalies | 2,534 flagged of 4,679,385 beneficiary account-days |
| Dormant-reactivation records | 75,409 flagged (73,556 distinct beneficiaries) of 2,260,844 records |
| PF-proxy records (modelled, subset of the dormant flag) | 64,459 (63,075 distinct beneficiaries) |
| VARA-related proxy flags (modelled) | 189,460 records, ≈ AED 250.33 billion (CASH_OUT 149,444 · TRANSFER 40,016) |
| Multi-transaction beneficiary-days | 177,081 eligible; **0** meet the current structuring flag |
| ML risk tiers | High 38,855 (6.6%) · Medium 173,250 (29.3%) · Low 378,435 (64.1%) of 590,540 |
| Random Forest, from the model notebook (training 472,432 rows; holdout 118,108 rows with 4,133 fraud) | Precision 8.89% · Recall 62.57% |

Counts, exposures and flag figures reconcile to PostgreSQL results. The Random Forest figures come from the model notebook and project notes and were not recomputed in PostgreSQL; the classification threshold, the stratification setting and the feature-importance values shown on Page 3 still need to be checked against the notebook before being presented as verified.

### Filter behaviour

Risk Level, Transaction Type and Monitoring Period slicers are bound to the alert table.
- **Respond:** alert counts, exposure, critical rate, risk bars, rule charts and heatmap (Pages 1–2).
- **Always full population:** Monitored Transactions, STR candidates and the ML KPI on Page 1; structuring and dormant/PF visuals on Page 2; everything on Page 3 (no slicers; a scope note explains why).
- **Page 4:** Risk Level and Transaction Type filter the regulatory table directly (CRITICAL and HIGH only); Monitoring Period reaches it through the account relationship.

## How to open the report

**Requirements:** Power BI Desktop (September 2026 release or later), PostgreSQL 17 running locally with database `aml_db` and schema `dbt_dev` built by the dbt project. The Deneb custom visual is bundled in the report.

1. **Extract to a short path**, for example `C:\Projects\uae-finpay-aml-regtech\`. Do not open the `.pbip` from inside the ZIP, and avoid synced folders such as OneDrive (the bundled Deneb file sits about 170 characters deep inside the package, and Windows stops at 260 characters in total).
2. Open `powerbi\uae_finpay_aml_regtech.pbip`.
3. Click **Home → Refresh** and enter your PostgreSQL credentials if asked (**Database** authentication, server `localhost:5432`, database `aml_db`). The model is Import mode, so the pages stay blank until the refresh completes.
4. **Let the refresh finish.** Largest tables: `stg_paysim_transactions` (6.4 M rows) and `dim_account` (2.7 M). Expect several minutes. The three date tables and `Rule` show "Waiting for other queries…" until every table has loaded; this is normal.
5. If you already have a refreshed copy of this project, you can copy its `.pbi\cache.abf` into `powerbi\uae_finpay_aml_regtech.SemanticModel\.pbi\` to skip the refresh. The cache is deliberately excluded from this repository.

## Business impact

- Turns millions of alerts into a small number of defined questions: which risk level, which rule, which transaction type, which accounts.
- Shows that the rule-trigger profile is dominated by High Value and High Risk Type rules (about 57% of rule triggers), so tuning those two rules has the largest effect on analyst workload.
- Separates "eligible", "flagged" and "confirmed" at every step, so a reviewer can see exactly which population each number describes.

## Business recommendations

1. **Sequence analyst queues** by alert risk level first, then rule concentration; treat the 2.37 M STR candidates as a review population, not a list of cases.
2. **Revisit the structuring rule.** Under the current definition (combined daily amount below AED 40,000) no group qualifies, because every eligible group's total is above it (minimum AED 52,440.96). A sub-threshold fan-in diagnostic found five beneficiary-days, each with three distinct originators; treat them as exploratory, not confirmed.
3. **Use ML tiers only for prioritisation.** With precision of 8.89%, most flagged transactions are not fraud; scores are model scores, not calibrated probabilities.
4. **Replace proxies before any production use.** The VARA-related and proliferation-financing indicators are project-defined proxies built on a dataset with no virtual-asset or VASP fields.

## Limitations

- Synthetic and public data: volumes, rates and typologies do not reflect real UAE activity. The 2.37 M STR candidates reflect a broad triage rule on synthetic data; real-world candidate volumes would be far lower.
- PaySim originator IDs are mostly single-use (6,344,009 of 6,362,620 appear once), so repeat-account logic groups by **beneficiary**.
- Dormant reactivation uses a seven-simulated-day gap (PaySim spans about 31 days). The proliferation-financing proxy is a heuristic subset of it, not confirmed proliferation financing.
- The ML tier and score visuals cover all 590,540 scored rows, including training rows; precision and recall are holdout-only. The classification threshold and split method are not documented in the report.
- Monitoring dates are simulated, and the date slicer displays dd-MM-yyyy from the regional setting although the column format is dd-MMM-yyyy.
- Rule-to-regulation associations are illustrative. No threshold in this project is an official regulatory requirement.

## Author

Kunal — Financial Data Analyst (BI delivery) · GitHub: [KunalFinData](https://github.com/KunalFinData)
