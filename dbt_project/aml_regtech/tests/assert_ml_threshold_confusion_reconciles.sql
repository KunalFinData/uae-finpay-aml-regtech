-- Every threshold row must reconcile to the holdout (118,108 rows, 4,133 fraud),
-- alerts and TP must not rise as the threshold rises, and 0.50 must match the notebook run summary.
select cast(threshold as text) as issue
from {{ ref('fct_ml_threshold_analysis') }}
where true_positives + false_negatives <> 4133
   or true_positives + false_positives + false_negatives + true_negatives <> 118108
union all
select cast(threshold as text)
from (
    select threshold, alerts, true_positives,
           lag(alerts) over (order by threshold) as prev_alerts,
           lag(true_positives) over (order by threshold) as prev_tp
    from {{ ref('fct_ml_threshold_analysis') }}
) m
where alerts > prev_alerts or true_positives > prev_tp
union all
select 'headline 0.50 differs from notebook run'
from {{ ref('fct_ml_threshold_analysis') }} t
cross join {{ source('raw_ml_holdout', 'ml_model_run') }} m
where t.threshold = 0.50
  and (abs(t.precision_pct - 100 * m.precision) > 0.2 or abs(t.recall_pct - 100 * m.recall) > 0.2
       or m.holdout_rows <> 118108 or m.holdout_fraud <> 4133)