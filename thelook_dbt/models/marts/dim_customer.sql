SELECT
    customer_id, first_name, last_name, email, age, gender,
    city, state, country, street_address, postal_code, traffic_source
FROM {{ ref('stg_users') }}
