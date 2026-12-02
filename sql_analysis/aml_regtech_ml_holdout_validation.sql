-- ML holdout threshold analysis checks. Every row should show PASS (INFO rows are informational).
select 'ml_threshold_row_count' as check_name,
       case when count(*) = 100 then 'PASS' else 'FAIL' end as result,
       cast(count(*) as text) as detail
from dbt_dev.fct_ml_threshold_analysis
union all
select 'holdout_rows_constant_118108',
       case when min(true_positives+false_positives+false_negatives+true_negatives) = 118108
             and max(true_positives+false_positives+false_negatives+true_negatives) = 118108 then 'PASS' else 'FAIL' end,
       'all thresholds'
from dbt_dev.fct_ml_threshold_analysis
union all
select 'holdout_fraud_constant_4133',
       case when min(true_positives+false_negatives) = 4133 and max(true_positives+false_negatives) = 4133 then 'PASS' else 'FAIL' end,
       'all thresholds'
from dbt_dev.fct_ml_threshold_analysis
union all
select 'headline_0.50_matches_notebook_run',
       case when abs(t.precision_pct - 100 * m.precision) <= 0.2 and abs(t.recall_pct - 100 * m.recall) <= 0.2 then 'PASS' else 'FAIL' end,
       'threshold precision ' || cast(t.precision_pct as text) || ' recall ' || cast(t.recall_pct as text)
         || ' | notebook precision ' || cast(m.precision as text) || ' recall ' || cast(m.recall as text)
from dbt_dev.fct_ml_threshold_analysis t cross join raw.ml_model_run m where t.threshold = 0.50
union all
select 'distribution_totals',
       case when sum(total_count) = 118108 and sum(fraud_count) = 4133 and count(*) = 20 then 'PASS' else 'FAIL' end,
       cast(sum(total_count) as text) || ' rows, ' || cast(sum(fraud_count) as text) || ' fraud'
from dbt_dev.fct_ml_score_distribution
union all
select 'scored_rows_590540',
       case when count(*) = 590540 then 'PASS' else 'FAIL' end,
       cast(count(*) as text)
from dbt_dev.fct_ml_aml_scores
union all
select 'alerts_at_threshold_' || cast(threshold as text), 'INFO',
       cast(alerts as text) || ' alerts, precision ' || cast(precision_pct as text) || '%, recall ' || cast(recall_pct as text) || '%'
from dbt_dev.fct_ml_threshold_analysis where is_headline_threshold