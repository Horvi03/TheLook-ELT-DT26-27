WITH ranked AS (
    SELECT
        *,
        ROW_NUMBER() OVER (PARTITION BY id ORDER BY _loaded_at DESC) AS rn
    FROM {{ source('bronze', 'order_items') }}
)
SELECT
    NULLIF(TRIM(id), '')::INT AS order_item_id,
    NULLIF(TRIM(order_id), '')::INT AS order_id,
    NULLIF(TRIM(user_id), '')::INT AS customer_id,
    NULLIF(TRIM(product_id), '')::INT AS product_id,
    NULLIF(TRIM(inventory_item_id), '')::INT AS inventory_item_id,
    TRIM(status) AS status,
    NULLIF(TRIM(created_at), '')::TIMESTAMP AS created_at,
    NULLIF(TRIM(shipped_at), '')::TIMESTAMP AS shipped_at,
    NULLIF(TRIM(delivered_at), '')::TIMESTAMP AS delivered_at,
    NULLIF(TRIM(returned_at), '')::TIMESTAMP AS returned_at,
    NULLIF(TRIM(sale_price), '')::NUMERIC(10,2) AS sale_price
FROM ranked
WHERE rn = 1
