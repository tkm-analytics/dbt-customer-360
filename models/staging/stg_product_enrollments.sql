with source as (

    select * from {{ source('bronze', 'product_enrollments') }}

),

renamed as (

    select
        product_id,
        customer_id,
        product_type,
        enrollment_date,
        cast(`limit` as decimal(18,2)) as credit_limit

    from source

)

select * from renamed
