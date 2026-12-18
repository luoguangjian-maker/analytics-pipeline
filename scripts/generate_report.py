"""查询 dbt 产物表，生成静态分析页面 site/index.html"""
import os
from datetime import datetime

import psycopg2
import psycopg2.extras

PG = dict(
    host=os.environ.get("DBT_HOST", "localhost"),
    port=int(os.environ.get("DBT_PORT", 5432)),
    user=os.environ.get("DBT_USER", "postgres"),
    password=os.environ.get("DBT_PASSWORD", "postgres"),
    dbname=os.environ.get("DBT_DBNAME", "analytics"),
    sslmode=os.environ.get("DBT_SSLMODE", "require"),
)

SCHEMA = os.environ.get("DBT_SCHEMA", "public")
MARTS_SCHEMA = f"{SCHEMA}_marts"


def fetch_all(conn, sql):
    with conn.cursor(cursor_factory=psycopg2.extras.RealDictCursor) as cur:
        cur.execute(sql)
        return [dict(r) for r in cur.fetchall()]


def table_html(rows, columns):
    head = "".join(f"<th>{c}</th>" for c in columns)
    body = ""
    for r in rows:
        body += "<tr>" + "".join(f"<td>{r[c]}</td>" for c in columns) + "</tr>"
    return f"<table><thead><tr>{head}</tr></thead><tbody>{body}</tbody></table>"


def main():
    conn = psycopg2.connect(**PG)
    try:
        monthly = fetch_all(conn, f"""
            select to_char(month, 'YYYY-MM') as month, active_customers, order_count, revenue
            from {MARTS_SCHEMA}.monthly_revenue order by month
        """)
        regions = fetch_all(conn, f"""
            select region, customers, total_orders, revenue
            from {MARTS_SCHEMA}.region_summary order by revenue desc
        """)
        customers = fetch_all(conn, f"""
            select customer_name, region, total_orders, completed_orders, total_revenue, avg_order_value
            from {MARTS_SCHEMA}.customer_orders order by total_revenue desc
        """)
    finally:
        conn.close()

    total_revenue = sum(r["revenue"] for r in monthly)
    total_orders = sum(r["order_count"] for r in monthly)

    html = f"""<!DOCTYPE html>
<html lang="zh">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>dbt 分析报告</title>
<script src="https://cdn.jsdelivr.net/npm/chart.js@4"></script>
<style>
  :root {{ --primary:#4f6df5; --bg:#f5f7fb; }}
  * {{ box-sizing: border-box; margin: 0; padding: 0; }}
  body {{ font-family: -apple-system, "Segoe UI", "Microsoft YaHei", sans-serif; background: var(--bg); color: #2b2f3a; }}
  header {{ background: linear-gradient(135deg, #4f6df5, #7b5cf0); color: #fff; padding: 40px 5% 32px; }}
  header h1 {{ font-size: 26px; }}
  header p {{ opacity: .85; margin-top: 8px; font-size: 14px; }}
  .cards {{ display: grid; grid-template-columns: repeat(auto-fit, minmax(180px, 1fr)); gap: 16px;
           margin: -24px 5% 24px; position: relative; }}
  .card {{ background: #fff; border-radius: 12px; padding: 18px 20px; box-shadow: 0 4px 14px rgba(0,0,0,.08); }}
  .card .label {{ font-size: 13px; color: #6b7280; }}
  .card .value {{ font-size: 24px; font-weight: 700; color: var(--primary); margin-top: 6px; }}
  section {{ margin: 0 5% 32px; }}
  h2 {{ font-size: 18px; margin-bottom: 12px; }}
  .charts {{ display: grid; grid-template-columns: 1fr 1fr; gap: 16px; }}
  @media (max-width: 800px) {{ .charts {{ grid-template-columns: 1fr; }} }}
  .panel {{ background: #fff; border-radius: 12px; padding: 20px; box-shadow: 0 4px 14px rgba(0,0,0,.08); }}
  table {{ width: 100%; border-collapse: collapse; font-size: 14px; }}
  th, td {{ padding: 9px 12px; text-align: left; border-bottom: 1px solid #eef0f4; }}
  th {{ background: #f0f3fa; color: #475069; }}
  tr:hover td {{ background: #f8faff; }}
  footer {{ text-align: center; color: #9aa1b0; font-size: 12px; padding: 16px; }}
</style>
</head>
<body>
<header>
  <h1>dbt × PostgreSQL 分析报告</h1>
  <p>数据由 GitHub Actions 流水线自动生成 · 更新时间 {datetime.utcnow().strftime('%Y-%m-%d %H:%M UTC')}</p>
</header>

<div class="cards">
  <div class="card"><div class="label">总收入 (completed)</div><div class="value">¥{total_revenue:,.2f}</div></div>
  <div class="card"><div class="label">总订单数</div><div class="value">{total_orders}</div></div>
  <div class="card"><div class="label">客户数</div><div class="value">{len(customers)}</div></div>
  <div class="card"><div class="label">覆盖区域</div><div class="value">{len(regions)}</div></div>
</div>

<section>
  <h2>趋势与分布</h2>
  <div class="charts">
    <div class="panel"><canvas id="revenueChart"></canvas></div>
    <div class="panel"><canvas id="regionChart"></canvas></div>
  </div>
</section>

<section>
  <h2>区域汇总</h2>
  <div class="panel">{table_html(regions, ['region', 'customers', 'total_orders', 'revenue'])}</div>
</section>

<section>
  <h2>客户订单明细</h2>
  <div class="panel">{table_html(customers, ['customer_name', 'region', 'total_orders', 'completed_orders', 'total_revenue', 'avg_order_value'])}</div>
</section>

<footer>Powered by dbt + PostgreSQL + GitHub Actions + GitHub Pages</footer>

<script>
new Chart(document.getElementById('revenueChart'), {{
  type: 'line',
  data: {{
    labels: {[r['month'] for r in monthly]},
    datasets: [
      {{ label: '收入', data: {[float(r['revenue']) for r in monthly]}, borderColor: '#4f6df5', fill: true, backgroundColor: 'rgba(79,109,245,.15)', tension: .3 }},
      {{ label: '订单数', data: {[r['order_count'] for r in monthly]}, borderColor: '#22c55e', yAxisID: 'y2', tension: .3 }}
    ]
  }},
  options: {{
    responsive: true,
    scales: {{
      y: {{ beginAtZero: true, title: {{ display: true, text: '收入' }} }},
      y2: {{ position: 'right', beginAtZero: true, grid: {{ drawOnChartArea: false }}, title: {{ display: true, text: '订单数' }} }}
    }}
  }}
}});
new Chart(document.getElementById('regionChart'), {{
  type: 'doughnut',
  data: {{
    labels: {[r['region'] for r in regions]},
    datasets: [{{ data: {[float(r['revenue']) for r in regions]}, backgroundColor: ['#4f6df5', '#22c55e', '#f59e0b', '#ef4444'] }}]
  }},
  options: {{ responsive: true, plugins: {{ legend: {{ position: 'bottom' }} }} }}
}});
</script>
</body>
</html>"""

    # 所有分支统一输出到 site/<分支名>/ 子路径，根路径用跳转页指向本次部署的分支
    # 分支名中的 / 会破坏路径层级，统一替换为 -
    branch = os.environ.get("GITHUB_REF_NAME", "main")
    branch_slug = branch.replace("/", "-")
    os.makedirs(f"site/{branch_slug}", exist_ok=True)
    with open(os.path.join("site", branch_slug, "index.html"), "w", encoding="utf-8") as f:
        f.write(html)

    # 根路径跳转页：访问 /test/ 时自动进入本次部署的分支报告
    with open("site/index.html", "w", encoding="utf-8") as f:
        f.write(f"""<!DOCTYPE html>
<html lang="zh"><head><meta charset="UTF-8">
<meta http-equiv="refresh" content="0;url=./{branch_slug}/">
<title>跳转中…</title></head>
<body style="font-family:sans-serif;padding:40px">
<p>当前部署分支：<b>{branch}</b> · <a href="./{branch_slug}/">进入报告</a></p>
</body></html>""")
    print(f"site/{branch_slug}/index.html generated (branch: {branch})")


if __name__ == "__main__":
    main()
