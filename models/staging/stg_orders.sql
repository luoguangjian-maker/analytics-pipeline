with source as (
    -- 随机生成 800~1500 条订单数据，替代原 seed 文件
    select
        i as order_id,
        -- 随机关联 1~200 号客户
        (1 + floor(random() * 200)::int) as customer_id,
        -- 行级随机：订单日期在近一年内
        current_date - (interval '1 day' * floor(random() * 365)::int) as order_date,
        (array['completed', 'pending', 'returned'])[1 + floor(random() * 3)::int] as status,
        -- 行级随机：金额 [10.00, 1000.00)
        round((10 + random() * 990)::numeric, 2) as amount
    from generate_series(1, {{ rand_int(800, 1500) }}) as i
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
