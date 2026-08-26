-- ============================================================
-- 04_v_patient_history.sql
-- v_patient_appointment_sequence
--
-- Window-function view: for every appointment, look back at that same
-- patient's prior appointments to derive behavioral/risk features.
-- This is the analytical centerpiece of the model -- the fact table
-- alone can't answer "does a patient's no-show history predict their
-- next no-show?" without per-patient sequencing.
-- ============================================================

CREATE OR REPLACE VIEW `quality-506419.noshow.v_patient_appointment_sequence` AS
WITH ordered AS (
  SELECT
    f.*,
    ROW_NUMBER() OVER (
      PARTITION BY patient_id ORDER BY scheduled_date, appointment_id
    ) AS visit_number,

    -- prior appointment's outcome (LAG)
    LAG(no_show) OVER (
      PARTITION BY patient_id ORDER BY scheduled_date, appointment_id
    ) AS prev_no_show,

    LAG(appointment_date) OVER (
      PARTITION BY patient_id ORDER BY scheduled_date, appointment_id
    ) AS prev_appointment_date,

    -- running count of prior appointments and prior no-shows
    COUNT(*) OVER (
      PARTITION BY patient_id ORDER BY scheduled_date, appointment_id
      ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING
    ) AS prior_appointment_count,

    SUM(no_show) OVER (
      PARTITION BY patient_id ORDER BY scheduled_date, appointment_id
      ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING
    ) AS prior_no_show_count

  FROM `quality-506419.noshow.fact_appointments` f
)
SELECT
  *,
  DATE_DIFF(appointment_date, prev_appointment_date, DAY) AS days_since_last_visit,
  SAFE_DIVIDE(prior_no_show_count, prior_appointment_count) AS prior_no_show_rate,
  CASE
    WHEN prior_appointment_count = 0 THEN 'New patient'
    WHEN SAFE_DIVIDE(prior_no_show_count, prior_appointment_count) >= 0.5 THEN 'Chronic no-show'
    WHEN prior_no_show_count > 0 THEN 'Occasional no-show'
    ELSE 'Reliable'
  END AS patient_risk_segment
FROM ordered;

-- ============================================================
-- v_noshow_rate_by_lead_time
-- ============================================================
CREATE OR REPLACE VIEW `quality-506419.noshow.v_noshow_rate_by_lead_time` AS
SELECT
  CASE
    WHEN lead_days = 0 THEN '0 (same day)'
    WHEN lead_days BETWEEN 1 AND 3 THEN '1-3 days'
    WHEN lead_days BETWEEN 4 AND 7 THEN '4-7 days'
    WHEN lead_days BETWEEN 8 AND 14 THEN '8-14 days'
    WHEN lead_days BETWEEN 15 AND 30 THEN '15-30 days'
    ELSE '30+ days'
  END AS lead_time_bucket,
  CASE
    WHEN lead_days = 0 THEN 1
    WHEN lead_days BETWEEN 1 AND 3 THEN 2
    WHEN lead_days BETWEEN 4 AND 7 THEN 3
    WHEN lead_days BETWEEN 8 AND 14 THEN 4
    WHEN lead_days BETWEEN 15 AND 30 THEN 5
    ELSE 6
  END AS bucket_sort_order,
  COUNT(*) AS total_appointments,
  COUNTIF(no_show = 1) AS total_no_shows,
  ROUND(SAFE_DIVIDE(COUNTIF(no_show = 1), COUNT(*)), 4) AS no_show_rate
FROM `quality-506419.noshow.fact_appointments`
GROUP BY lead_time_bucket, bucket_sort_order;

-- ============================================================
-- v_sms_effectiveness
-- Did SMS reminders actually reduce no-shows?
-- ============================================================
CREATE OR REPLACE VIEW `quality-506419.noshow.v_sms_effectiveness` AS
SELECT
  CASE
    WHEN lead_days = 0 THEN '0 (same day)'
    WHEN lead_days BETWEEN 1 AND 7 THEN '1-7 days'
    ELSE '8+ days'
  END AS lead_time_bucket,
  CASE
    WHEN lead_days = 0 THEN 1
    WHEN lead_days BETWEEN 1 AND 7 THEN 2
    ELSE 3
  END AS bucket_sort_order,
  sms_received,
  IF(sms_received = 1, 'SMS sent', 'No SMS') AS sms_label,
  COUNT(*) AS total_appointments,
  ROUND(SAFE_DIVIDE(COUNTIF(no_show = 1), COUNT(*)), 4) AS no_show_rate
FROM `quality-506419.noshow.fact_appointments`
GROUP BY lead_time_bucket, bucket_sort_order, sms_received, sms_label
ORDER BY bucket_sort_order, sms_received;
