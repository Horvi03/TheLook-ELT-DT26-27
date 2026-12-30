WITH bounds AS (
    SELECT MIN(created_at)::DATE AS d_min, MAX(created_at)::DATE AS d_max
    FROM {{ ref('stg_order_items') }}
),
calendar AS (
    SELECT GENERATE_SERIES(d_min, d_max, INTERVAL '1 day')::DATE AS full_date
    FROM bounds
)
SELECT
    TO_CHAR(full_date, 'YYYYMMDD')::INT AS date_id,
    full_date,
    EXTRACT(DAY FROM full_date)::INT AS day,
    EXTRACT(MONTH FROM full_date)::INT AS month,
    EXTRACT(YEAR FROM full_date)::INT AS year,
    EXTRACT(QUARTER FROM full_date)::INT AS quarter,
    EXTRACT(ISODOW FROM full_date)::INT AS day_of_week,
    TRIM(TO_CHAR(full_date, 'Day')) AS day_name,
    TRIM(TO_CHAR(full_date, 'Month')) AS month_name
FROM calendar
