# analytics-pipeline

> ⚠️ **这是一个测试项目**，仅用于演示和学习目的，请勿用于生产环境。

基于 dbt 的分析管道，目标是 Neon 云 PostgreSQL。从种子数据（客户、订单）出发，经过 staging 视图层，构建客户订单、月度收入、区域汇总等数据集市。

## 环境要求

- Python >= 3.11, < 3.14（dbt/mashumaro 生态暂不支持 3.14）
- [uv](https://docs.astral.sh/uv/)（推荐）或 pip

## 安装

```bash
uv sync   # 或 pip install -e .
```

## 连接配置

连接信息在 `profiles.yml` 中，全部通过环境变量注入：

| 变量 | 必填 | 默认值 |
|---|---|---|
| `DBT_HOST` | 是 | - |
| `DBT_USER` | 是 | - |
| `DBT_PASSWORD` | 是 | - |
| `DBT_PORT` | 否 | `5432` |
| `DBT_DBNAME` | 否 | `neondb` |
| `DBT_SCHEMA` | 否 | `public` |

## 使用

```bash
# 加载种子数据（seeds/raw_customers.csv、raw_orders.csv）
dbt seed

# 运行全部模型
dbt run

# 运行测试
dbt test

# 生成文档并查看
dbt docs generate && dbt docs serve
```

## 项目结构

```
models/
  staging/          # 视图，清洗后的源数据（stg_customers、stg_orders）
  marts/            # 表，集市层
    customer_orders.sql   # 客户维度订单汇总
    monthly_revenue.sql   # 月度收入
    region_summary.sql    # 区域汇总
seeds/              # 原始 CSV 数据
macros/audit.sql    # ETL 审计字段宏（etl_timestamp、etl_author）
scripts/generate_report.py  # 报表生成脚本
```

## 物化策略

- `staging` → view，schema 为 `staging`
- `marts` → table，schema 为 `marts`
