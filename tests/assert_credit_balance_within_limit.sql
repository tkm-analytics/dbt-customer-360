select
    customer_id,
    total_credit_card_balance,
    total_credit_limit
from {{ ref('customer_360') }}
where has_credit_card = true
  and total_credit_card_balance > total_credit_limit