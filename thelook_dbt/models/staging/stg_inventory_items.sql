WITH ranked AS (
    SELECT
        *,
        ROW_NUMBER() OVER (PARTITION BY id ORDER BY _loaded_at DESC) AS rn
    FROM {{ source('bronze', 'inventory_items') }}
)
SELECT
    NULLIF(TRIM(id), '')::INT AS inventory_item_id,
    NULLIF(TRIM(product_id), '')::INT AS product_id,
    NULLIF(TRIM(created_at), '')::TIMESTAMP AS created_at,
    NULLIF(TRIM(sold_at), '')::TIMESTAMP AS sold_at,
    NULLIF(TRIM(cost), '')::NUMERIC(10,2) AS cost,
    NULLIF(TRIM(product_distribution_center_id), '')::INT AS distribution_center_id
FROM ranked
WHERE rn = 1
