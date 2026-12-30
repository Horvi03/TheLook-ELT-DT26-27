SELECT center_id, center_name, latitude, longitude
FROM {{ ref('stg_distribution_centers') }}
