-- ============================================================
-- 02_dim_tables.sql
-- Dimension tables for the star schema
-- ============================================================

-- dim_date: standard calendar dimension, spans the data's date range
CREATE OR REPLACE TABLE `quality-506419.noshow.dim_date` AS
SELECT
  d                              AS date_key,
  EXTRACT(YEAR FROM d)           AS year,
  EXTRACT(MONTH FROM d)          AS month,
  FORMAT_DATE('%B', d)           AS month_name,
  EXTRACT(DAY FROM d)            AS day_of_month,
  FORMAT_DATE('%A', d)           AS day_name,
  EXTRACT(DAYOFWEEK FROM d)      AS day_of_week,
  IF(EXTRACT(DAYOFWEEK FROM d) IN (1,7), TRUE, FALSE) AS is_weekend,
  EXTRACT(WEEK FROM d)           AS week_of_year
FROM UNNEST(
  GENERATE_DATE_ARRAY('2015-11-01', '2016-06-30', INTERVAL 1 DAY)
) AS d;

-- dim_patient: one row per patient with static/derived attributes
CREATE OR REPLACE TABLE `quality-506419.noshow.dim_patient` AS
SELECT
  patient_id,
  ANY_VALUE(gender)            AS gender,
  MIN(age)                     AS age_at_first_seen,
  ANY_VALUE(age_group)         AS age_group,
  MAX(has_hypertension)        AS has_hypertension,
  MAX(has_diabetes)            AS has_diabetes,
  MAX(has_alcoholism)          AS has_alcoholism,
  MAX(has_handicap)            AS has_handicap,
  MAX(on_welfare)              AS on_welfare,
  COUNT(*)                     AS lifetime_appointments,
  SUM(no_show)                 AS lifetime_no_shows
FROM `quality-506419.noshow.appointments_clean`
GROUP BY patient_id;

-- dim_neighbourhood: one row per neighbourhood, for geo slicing in Power BI
CREATE OR REPLACE TABLE `quality-506419.noshow.dim_neighbourhood` AS
SELECT
  neighbourhood,
  COUNT(*)                                AS total_appointments,
  COUNTIF(no_show = 1)                    AS total_no_shows,
  ROUND(SAFE_DIVIDE(COUNTIF(no_show = 1), COUNT(*)), 4) AS no_show_rate
FROM `quality-506419.noshow.appointments_clean`
GROUP BY neighbourhood;
