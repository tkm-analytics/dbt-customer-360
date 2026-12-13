with enrollments as (

    select * from {{ ref('stg_product_enrollments') }}

),

latest_balances as (

    select * from {{ ref('int_product_latest_balance') }}

),

enrollments_with_balance as (

    select
        e.*,
        lb.latest_closing_balance,
        case when lb.product_id is null then 1 else 0 end as has_no_transactions

    from enrollments e
    left join latest_balances lb on e.product_id = lb.product_id

),

aggregated as (

    select
        customer_id,
        count(*) as total_products_held,
        sum(case when product_type = 'Savings' then 1 else 0 end) as savings_accounts_held,
        sum(case when product_type = 'Credit Card' then 1 else 0 end) as credit_cards_held,
        max(case when product_type = 'Savings' then 1 else 0 end) = 1 as has_savings_account,
        max(case when product_type = 'Credit Card' then 1 else 0 end) = 1 as has_credit_card,
        sum(case when product_type = 'Credit Card' then credit_limit else 0 end) as total_credit_limit,
        sum(case when product_type = 'Savings' then latest_closing_balance else 0 end) as total_savings_balance,
        sum(case when product_type = 'Credit Card' then latest_closing_balance else 0 end) as total_credit_card_balance,
        sum(has_no_transactions) as products_with_no_transactions

    from enrollments_with_balance
    group by customer_id

)

select * from aggregated