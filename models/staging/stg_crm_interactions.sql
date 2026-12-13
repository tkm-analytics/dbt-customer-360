with source as (

    select * from {{ source('bronze', 'crm_interactions') }}

),

renamed as (

    select
        interaction_id,
        customer_id,
        interaction_type,
        interaction_date

    from source

)

select * from renamed
