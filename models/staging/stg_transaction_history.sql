with source as (

    select * from {{ source('bronze', 'transaction_history') }}

),

renamed as (

    select
        transaction_id,
        product_id,
        customer_id,
        cast(transaction_amount as decimal(18,2)) as transaction_amount,
        cast(closing_balance as decimal(18,2)) as closing_balance,
        cast(transaction_date as timestamp) as transaction_timestamp,
        cast(transaction_date as date) as transaction_date

    from source

)

select * from renamed
