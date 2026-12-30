SELECT
    d.year,
    d.month,
    MAKE_DATE(d.year, d.month, 1) AS month_start,
    COUNT(DISTINCT f.order_id) AS orders,
    COUNT(*) AS order_items,
    SUM(f.sale_price) AS revenue,
    SUM(f.profit) AS profit
FROM {{ ref('fact_order_items') }} f
JOIN {{ ref('dim_date') }} d ON d.date_id = f.date_id
GROUP BY d.year, d.month