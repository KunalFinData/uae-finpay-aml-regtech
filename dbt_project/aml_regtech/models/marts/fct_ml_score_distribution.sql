-- Holdout-only score distribution in 0.05 bins, split by the IEEE-CIS fraud label (evaluation only).
select
    round(cast(bin_lower as numeric), 2)                                   as bin_lower,
    round(cast(bin_upper as numeric), 2)                                   as bin_upper,
    nonfraud_count,
    fraud_count,
    nonfraud_count + fraud_count                                           as total_count,
    round(100.0 * fraud_count / nullif(nonfraud_count + fraud_count, 0), 3) as holdout_fraud_rate_pct
from {{ source('raw_ml_holdout', 'ml_holdout_score_distribution') }}