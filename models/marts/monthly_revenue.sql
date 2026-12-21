with orders as (
    select
        order_id,
        customer_id,
        order_date,
        status,
        amount
    from {{ ref('stg_orders') }}
    where status = 'completed'
)

select
    date_trunc('month', order_date)                 as month,
    count(distinct customer_id)                     as active_customers,
    count(*)                                        as order_count,
    sum(amount)                                     as revenue,
    {{ etl_timestamp() }} as etl_create_time,
    {{ etl_timestamp() }} as etl_update_time,
    '{{ etl_author() }}' as author
from orders
group by 1
order by 1
