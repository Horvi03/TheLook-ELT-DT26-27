SELECT
    product_id, product_name, brand, category, department, sku, cost, retail_price
FROM {{ ref('stg_products') }}
