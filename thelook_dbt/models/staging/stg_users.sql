WITH ranked AS (
    SELECT
        *,
        ROW_NUMBER() OVER (PARTITION BY id ORDER BY _loaded_at DESC) AS rn
    FROM {{ source('bronze', 'users') }}
)
SELECT
    NULLIF(TRIM(id), '')::INT AS customer_id,
    TRIM(first_name) AS first_name,
    TRIM(last_name) AS last_name,
    TRIM(email) AS email,
    NULLIF(TRIM(age), '')::INT AS age,
    UPPER(TRIM(gender)) AS gender,
    TRIM(state) AS state,
    TRIM(street_address) AS street_address,
    TRIM(postal_code) AS postal_code,
    TRIM(city) AS city,
    TRIM(country) AS country,
    NULLIF(TRIM(latitude), '')::NUMERIC(9,6) AS latitude,
    NULLIF(TRIM(longitude), '')::NUMERIC(9,6) AS longitude,
    TRIM(traffic_source) AS traffic_source,
    NULLIF(TRIM(created_at), '')::TIMESTAMP AS created_at
FROM ranked
WHERE rn = 1
