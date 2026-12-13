with interactions as (

    select * from {{ ref('stg_crm_interactions') }}

),

aggregated as (

    select
        customer_id,
        count(*) as total_interaction_count,
        sum(case when interaction_type = 'Call' then 1 else 0 end) as call_count,
        sum(case when interaction_type = 'Chat' then 1 else 0 end) as chat_count,
        sum(case when interaction_type = 'Email' then 1 else 0 end) as email_count,
        max(interaction_date) as last_interaction_date,
        cast(datediff('day', max(interaction_date), {{ as_of_date() }}) as int) as days_since_last_interaction

    from interactions
    group by customer_id

)

select * from aggregated