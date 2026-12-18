with source as (
    select * from {{ ref('raw_orders') }}
)

select
    order_id,
    customer_id,
    order_date,
    lower(status) as status,
    amount,
    current_timestamp as etl_create_time,
    current_timestamp as etl_update_time,
    '{{ etl_author() }}' as author
from source
