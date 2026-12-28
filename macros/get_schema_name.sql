{#
  自定义 schema 命名：直接使用 +schema 配置值，不拼接 target schema
  staging → catalog.schema 中的 schema 叫 "staging"
  marts   → schema 叫 "marts"
  未配置 +schema 的模型回落到 target schema（public）
#}
{% macro generate_schema_name(custom_schema_name, node) -%}
    {%- if custom_schema_name is none -%}
        {{ target.schema }}
    {%- else -%}
        {{ custom_schema_name | trim }}
    {%- endif -%}
{%- endmacro %}
