with customers as (

    select * from {{ ref('stg_customers') }}

),

holdings as (

    select * from {{ ref('int_customer_product_holdings') }}

),

transactions as (

    select * from {{ ref('int_customer_transactions') }}

),

interactions as (

    select * from {{ ref('int_customer_interactions') }}

),

joined as (

    select
        c.customer_id,
        c.first_name,
        c.last_name,
        c.full_name,
        c.email,
        c.mobile,
        c.gender,
        c.date_of_birth,
        c.age_years,
        c.signup_date,
        c.tenure_days,

        coalesce(h.total_products_held, 0) as total_products_held,
        coalesce(h.savings_accounts_held, 0) as savings_accounts_held,
        coalesce(h.credit_cards_held, 0) as credit_cards_held,
        coalesce(h.has_savings_account, false) as has_savings_account,
        coalesce(h.has_credit_card, false) as has_credit_card,
        coalesce(h.total_credit_limit, 0) as total_credit_limit,
        coalesce(h.total_savings_balance, 0) as total_savings_balance,
        coalesce(h.total_credit_card_balance, 0) as total_credit_card_balance,
        coalesce(h.products_with_no_transactions, 0) as products_with_no_transactions,

        coalesce(t.total_transaction_count, 0) as total_transaction_count,
        coalesce(t.total_transaction_value, 0) as total_transaction_value,
        coalesce(t.net_transaction_value, 0) as net_transaction_value,
        coalesce(t.total_inflows, 0) as total_inflows,
        coalesce(t.total_outflows, 0) as total_outflows,
        t.avg_transaction_value,
        t.first_transaction_date,
        t.last_transaction_date,
        t.days_since_last_transaction,

        coalesce(i.total_interaction_count, 0) as total_interaction_count,
        coalesce(i.call_count, 0) as call_count,
        coalesce(i.chat_count, 0) as chat_count,
        coalesce(i.email_count, 0) as email_count,
        i.last_interaction_date,
        i.days_since_last_interaction

    from customers c
    left join holdings h on c.customer_id = h.customer_id
    left join transactions t on c.customer_id = t.customer_id
    left join interactions i on c.customer_id = i.customer_id

),

derived as (

    select
        *,

        least(
            coalesce(days_since_last_transaction, 999999),
            coalesce(days_since_last_interaction, 999999)
        ) as days_since_last_activity,

        case
            when least(
                coalesce(days_since_last_transaction, 999999),
                coalesce(days_since_last_interaction, 999999)
            ) <= {{ var('active_window_days') }}
            then true
            else false
        end as is_active_customer,

        case
            when has_savings_account and has_credit_card then 'Savings+CreditCard'
            when has_credit_card and not has_savings_account then 'CreditCardOnly'
            when has_savings_account and not has_credit_card then 'SavingsOnly'
            else 'NoProduct'
        end as product_segment,

        case
            when tenure_days < 183 then '0-6mo'
            when tenure_days < 365 then '6-12mo'
            when tenure_days < 730 then '1-2yr'
            else '2yr+'
        end as tenure_band,

        case
            when total_transaction_value = 0 then 'NoActivity'
            when total_transaction_value < 50000 then 'Low'
            when total_transaction_value < 250000 then 'Mid'
            else 'High'
        end as customer_value_tier,

        case
            when has_credit_card and total_credit_limit > 0
            then round(total_credit_card_balance / total_credit_limit, 4)
            else null
        end as credit_utilization_ratio,

        case
            when call_count >= chat_count and call_count >= email_count then 'Call'
            when chat_count >= call_count and chat_count >= email_count then 'Chat'
            else 'Email'
        end as preferred_contact_channel

    from joined

)

select * from derived