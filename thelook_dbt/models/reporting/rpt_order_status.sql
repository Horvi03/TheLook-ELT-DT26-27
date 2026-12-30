SELECT
    s.status_name,
    COUNT(*) AS order_items,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS share_pct
FROM {{ ref('fact_order_items') }} f
JOIN {{ ref('dim_order_status') }} s ON s.status_id = f.status_id
GROUP BY s.status_name