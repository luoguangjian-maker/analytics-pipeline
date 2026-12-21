with customer_orders as (
    select
        customer_id,
        region,
        total_orders,
        total_revenue
    from {{ ref('customer_orders') }}
)

select
    region,
    count(*)            as customers,
    sum(total_orders)   as total_orders,
    sum(total_revenue)  as revenue,
    {{ etl_timestamp() }} as etl_create_time,
    {{ etl_timestamp() }} as etl_update_time,
    '{{ etl_author() }}' as author
from customer_orders
group by region
order by revenue desc
