with source as (
    select * from {{ ref('raw_customers') }}
)

select
    customer_id,
    trim(customer_name) as customer_name,
    upper(region)       as region,
    signup_date
from source
