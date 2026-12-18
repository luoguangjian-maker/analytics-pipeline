with orders as (
    select * from {{ ref('stg_orders') }}
    where status = 'completed'
)

select
    date_trunc('month', order_date)                 as month,
    count(distinct customer_id)                     as active_customers,
    count(*)                                        as order_count,
    sum(amount)                                     as revenue
from orders
group by 1
order by 1
