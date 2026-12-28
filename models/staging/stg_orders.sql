with source as (
    -- 随机生成 800~1500 条订单数据，替代原 seed 文件
    -- Spark SQL：用 sequence + posexplode 模拟 generate_series
    select
        pos + 1 as order_id,
        -- 随机关联 1~200 号客户
        (1 + cast(floor(rand() * 200) as int)) as customer_id,
        -- 行级随机：订单日期在近一年内
        date_sub(current_date(), cast(floor(rand() * 365) as int)) as order_date,
        element_at(array('completed', 'pending', 'returned'), 1 + cast(floor(rand() * 3) as int)) as status,
        -- 行级随机：金额 [10.00, 1000.00)
        cast(round(10 + rand() * 990, 2) as decimal(38, 10)) as amount
    from (
        select posexplode(sequence(1, {{ rand_int(800, 1500) }}))
    )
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
