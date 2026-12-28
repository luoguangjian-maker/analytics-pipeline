with source as (
    -- 随机生成 100~300 条客户数据，替代原 seed 文件
    -- Spark SQL：用 sequence + posexplode 模拟 generate_series
    select
        pos + 1 as customer_id,
        'Customer_' || lpad((pos + 1)::string, 4, '0') as customer_name,
        element_at(array('EMEA', 'APAC', 'AMER'), 1 + cast(floor(rand() * 3) as int)) as region,
        -- 行级随机：注册日期在近 [30, 730] 天内
        date_sub(current_date(), 30 + cast(floor(rand() * 701) as int)) as signup_date
    from (
        select posexplode(sequence(1, {{ rand_int(100, 300) }}))
    )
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
