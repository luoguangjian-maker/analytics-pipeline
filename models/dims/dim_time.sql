{{
    config(
        materialized='incremental',
        incremental_strategy='merge',
        unique_key='date_key',
        tblproperties={'delta.enableChangeDataFeed': 'true'},
        description='时间维度表：1967-01-01 至构建当天（不含未来日期）'
    )
}}

-- 依照 generateTime.sql / legacy bi_time_dim 语义生成：
-- 周起始为周日（DATEPART(WW, DATEFIRST=7)），第 1 周 = 包含 1 月 1 日的那一周
-- WeekOfYear / WeekOfMonth 公式：FLOOR((dayofyear + 6 - dayofweek) / 7) + 1
select
    -- DateKey: yyyyMMdd
    cast(date_format(d, 'yyyyMMdd') as int)                                          as date_key,
    d                                                                                as date,
    -- FullDateUK / FullDateUSA
    date_format(d, 'dd/MM/yyyy')                                                     as full_date_uk,
    date_format(d, 'MM/dd/yyyy')                                                     as full_date_usa,
    cast(dayofmonth(d) as string)                                                    as day_of_month,
    -- DaySuffix: 1st/2nd/3rd/th（11-13 恒为 th）
    case
        when dayofmonth(d) in (11, 12, 13) then concat(cast(dayofmonth(d) as string), 'th')
        when right(cast(dayofmonth(d) as string), 1) = '1' then concat(cast(dayofmonth(d) as string), 'st')
        when right(cast(dayofmonth(d) as string), 1) = '2' then concat(cast(dayofmonth(d) as string), 'nd')
        when right(cast(dayofmonth(d) as string), 1) = '3' then concat(cast(dayofmonth(d) as string), 'rd')
        else concat(cast(dayofmonth(d) as string), 'th')
    end                                                                              as day_suffix,
    date_format(d, 'EEEE')                                                           as day_name,
    -- DayOfWeekUSA: 1=Sunday ... 7=Saturday
    cast(dayofweek(d) as string)                                                     as day_of_week_usa,
    -- DayOfWeekUK: 1=Monday ... 7=Sunday
    case dayofweek(d)
        when 1 then '7'
        when 2 then '1'
        when 3 then '2'
        when 4 then '3'
        when 5 then '4'
        when 6 then '5'
        when 7 then '6'
    end                                                                              as day_of_week_uk,
    -- 该星期几在本月/本年/本季度内的第几次出现
    cast(row_number() over (partition by year(d), month(d), dayofweek(d) order by d) as string)  as day_of_week_in_month,
    cast(row_number() over (partition by year(d), dayofweek(d) order by d) as string)            as day_of_week_in_year,
    cast(row_number() over (partition by year(d), quarter(d), dayofweek(d) order by d) as string) as day_of_week_in_quarter,
    cast(dayofyear(d) as string)                                                     as day_of_year,
    -- WeekOfMonth: DATEPART(WW, d) - DATEPART(WW, 月初) + 1
    cast(
        (floor((dayofyear(d) + 6 - dayofweek(d)) / 7) + 1) -
        (floor((dayofyear(date_trunc('month', d)) + 6 - dayofweek(date_trunc('month', d))) / 7) + 1)
        + 1
    as int)                                                                          as week_of_month,
    cast(cast(datediff(d, date_trunc('quarter', d)) / 7 as int) + 1 as string)       as week_of_quarter,
    -- WeekOfYear: DATEPART(WW) 语义（周日起始，第 1 周含 1 月 1 日）
    cast(floor((dayofyear(d) + 6 - dayofweek(d)) / 7) + 1 as string)                 as week_of_year,
    cast(month(d) as string)                                                         as month,
    date_format(d, 'MMMM')                                                           as month_name,
    case
        when month(d) in (1, 4, 7, 10) then '1'
        when month(d) in (2, 5, 8, 11) then '2'
        else '3'
    end                                                                              as month_of_quarter,
    cast(quarter(d) as string)                                                       as quarter,
    case quarter(d)
        when 1 then 'First'
        when 2 then 'Second'
        when 3 then 'Third'
        when 4 then 'Fourth'
    end                                                                              as quarter_name,
    cast(year(d) as string)                                                          as year,
    concat('CY ', cast(year(d) as string))                                           as year_name,
    date_format(d, 'MMM-yyyy')                                                       as month_year,
    date_format(d, 'MMyyyy')                                                         as mmyyyy,
    date_trunc('month', d)                                                           as first_day_of_month,
    last_day(d)                                                                      as last_day_of_month,
    date_trunc('quarter', d)                                                         as first_day_of_quarter,
    last_day(add_months(date_trunc('quarter', d), 2))                                as last_day_of_quarter,
    date_trunc('year', d)                                                            as first_day_of_year,
    last_day(add_months(date_trunc('year', d), 11))                                  as last_day_of_year,
    -- IsWeekday: 周一至周五为 true
    case when dayofweek(d) not in (1, 7) then true else false end                    as is_weekday,
    {{ etl_timestamp() }}                                                            as etl_create_time,
    {{ etl_timestamp() }}                                                            as etl_update_time,
    '{{ etl_author() }}'                                                             as author
from (
    -- 增量运行：只生成目标表已有最大 date_key 对应日期之后的新日期，避免重算全部历史
    -- 全量运行（首次建表 / full-refresh）：从 1967-01-01 开始生成
    with bounds as (
        select
            {% if is_incremental() %}
                to_date(cast((select max(date_key) from {{ this }}) as string), 'yyyyMMdd') as start_date
            {% else %}
                to_date('1967-01-01') as start_date
            {% endif %}
    )
    select explode(sequence(start_date, current_date(), interval 1 day)) as d
    from bounds
)
