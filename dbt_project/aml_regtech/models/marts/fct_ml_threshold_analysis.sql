-- Holdout-only threshold analysis for the IEEE-CIS Random Forest (118,108 rows, 4,133 fraud).
-- Alert = score >= threshold. Scores are model scores, not calibrated probabilities.
select
    round(cast(threshold as numeric), 2)                                   as threshold,
    true_positives,
    false_positives,
    false_negatives,
    true_negatives,
    true_positives + false_positives                                       as alerts,
    round(100.0 * true_positives / nullif(true_positives + false_positives, 0), 3)  as precision_pct,
    round(100.0 * true_positives / nullif(true_positives + false_negatives, 0), 3)  as recall_pct,
    round(200.0 * true_positives / nullif(2 * true_positives + false_positives + false_negatives, 0), 3) as f1_pct,
    round(100.0 * (true_positives + false_positives)
          / (true_positives + false_positives + false_negatives + true_negatives), 2) as alert_rate_pct,
    round(cast(threshold as numeric), 2) in (0.30, 0.50, 0.70)             as is_headline_threshold
from {{ source('raw_ml_holdout', 'ml_holdout_thresholds') }}