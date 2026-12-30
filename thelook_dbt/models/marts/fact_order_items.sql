WITH items AS (
    SELECT
        oi.order_item_id,
        oi.order_id,
        oi.inventory_item_id,
        oi.customer_id,
        oi.product_id,
        ii.distribution_center_id AS center_id,
        oi.status,
        oi.created_at,
        oi.sale_price,
        ii.cost
    FROM {{ ref('stg_order_items') }} oi
    LEFT JOIN {{ ref('stg_inventory_items') }} ii
        ON ii.inventory_item_id = oi.inventory_item_id
)
SELECT
    i.order_item_id,
    i.order_id,
    i.inventory_item_id,
    i.customer_id,
    i.product_id,
    i.center_id,
    s.status_id,
    TO_CHAR(i.created_at, 'YYYYMMDD')::INT AS date_id,
    TO_CHAR(i.created_at, 'HH24MISS')::INT AS time_id,
    i.sale_price,
    i.sale_price - i.cost AS profit,
    ROW_NUMBER() OVER (
        PARTITION BY i.order_id
        ORDER BY i.order_item_id
    ) AS item_seq_in_order,
    SUM(i.sale_price) OVER (
        PARTITION BY i.customer_id
        ORDER BY i.created_at, i.order_item_id
    ) AS customer_cumulative_sales
FROM items i
JOIN {{ ref('dim_order_status') }} s ON s.status_name = i.status
