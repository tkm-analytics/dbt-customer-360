with transactions as (

    select * from {{ ref('stg_transaction_history') }}

),

ranked as (

    select
        *,
        row_number() over (
            partition by product_id
            order by transaction_timestamp desc, transaction_id desc
        ) as rn

    from transactions

)

select
    product_id,
    customer_id,
    closing_balance as latest_closing_balance,
    transaction_timestamp as latest_transaction_timestamp

from ranked
where rn = 1