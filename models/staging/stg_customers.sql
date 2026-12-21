with source as (
    select
        customer_id,
        customer_name,
        region,
        signup_date
    from {{ ref('raw_customers') }}
)

select
    customer_id,
    trim(customer_name) as customer_name,
    upper(region)       as region,
    signup_date,
    {{ etl_timestamp() }} as etl_create_time,
    {{ etl_timestamp() }} as etl_update_time,
    '{{ etl_author() }}' as author
from source
