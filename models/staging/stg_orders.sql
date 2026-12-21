with source as (
    select
        order_id,
        customer_id,
        order_date,
        status,
        amount
    from {{ ref('raw_orders') }}
)

select
    order_id,
    customer_id,
    order_date,
    lower(status) as status,
    amount,
    {{ etl_timestamp() }} as etl_create_time,
    {{ etl_timestamp() }} as etl_update_time,
    '{{ etl_author() }}' as author
from source
