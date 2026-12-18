with customer_orders as (
    select * from {{ ref('customer_orders') }}
)

select
    region,
    count(*)            as customers,
    sum(total_orders)   as total_orders,
    sum(total_revenue)  as revenue
from customer_orders
group by region
order by revenue desc
