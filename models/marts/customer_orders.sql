with orders as (
    select
        order_id,
        customer_id,
        order_date,
        status,
        amount
    from {{ ref('stg_orders') }}
),
customers as (
    select
        customer_id,
        customer_name,
        region
    from {{ ref('stg_customers') }}
)

select
    c.customer_id,
    c.customer_name,
    c.region,
    count(o.order_id)                              as total_orders,
    count(o.order_id) filter (where o.status = 'completed') as completed_orders,
    coalesce(sum(o.amount) filter (where o.status = 'completed'), 0) as total_revenue,
    round(avg(o.amount) filter (where o.status = 'completed')::numeric, 2)    as avg_order_value,
    min(o.order_date)                              as first_order_date,
    max(o.order_date)                              as last_order_date,
    {{ etl_timestamp() }} as etl_create_time,
    {{ etl_timestamp() }} as etl_update_time,
    '{{ etl_author() }}' as author
from customers c
left join orders o on o.customer_id = c.customer_id
group by c.customer_id, c.customer_name, c.region
order by total_revenue desc
