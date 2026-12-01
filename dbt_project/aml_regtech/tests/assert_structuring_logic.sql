-- Fails if a flagged beneficiary-day breaks the rule, or a day meeting the rule is not flagged.
select beneficiary_account, txn_day
from {{ ref('fct_structuring_alerts') }}
where (is_structuring_flag = true and (txn_count < 3 or max_txn_aed >= 40000 or total_aed < 40000))
   or (is_structuring_flag = false and txn_count >= 3 and max_txn_aed < 40000 and total_aed >= 40000)