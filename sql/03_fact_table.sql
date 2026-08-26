-- ============================================================
-- 03_fact_table.sql
-- fact_appointments: grain = one row per appointment
-- ============================================================

CREATE OR REPLACE TABLE `quality-506419.noshow.fact_appointments` AS
SELECT
  s.appointment_id,
  s.patient_id,
  s.neighbourhood,
  s.scheduled_date,
  s.appointment_date,
  s.scheduled_hour,
  s.scheduled_dow,
  s.appointment_dow,
  s.lead_days,
  s.age,
  s.age_group,
  s.gender,
  s.on_welfare,
  s.has_hypertension,
  s.has_diabetes,
  s.has_alcoholism,
  s.handicap_count,
  s.has_handicap,
  s.comorbidity_count,
  s.sms_received,
  s.no_show
FROM `quality-506419.noshow.appointments_clean` s;
