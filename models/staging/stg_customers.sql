with source as (
    -- 随机生成 100~300 条客户数据，替代原 seed 文件
    select
        i as customer_id,
        'Customer_' || lpad(i::text, 4, '0') as customer_name,
        (array['EMEA', 'APAC', 'AMER'])[1 + floor(random() * 3)::int] as region,
        -- 行级随机：注册日期在近 [30, 730] 天内
        current_date - (interval '1 day' * (30 + floor(random() * 701)::int)) as signup_date
    from generate_series(1, {{ rand_int(100, 300) }}) as i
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
