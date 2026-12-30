SELECT
    p.category,
    COUNT(*) AS order_items,
    SUM(f.sale_price) AS revenue,
    SUM(f.profit) AS profit
FROM {{ ref('fact_order_items') }} f
JOIN {{ ref('dim_product') }} p ON p.product_id = f.product_id
GROUP BY p.category