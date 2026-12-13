with source as (

    select * from {{ source('bronze', 'crm_interactions') }}

),

renamed as (

    select
        interaction_id,
        customer_id,
        interaction_type,
        interaction_date,
        channel_notes

    from source

)

select * from renamed
