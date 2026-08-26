-- ============================================================
-- 01_clean_appointments.sql
-- Clean the raw Kaggle upload (noshow.noshow_appointments) into
-- a typed, renamed table ready for the star schema.
-- ============================================================

CREATE OR REPLACE TABLE `quality-506419.noshow.appointments_clean` AS
SELECT
  AppointmentID                                  AS appointment_id,
  CAST(CAST(PatientId AS INT64) AS STRING)       AS patient_id,
  Gender                                          AS gender,
  Age                                             AS age,
  CASE
    WHEN Age BETWEEN 0 AND 5   THEN '0-5'
    WHEN Age BETWEEN 6 AND 12  THEN '6-12'
    WHEN Age BETWEEN 13 AND 18 THEN '13-18'
    WHEN Age BETWEEN 19 AND 30 THEN '19-30'
    WHEN Age BETWEEN 31 AND 45 THEN '31-45'
    WHEN Age BETWEEN 46 AND 60 THEN '46-60'
    WHEN Age BETWEEN 61 AND 75 THEN '61-75'
    ELSE '76+'
  END                                              AS age_group,
  Neighbourhood                                   AS neighbourhood,
  DATE(ScheduledDay)                              AS scheduled_date,
  EXTRACT(HOUR FROM ScheduledDay)                 AS scheduled_hour,
  FORMAT_DATE('%A', DATE(ScheduledDay))           AS scheduled_dow,
  DATE(AppointmentDay)                            AS appointment_date,
  FORMAT_DATE('%A', DATE(AppointmentDay))         AS appointment_dow,
  GREATEST(
    DATE_DIFF(DATE(AppointmentDay), DATE(ScheduledDay), DAY), 0
  )                                                AS lead_days,
  Scholarship                                     AS on_welfare,
  Hipertension                                    AS has_hypertension,
  Diabetes                                        AS has_diabetes,
  Alcoholism                                      AS has_alcoholism,
  Handcap                                         AS handicap_count,
  IF(Handcap > 0, 1, 0)                           AS has_handicap,
  (Hipertension + Diabetes + Alcoholism)          AS comorbidity_count,
  SMS_received                                    AS sms_received,
  IF(`No-show`, 1, 0)                             AS no_show
FROM `quality-506419.noshow.noshow_appointments`
WHERE Age >= 0;
