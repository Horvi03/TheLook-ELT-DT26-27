SELECT
    ROW_NUMBER() OVER (ORDER BY status) AS status_id,
    status AS status_name
FROM (
    SELECT DISTINCT status
    FROM {{ ref('stg_order_items') }}
    WHERE status IS NOT NULL
) s
