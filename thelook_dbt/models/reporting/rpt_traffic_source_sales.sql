SELECT
    c.traffic_source,
    COUNT(DISTINCT f.customer_id) AS customers,
    SUM(f.sale_price) AS revenue,
    ROUND(SUM(f.sale_price) / COUNT(DISTINCT f.customer_id), 2) AS revenue_per_customer
FROM {{ ref('fact_order_items') }} f
JOIN {{ ref('dim_customer') }} c ON c.customer_id = f.customer_id
GROUP BY c.traffic_source