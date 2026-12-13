with transactions as (

    select * from {{ ref('stg_transaction_history') }}

),

aggregated as (

    select
        customer_id,
        count(*) as total_transaction_count,
        sum(abs(transaction_amount)) as total_transaction_value,
        sum(transaction_amount) as net_transaction_value,
        sum(case when transaction_amount > 0 then transaction_amount else 0 end) as total_inflows,
        sum(case when transaction_amount < 0 then abs(transaction_amount) else 0 end) as total_outflows,
        avg(transaction_amount) as avg_transaction_value,
        min(transaction_date) as first_transaction_date,
        max(transaction_date) as last_transaction_date,
        cast(datediff('day', max(transaction_date), {{ as_of_date() }}) as int) as days_since_last_transaction

    from transactions
    group by customer_id

)

select * from aggregated