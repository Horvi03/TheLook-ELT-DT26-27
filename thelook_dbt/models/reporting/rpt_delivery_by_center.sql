SELECT
    dc.center_name,
    COUNT(*) AS delivered_items,
    ROUND(AVG(EXTRACT(EPOCH FROM (oi.delivered_at - oi.created_at)) / 86400)::NUMERIC, 2) AS avg_days_to_deliver
FROM {{ ref('fact_order_items') }} f
JOIN {{ ref('stg_order_items') }} oi ON oi.order_item_id = f.order_item_id
JOIN {{ ref('dim_distribution_center') }} dc ON dc.center_id = f.center_id
WHERE oi.delivered_at IS NOT NULL
GROUP BY dc.center_name