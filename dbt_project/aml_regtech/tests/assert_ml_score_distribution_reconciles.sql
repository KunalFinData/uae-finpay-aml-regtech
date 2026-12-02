-- Distribution must cover the holdout exactly and agree with the threshold table at 0.05 boundaries.
select 'distribution totals' as issue
from (select sum(total_count) as n, sum(fraud_count) as f, count(*) as bins
      from {{ ref('fct_ml_score_distribution') }}) d
where n <> 118108 or f <> 4133 or bins <> 20
union all
select 'alerts differ at threshold ' || cast(t.threshold as text)
from {{ ref('fct_ml_threshold_analysis') }} t
where t.is_headline_threshold
  and t.alerts <> (select sum(total_count) from {{ ref('fct_ml_score_distribution') }} d where d.bin_lower >= t.threshold)