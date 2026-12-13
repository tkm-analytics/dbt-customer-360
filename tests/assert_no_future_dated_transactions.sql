select
    transaction_id,
    transaction_date
from {{ ref('stg_transaction_history') }}
where transaction_date > {{ as_of_date() }}