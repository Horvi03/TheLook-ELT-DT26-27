SELECT
    NULLIF(TRIM(id), '')::INT AS center_id,
    TRIM(name) AS center_name,
    NULLIF(TRIM(latitude), '')::NUMERIC(9,6) AS latitude,
    NULLIF(TRIM(longitude), '')::NUMERIC(9,6) AS longitude
FROM {{ source('bronze', 'distribution_centers') }}
