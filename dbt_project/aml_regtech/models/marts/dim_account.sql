{{ config(materialized='table') }}

select distinct beneficiary_account
from (
    select beneficiary_account from {{ ref('fct_structuring_alerts') }}
    union
    select beneficiary_account from {{ ref('fct_velocity_anomalies') }}
    union
    select beneficiary_account from {{ ref('fct_dormant_reactivation') }}
    union
    select beneficiary_account from {{ ref('fct_aml_transaction_alerts') }}
    union
    select beneficiary_account from {{ ref('fct_regulatory_flags') }}
) all_accounts
where beneficiary_account is not null