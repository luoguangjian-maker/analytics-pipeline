{#
  审计字段：etl_create_time / etl_update_time / author
  author 规则：main 分支执行 → prd，其他分支（feature 等）→ dev
  分支通过环境变量 GIT_BRANCH 传入：
    - GitHub Actions: GIT_BRANCH: ${{ github.ref_name }}
    - 本地: PowerShell dbt 包装函数自动从 git branch --show-current 获取
#}
{% macro etl_author() %} 
    {{ return('prd' if env_var('GIT_BRANCH', 'feature') == 'main' else 'dev') }}
{% endmacro %}

{# 审计时间：统一转为北京时间（UTC+8）。Spark SQL 用 convert_timezone #}
{% macro etl_timestamp() %}
    convert_timezone('UTC', 'Asia/Shanghai', current_timestamp())
{% endmacro %}

{# 随机整数：闭区间 [min_val, max_val]。Spark SQL 用 rand() #}
{% macro rand_int(min_val, max_val) %}
    ({{ min_val }} + cast(floor(rand() * ({{ max_val }} - {{ min_val }} + 1)) as int))
{% endmacro %}

{# 随机小数：[min_val, max_val)，保留 decimals 位小数 #}
{% macro rand_decimal(min_val, max_val, decimals=2) %}
    round({{ min_val }} + rand() * ({{ max_val }} - {{ min_val }}), {{ decimals }})
{% endmacro %}
