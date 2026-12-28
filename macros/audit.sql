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

{# 审计时间：服务器默认 UTC，统一转为北京时间（UTC+8） #}
{% macro etl_timestamp() %}
    timezone('Asia/Shanghai', current_timestamp)
{% endmacro %}

{# 随机整数：闭区间 [min_val, max_val] #}
{% macro rand_int(min_val, max_val) %}
    ({{ min_val }} + floor(random() * ({{ max_val }} - {{ min_val }} + 1))::int)
{% endmacro %}

{# 随机小数：[min_val, max_val)，保留 decimals 位小数 #}
{% macro rand_decimal(min_val, max_val, decimals=2) %}
    round(({{ min_val }} + random() * ({{ max_val }} - {{ min_val }}))::numeric, {{ decimals }})
{% endmacro %}
