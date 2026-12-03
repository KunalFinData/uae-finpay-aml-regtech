-- Fails if the score contains anything other than the three scored rules (no fraud label, no diagnostics).
select *
from {{ ref('int_paysim_aml_rules') }}
where aml_risk_score <> 15 * rule_high_risk_transaction_type + 20 * rule_high_value + 20 * rule_balance_depletion