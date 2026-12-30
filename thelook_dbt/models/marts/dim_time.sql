WITH seconds AS (
    SELECT GENERATE_SERIES(0, 86399) AS sec_of_day
)
SELECT
    (sec_of_day / 3600) * 10000 + ((sec_of_day % 3600) / 60) * 100 + (sec_of_day % 60) AS time_id,
    MAKE_TIME(sec_of_day / 3600, (sec_of_day % 3600) / 60, (sec_of_day % 60)::DOUBLE PRECISION) AS full_time,
    sec_of_day / 3600 AS hour,
    (sec_of_day % 3600) / 60 AS minute,
    sec_of_day % 60 AS second,
    CASE
        WHEN sec_of_day / 3600 < 6  THEN 'Night'
        WHEN sec_of_day / 3600 < 12 THEN 'Morning'
        WHEN sec_of_day / 3600 < 18 THEN 'Afternoon'
        ELSE 'Evening'
    END AS time_of_day
FROM seconds
