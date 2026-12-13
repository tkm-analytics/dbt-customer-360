with source as (

    select * from {{ source('bronze', 'customer_raw') }}

),

renamed as (

    select
        customer_id,
        first_name,
        last_name,
        concat(first_name, ' ', last_name) as full_name,
        lower(trim(email)) as email,
        cast(mobile as string) as mobile,
        gender,
        date_of_birth,
        cast(datediff('year', date_of_birth, {{ as_of_date() }}) as int) as age_years,
        signup_date,
        cast(datediff('day', signup_date, {{ as_of_date() }}) as int) as tenure_days

    from source

),

deduped as (

    select *,
        row_number() over (partition by customer_id order by signup_date asc) as rn

    from renamed

)

select
    customer_id,
    first_name,
    last_name,
    full_name,
    email,
    mobile,
    gender,
    date_of_birth,
    age_years,
    signup_date,
    tenure_days

from deduped
where rn = 1
