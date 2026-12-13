select
    mobile,
    count(*) as cnt
from {{ ref('stg_customers') }}
where mobile is not null
group by mobile
having count(*) > 1