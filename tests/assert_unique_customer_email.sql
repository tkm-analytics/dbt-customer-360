select
    email,
    count(*) as cnt
from {{ ref('stg_customers') }}
where email is not null
group by email
having count(*) > 1