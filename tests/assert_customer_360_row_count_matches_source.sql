with source_count as (
    select count(*) as cnt from {{ ref('stg_customers') }}
),

mart_count as (
    select count(*) as cnt from {{ ref('customer_360') }}
)

select
    source_count.cnt as source_count,
    mart_count.cnt as mart_count
from source_count, mart_count
where source_count.cnt != mart_count.cnt