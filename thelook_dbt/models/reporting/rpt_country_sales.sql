SELECT
    c.country,
    COUNT(DISTINCT f.customer_id) AS customers,
    COUNT(*) AS order_items,
    SUM(f.sale_price) AS revenue
FROM {{ ref('fact_order_items') }} f
JOIN {{ ref('dim_customer') }} c ON c.customer_id = f.customer_id
GROUP BY c.country