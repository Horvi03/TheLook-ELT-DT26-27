-- 1) Vývoj tržieb a zisku po mesiacoch
SELECT month_start, revenue, profit
FROM public_reporting.rpt_monthly_sales
WHERE month_start < (
    SELECT DATE_TRUNC('month', MAX(created_at))
    FROM public_silver.stg_order_items
)
ORDER BY month_start;

-- 2) Top 10 kategórií podľa tržieb
SELECT category, revenue
FROM public_reporting.rpt_category_sales
ORDER BY revenue DESC
LIMIT 10;

-- 3) Top 10 krajín podľa tržieb
SELECT country, revenue
FROM public_reporting.rpt_country_sales
ORDER BY revenue DESC
LIMIT 10;

-- 4) Podiel stavov položiek objednávok
SELECT status_name, share_pct
FROM public_reporting.rpt_order_status
ORDER BY share_pct DESC;

-- 5) Tržby podľa zdroja návštevnosti
SELECT traffic_source, revenue
FROM public_reporting.rpt_traffic_source_sales
ORDER BY revenue DESC;

-- 6) Priemerná doba doručenia podľa distribučného centra
SELECT center_name, avg_days_to_deliver
FROM public_reporting.rpt_delivery_by_center
ORDER BY avg_days_to_deliver;