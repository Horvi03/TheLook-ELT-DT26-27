WITH ranked AS (
    SELECT
        *,
        ROW_NUMBER() OVER (PARTITION BY id ORDER BY _loaded_at DESC) AS rn
    FROM {{ source('bronze', 'products') }}
)
SELECT
    NULLIF(TRIM(id), '')::INT AS product_id,
    NULLIF(TRIM(cost), '')::NUMERIC(10,2) AS cost,
    TRIM(category) AS category,
    TRIM(name) AS product_name,
    NULLIF(TRIM(brand), '') AS brand,
    NULLIF(TRIM(retail_price), '')::NUMERIC(10,2) AS retail_price,
    TRIM(department) AS department,
    TRIM(sku) AS sku,
    NULLIF(TRIM(distribution_center_id), '')::INT AS distribution_center_id
FROM ranked
WHERE rn = 1
